# OpenTimestamps + CarveTrace — full lifecycle guide

CarveTrace v0.3 ships a working "hash → calendar partial proof → Bitcoin
upgrade → verify against Bitcoin" roundtrip via OpenTimestamps. This
document covers the complete lifecycle : how to enable it, what each
state means, how to verify, and what the operator can / cannot trust.

For the empirical evidence that the roundtrip actually works against
Bitcoin mainnet, see [`ots-e2e-test.md`](ots-e2e-test.md) — block
949900, verified 2026-05-18.

## Why OpenTimestamps alongside RFC 3161

RFC 3161 (DigiCert / Sectigo / etc.) gives you :

- Centralised TSP, eIDAS-friendly
- Sub-second response time
- Trust anchored in the TSP's CA chain

OpenTimestamps gives you :

- Decentralised, no trusted-third-party at verification time
- Anchored in Bitcoin's proof-of-work
- Bundling latency : ~1-6 hours from `stamp` to in-block confirmation
- Free, public calendars (no commercial contract)

Both are supported simultaneously in `CanonicalReport.tsa_anchors` —
they are different trust models, not competitors. A high-assurance
report can carry one of each.

## Lifecycle states for an OpenTimestamps anchor

An anchor lives in one of three states, surfaced honestly in
`TsaAnchor.ots_upgrade_attempts` :

| State | Proto fields | Verifier output |
|---|---|---|
| **Partial proof** | `btc_block_height = 0`, `ots_upgrade_attempts = ""` (fresh) or `"pending"` | `⏳ PENDING_BITCOIN_CONFIRMATION` |
| **Bitcoin-confirmed** | `btc_block_height > 0`, `btc_block_hash` populated, `btc_block_time_unix` populated, `ots_upgrade_attempts = "ok via blockstream+mempool"` | `✓ BITCOIN BLOCK <N>` |
| **Failed upgrade** | `ots_upgrade_attempts` starts with `"calendar_unreachable:"`, `"deserialize_failed:"`, `"explorer_disagreement:"`, etc. | `✗ FAILED — <status>` |

A "partial proof" is **not** a failure mode — it's the normal initial
state. The OTS calendar batches digests into a single Merkle tree and
commits the root to Bitcoin every ~1-6 hours. Until that commit lands,
the proof is cryptographically valid (it commits the calendar to
publishing the digest into Bitcoin eventually) but does not yet
constitute Bitcoin-backed timestamp evidence.

The verifier MUST distinguish these states. CarveTrace's v0.3 verifier
does : a partial proof returns the `⏳ PENDING_BITCOIN_CONFIRMATION`
line, never the `BITCOIN BLOCK` line.

## Two entry points (ANCHOR_SIMPLIFICATION, v0.3 follow-up)

OpenTimestamps anchors enter the system through two paths :

1. **Hourly automatic anchor (preferred).** When the producer's Spring
   Boot app wires `CarveOtsUpgradeAutoConfiguration` (gate :
   `carvetrace.ots.upgrade.enabled=true`) AND wires a
   `@Qualifier("carveTraceChainHeadSupplier") Supplier<byte[]>` bean AND
   wires a non-NOOP `OtsUpgradeStore`, the scheduler submits the
   current chain head to the configured OTS calendars every hour and
   persists the partial proof via `OtsUpgradeStore.persistFreshAnchor(...)`.
   The same scheduler tick then upgrades all pending anchors to fetch
   Bitcoin block confirmations as they become available.

   See [`timestamping-model.md`](timestamping-model.md) §1 for the
   architectural overview of why this is the recommended path.

2. **Per-report opt-in.** The `--opentimestamps` flag on `carvetrace
   report` still ships an OTS anchor scoped to the specific report.
   This path is independent of the hourly scheduler — it is intended
   for one-off reports produced outside the hourly cadence, or for
   deployments that have not wired the scheduler.

## Enabling OpenTimestamps at report time

The producer-side hook is the `--opentimestamps` flag on
`carvetrace report` :

```bash
carvetrace report \
    --carve-data /var/lib/carvetrace \
    --signing-key /etc/carvetrace/keys/producer.pem \
    --output /var/lib/carvetrace/reports/2026-q2.json \
    --opentimestamps
```

When `--opentimestamps` is passed, the producer :

1. Computes the chain head at the report's `period_to_hlc`.
2. POSTs the 32-byte chain head to each configured OTS calendar URL in
   order (`https://alice.btc.calendar.opentimestamps.org/digest` by
   default, plus `bob` and `finney` if `--opentimestamps-calendar` is
   left unset).
3. Receives a partial proof (binary `Timestamp` graph bytes) from the
   first calendar that answers HTTP 200 with a non-empty body.
4. Wraps the bytes in a `TsaAnchor` proto :
   - `tsa_token_der` = the partial proof bytes verbatim
   - `tsa_provider` = `"OpenTimestamps:" + calendar URL`
   - `chain_head_at_anchor` = the 32-byte digest
   - `anchor_time_hlc` = wall-clock HLC at the moment of the calendar call
   - Bitcoin fields (5-9) zero/empty until upgrade
