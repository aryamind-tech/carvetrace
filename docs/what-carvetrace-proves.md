# What CarveTrace proves (and what it does NOT)

This is a frank, scenario-by-scenario summary of CarveTrace's
post-production tamper protections, mapped against the 10 scenarios in
the internal `RECON_TAMPER_PROTECTIONS.md`. Read this before promising
anything to a customer.

| # | Scenario | v0.2.3 | v0.2.4 (selfverify) | Long-term path |
|---|---|---|---|---|
| 1 | Edit a committed event's payload in RocksDB | NOT DETECTED | **DETECTED** | — |
| 2 | Delete the tail event | DETECTED CONDITIONALLY | **DETECTED** | — |
| 3 | Reorder two committed events | NOT DETECTED | **DETECTED** | — |
| 4 | Replay an event with the same tx-id | DETECTED (dedup) | DETECTED | — |
| 5 | Rewrite the chain offline, re-sign with same key | NOT DETECTED | **DETECTED CONDITIONALLY** in v0.2.7 (when external anchor publisher is wired ; detection happens at customer-side reconciliation between local chain and published anchor archive) | — |
| 6 | Bit-flip a committed event | NOT DETECTED | **DETECTED** (next re-hash) | — |
| 7 | Forge a brand-new .ctp without the producer key | DETECTED (signature) | DETECTED | — |
| 8 | Tamper with a .tsaa anchor file on disk | DETECTED CONDITIONALLY (file mode) | DETECTED CONDITIONALLY (file) ; **DETECTED** in chain mode (v0.2.5) | — |
| 9 | Tamper with an outbox row before publication | DETECTED CONDITIONALLY | **DETECTED** (v0.2.8) | — |
| 10 | Strip a co-signer from a multi-party event | NOT DETECTED | **DETECTED** (v0.2.6, when key resolver is wired) | — |

## Scenario 5 — the canonical "trust boundary"

CarveTrace's signature scheme is single-key: the producer's ECDSA P-256
private key signs every event and every exported `.ctp` witness proof.
An attacker who controls the private key can rewrite history under that
same key and produce a self-consistent forged chain. Self-verification
catches *every* modification by parties without the key ; it cannot
catch the key holder.

The mitigation is external anchoring — publishing the chain head (or a
chain root) to a system the producer does not control (e.g. a public
ledger, an independent witness service, a customer's S3 bucket with
write-only IAM). The published anchor diverges from the local chain
under a key-holder rewrite, and the divergence is detectable by anyone
holding both copies. This work lands in v0.2.7 (`ANCHOR.PUBLISHER`).

## Scenario 10 — multi-party

`MultiPartyProducerInvoker` enforces that all co-signers are present
*at write time*. After write, the v0.2.4 self-verify pass walks single-
party signatures only ; it does not re-verify the multi-party additional
signers. A v0.2.6 prompt wires `MultiPartySignatureVerifier` into the
production verification paths to close this.

## Scenarios 8 + 9 — anchor and outbox integrity

The `.tsaa` files on disk are TSA-issued tokens over the chain head at
anchor time, but the in-memory cache of an already-anchored file is not
re-verified by the scheduler. A v0.2.5 prompt moves anchors *into* the
chain as `ExternalTimeAnchor` events so the self-verify pass naturally
covers them. The outbox row body has no per-row HMAC ; a v0.2.8 prompt
adds one.

## v0.1.2 USER.REPORT.UPGRADE.V2 additions

The threat-detection table above covers chain-internal scenarios. The
v0.1.2 report-side upgrade closes two report-level gaps that were
previously NOT DETECTED :

| Gap | Pre-v0.1.2 | v0.1.2 | Mechanism |
|---|---|---|---|
| **G7** — Producer omits an event from a periodic report (selective omission) | NOT DETECTED — verifier saw only `events_count` and had no way to enumerate | **DETECTED** | `range_merkle_root` (proto field 27) + 3 bracketing fields commit cryptographically to the exact event manifest. `RangeCompletenessVerifier` recomputes the root over `event_manifest[].event_hash` and refuses any mismatch. |
| **G9** — Tamper alert is unsigned, forgeable by anyone | NOT DETECTED — `ChainIntegrityDivergenceEvent` is a Spring event in clear | **DETECTED** | New `TamperReport` proto + `TamperReportSigner` + `TamperReportVerifier`. Emitted by `carvetrace tamper-report` CLI ; verified offline by anyone with the producer's public key. |
| **G10** — Compliance officer can't tell *when* a tamper happened | NOT DETECTED — no temporal anchoring on incident reports | **DETECTED** | `TamperWindowCalculator` brackets the divergence HLC with the most-recent pre-anchor and oldest post-anchor TSA tokens. Output : `"between <pre.utc> and <post.utc>"`. |
| **G8** — Report contains only pre-collected TSA anchors, not a fresh one | NOT DETECTED — report freshness anchored only to its `generated_at_hlc` | **DETECTED** | `carvetrace report --tsa-anchor-now` requests an RFC 3161 token over `chain_root` at report time. Failure surfaces via `tsa_anchor_now_attempted=true, succeeded=false` flags. |

## What you can tell a prospect today (v0.2.4)

> CarveTrace's producer self-verifies its chain on a 10-minute cadence
> by default. Any tampering by a party without the producer's private
> key is detected within one cycle and surfaces as a Spring event the
> customer hooks into their alerting. CarveTrace does not — and by
> design cannot — detect tampering by a party who controls the producer
> key ; that threat model is addressed by external anchor publishing in
> the v0.2.7 release.

The phrase "by design cannot" is correct and not evasive : detection
under a key-compromise scenario requires a cryptographic anchor
*outside* the producer's blast radius. CarveTrace's role is to ship that
anchor publishing reliably and verifiably, not to pretend the local
chain can self-defend against its own signing key.