5. Appends the `TsaAnchor` to `CanonicalReport.tsa_anchors`.
6. Signs the report (Attestation over the canonical hash of the proto bytes).

The OTS step is **non-fatal** : if every configured calendar fails,
the report ships without an OTS anchor and the producer's stderr
prints a warning. The RFC 3161 path (if also enabled) is unaffected.

Calendar choice :

```bash
carvetrace report ... --opentimestamps \
    --opentimestamps-calendar=https://alice.btc.calendar.opentimestamps.org/digest,https://bob.btc.calendar.opentimestamps.org/digest
```

Comma- or whitespace-separated. Order = failover order.

## The Bitcoin upgrade — what happens during the 1-6 h wait

The OTS calendar batches incoming digests into a Merkle tree. Every ~1-6
hours it commits the tree's root into a Bitcoin `OP_RETURN` output and
broadcasts the transaction. Once that transaction lands in a block, the
proof can be *upgraded* : the calendar publishes the path from your
digest leaf up to the Bitcoin block's merkleroot. Anyone with a Bitcoin
block header can then verify the digest's existence by replaying the
hash operations along the path.

The wait is purely a function of OTS calendar batching + Bitcoin block
intervals. CarveTrace does not control it. Typical observed window :
1-4 hours. Documented upper bound : 6 hours (allows for slow Bitcoin
blocks at edge tails).

## Upgrading a partial proof — three ways

### Way 1 — automatic on the next `verify` invocation

CarveTrace's `verify` slow path calls `OtsService.upgrade()` (not
`verify()` alone) for any OTS anchor on the report that doesn't already
have `btc_block_hash` populated. If the calendar has bundled the digest
into a Bitcoin block, the next `verify` call surfaces `BITCOIN BLOCK <N>`
automatically — no operator action required.

```bash
carvetrace verify report.json --public-key producer-pub.pem
```

The report file is NOT modified by this path. Each `verify` invocation
re-fetches the calendar's current state. This is fine for occasional
verifications ; for high-frequency verifications, persist the upgrade
with way 2.

### Way 2 — archival workflow : `tsa-upgrade-ots` with `--write --signing-key`

The canonical path for producing a **permanently archival** OTS-anchored
report. After this call, the report file on disk is a fully-valid signed
artefact that `carvetrace verify` accepts end-to-end without any further
network access — the Bitcoin block reference is embedded in the signed
canonical hash.

```bash
carvetrace tsa-upgrade-ots report.json --write \
    --signing-key /etc/carvetrace/keys/producer.pem
```

What the command does, in order :

1. Reads and parses the input report (auto-detects HTML / PDF / Markdown
   / JSON via `RenderedReportParser`).
2. For every OpenTimestamps anchor with no Bitcoin block yet recorded :
   - Calls `OtsService.upgrade()` to advance the proof.
   - On Bitcoin success : calls `BitcoinBlockHashResolver` to fetch the
     block hash, cross-checked across Blockstream.info and Mempool.space
     (mirrors the library's internal 2-explorer policy ; disagreement
     is a hard failure).
   - Populates all five `TsaAnchor` upgrade fields (`btc_block_hash`,
     `btc_block_height`, `btc_block_time_unix`, `ots_upgraded_at_hlc`,
     `ots_upgrade_attempts`).
3. Loads the producer PEM private key, derives the public key + 32-byte
   fingerprint via `PemKeyLoader`.
4. Refuses to re-sign if the supplied key's fingerprint does NOT match
   the report's original `producer_key_fingerprint` (chain-of-custody
   guard — exit code 2).
5. Recomputes the canonical hash over the updated `CanonicalReport` via
   `CanonicalReportSerializer` (the WHOLE proto, including the new
   upgrade fields).
6. Issues a fresh `Attestation` over `canonical_hash || chain_root ||
   I64BE(generated_at_hlc)` with `AttestationSigner.sign`.
7. Re-renders the `RenderedReport(updatedReport, newAttestation)` in
   the SAME format as the input (JSON → JSON, PDF → PDF, etc.).
8. Writes the bytes to `--output` (defaults to in-place rewrite).

**Refusal cases (fail-fast before any network call)** :

- `--write` without `--signing-key` → exit 3, clear error message.
- `--signing-key` file does not exist → exit 3.
- Signing key fingerprint does not match the report's original signer → exit 2.

`verify` after this command produces (verbatim) :

```
✓ Attestation         : VALID
✓ TSA anchor 1/1    : OpenTimestamps:...
                        BITCOIN BLOCK <N> (nTime=<unix>, archival-verified)
                        Cross-checked by java-opentimestamps (2-explorer consensus, see security-known-limitations.md)
Overall: VERIFIED ✓
```

The `archival-verified` label distinguishes this from the live-verify
slow path (Way 1) : after `--write --signing-key` the Bitcoin reference
is in the signed proto, so `verify` does NOT need to call the calendar
or any explorer — pure offline verification.

### Way 2-dry — preview (no `--write`)

```bash
carvetrace tsa-upgrade-ots report.json
```

Dry-run preview. Same output as Way 2 but no file mutation, no
re-sign, no signing key needed. Useful for checking whether an anchor
is yet upgradeable before committing the archival rewrite.

### Way 3 — scheduled background upgrade (Spring Boot starter)

The starter ships `CarveOtsUpgradeAutoConfiguration` gated on
`carvetrace.ots.upgrade.enabled=true`. When enabled and an
`OtsUpgradeStore` SPI bean is wired, a scheduled task periodically
enumerates pending anchors via `store.pending()` and calls
`OtsService.upgrade()` for each.

```yaml
carvetrace:
  ots:
    upgrade:
      enabled: true
      interval: PT1H
      max-attempts-per-anchor: 10
```

The starter does not ship a concrete `OtsUpgradeStore` impl ; operators
plug in their own (filesystem scan, S3 list, JPA query, etc.) because
each deployment stores reports differently. Without a store wired, the
scheduler logs a startup notice and no-ops harmlessly.

## Verifying an OTS-anchored report

```bash
carvetrace verify report.json --public-key producer-pub.pem
```

Three relevant lines in the output :

1. `✓ Attestation : VALID` — the report bytes have not been tampered with.
2. `✓ Range completeness : VERIFIED` — every event in the report period
   is committed by the report's `range_merkle_root`.
3. The TSA line, varying by state :
   - `✓ TSA anchor i/N : DigiCert (...)` for RFC 3161
   - `⏳ TSA anchor i/N : PENDING_BITCOIN_CONFIRMATION (OpenTimestamps:...)` for partial OTS
   - `✓ TSA anchor i/N : OpenTimestamps:...` followed by `BITCOIN BLOCK <N> ...` for Bitcoin-confirmed OTS

The verifier exit code is :

- `0` — VERIFIED (every anchor valid OR partial-OTS in PENDING state)
- `1` — VERIFIED with WARNINGS (e.g., no TSA anchors at all, or legacy v0.1.1 report)
- `2` — FAILED (signature, canonical hash, Merkle path, or TSA validation failed)
- `3` — file error

**Partial OTS proofs do NOT cause exit code 2.** They are "verified, but
Bitcoin attestation pending" — a different shape of success.

## What you can and cannot trust

| Claim | Trust model | Verifiable how |
|---|---|---|
| Report bytes are unmodified | Producer ECDSA signature on canonical hash | `carvetrace verify --public-key <pub>` |
| Every event in the period is in the report | Range Merkle root commits the manifest | Same `verify` call (`Range completeness : VERIFIED`) |
| Chain head was timestamped by RFC 3161 TSP | TSP's CA chain | TSA token DER (BouncyCastle) |
| Chain head was timestamped by Bitcoin proof-of-work | Bitcoin block headers + OTS proof tree | `BITCOIN BLOCK <N>` line + manual cross-check on any block explorer |
| The Bitcoin block exists and has the claimed merkleroot | Bitcoin consensus (independent of CarveTrace) | Any block explorer or `bitcoind` getblock RPC |

What you **cannot** trust without further action :

- The OTS library's choice of explorers — see
  [`security-known-limitations.md`](security-known-limitations.md) SEC-009.
  v0.3 trusts the library's internal 2-explorer cross-check ; an
  operator-configurable list lands in v0.4 if a prospect asks.
- The `ots_upgrade_attempts` string ("ok via blockstream+mempool") is a
  CarveTrace-side label, not a cryptographic claim about which
  explorers actually answered. The label is informational ; the
  authoritative claim is the block height + block hash + merkleroot
  that the operator can cross-check by hand.

## Known limitations + v0.4 candidates

- Python and WASM verifiers do NOT support OTS Bitcoin verification.
  They are frozen at v0.2 scope ; see
  [`verifier-guide.md`](verifier-guide.md) capability matrix.
- The OTS library (`com.eternitywall:java-opentimestamps:1.20`,
  LGPL-3) is on a slow upstream maintenance cadence (last commit
  2024-07). Tracked as a supply-chain monitor item in
  [`../ROADMAP.md`](../ROADMAP.md). Apache-2.0 reimplementation is a
  v0.5 candidate if upstream stalls further.
- LGPL-3 posture : the library is shipped **un-shaded** in the
  launcher's adjacent `target/lib/` directory (per operator decision
  B1, recorded in [`../LICENSING.md`](../LICENSING.md)). Users can
  swap a modified version of the OTS jar at any time without
  rebuilding CarveTrace.

## See also

- [`ots-e2e-test.md`](ots-e2e-test.md) — empirical proof of the roundtrip
- [`tsa-anchoring-guide.md`](tsa-anchoring-guide.md) — companion RFC 3161 doc
- [`verifier-guide.md`](verifier-guide.md) — verifier capability matrix
- [`security-known-limitations.md`](security-known-limitations.md) — SEC-009 explorer cross-check posture
- [`../LICENSING.md`](../LICENSING.md) — LGPL-3 split-shading details
- [`../ROADMAP.md`](../ROADMAP.md) — supply-chain monitor + v0.4/v0.5 candidates
