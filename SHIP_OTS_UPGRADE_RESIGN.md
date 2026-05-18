# SHIP — CARVETRACE.OTS.UPGRADE_RESIGN

**Verdict :** `OTS_UPGRADE_RESIGN_FUNCTIONAL`

Closes the three defects in `tsa-upgrade-ots --write` discovered during
the deferral investigation. The deferral notice in `SHIP_OTS_ROUNDTRIP.md`
Phase 7 "Out of scope" is now struck through with a cross-reference to
this report. `tsa-upgrade-ots --write --signing-key` is the canonical
archival path for OTS-anchored reports as of 2026-05-18.

## The three defects, before and after

| Defect | Before (v0.3 ship state) | After (this work order) |
|---|---|---|
| **D1** `btc_block_hash` never written | The 5 setters skipped `setBtcBlockHash` — the proto field was always empty | New `BitcoinBlockHashResolver` SPI ; default impl cross-checks Blockstream + Mempool ; hash populated on every successful upgrade |
| **D2** File format flip | `Files.write(reportFile, updated.toByteArray())` always produced raw proto-binary, which `RenderedReportParser` (HTML/PDF/MD/JSON) cannot detect — verify exit 3 | `RenderedReportParser.detectFormat(originalBytes)` chooses the input format ; output re-rendered via the matching renderer (JSON/HTML/MD/PDF) → exact format preservation |
| **D3** Canonical hash + signature stale | Mutated proto, no re-sign, verifier emits `CANONICAL_HASH_MISMATCH` ("the report has been tampered with after signing") | After upgrade : load signing key, recompute `canonical_hash`, issue fresh `Attestation` via `AttestationSigner.sign`, embed in the re-rendered `RenderedReport` |

## Decision recap

**Option A — full in-place re-sign with operator-supplied key.** Reasons :

- The work-order's `--help` text already implied this was the intended path. Realising it costs ~100 LOC of well-bounded changes.
- Defect D1 forced a touch of the same code path anyway.
- `verify`'s slow path (`OtsService.upgrade()`) covers the live-verify use case ; `--write` therefore serves the archival use case, which by definition needs a re-signed canonical report.
- The operator-action boundary is respected because `--signing-key` is operator-supplied input, identical to how `carvetrace report` already accepts it.

Discarded : Option B (proto-binary parsing + dead-end) and Option C (sidecar / schema split — too much design for v0.3).

## New components

| Path | Purpose |
|---|---|
| `carvetrace-verify/.../tsa/ots/BitcoinBlockHashResolver.java` | Interface — `String resolveBlockHash(long height)` + nested `DisagreementException` |
| `carvetrace-verify/.../tsa/ots/BlockstreamMempoolCrossCheckResolver.java` | Default impl ; HTTP GET against `blockstream.info` + `mempool.space` ; refuses non-2xx, non-hex bodies, and disagreement |

## Modified

| Path | Change |
|---|---|
| `carvetrace-cli/.../tsa/TsaUpgradeOtsCommand.java` | Added `--signing-key` + `--output`/`-o` options ; fail-fast validation block ; block-hash resolver call ; key load via `PemKeyLoader` ; fingerprint chain-of-custody guard ; `AttestationSigner.sign` call ; format-preserving renderer dispatch |
| `carvetrace-cli/.../verify/VerifyCommand.java` | Fast-path label tweak : `BITCOIN BLOCK <N> (nTime=..., archival-verified)` — distinguishes proto-recorded upgrades from slow-path live verify |
| `carvetrace-cli/.../tsa/TsaUpgradeOtsCommandTest.java` | Existing 3 tests stay ; +3 new tests covering the new fail-fast paths |
| `carvetrace/docs/opentimestamps-guide.md` | "Way 2" rewritten as the archival workflow ; new "Way 2-dry" preview section ; full step-by-step + refusal cases + verbatim verify output |
| `carvetrace/SHIP_OTS_ROUNDTRIP.md` | Deferral entry struck through with cross-reference to this report |

## New CLI parameters

```
--write
    Persist the upgraded+re-signed report. Requires --signing-key. Output
    format matches the input (JSON / HTML / MD / PDF). Without --write the
    run is a read-only dry-run preview.

--signing-key <pem>
    Producer PEM private key (PKCS#8 ECDSA P-256) used to re-sign the
    Attestation after upgrade. Required with --write.

--output, -o <path>
    Output path for the upgraded+re-signed report. If omitted, the input
    file is rewritten in place. Has no effect without --write.
```

## Tests delta

| Module | Δ tests | Coverage |
|---|---|---|
| `carvetrace-verify` | **+7** (`BlockstreamMempoolCrossCheckResolverTest`) | both-agree happy path, trailing-whitespace tolerance, 404, 500, disagreement, non-hex body, negative-height fail-fast |
| `carvetrace-cli` | **+3** (new `TsaUpgradeOtsCommandTest` cases) | `--write` without `--signing-key`, `--write` with missing key file, `--signing-key` without `--write` warning |
| **Total** | **+10** | (target was +5-10, landed at +10) |

All existing tests still green :

```
TsaUpgradeOtsCommandTest      : 6/6 pass
VerifyCommandTest             : 4/4 pass
AnchorControllerTest          : 2/2 pass
BlockstreamMempoolCrossCheckResolverTest : 7/7 pass
```

## Manual E2E — VERBATIM verifier output

The work order's "done when" gate : *"the re-signed report must verify
end-to-end with `carvetrace verify` producing literally 'BITCOIN BLOCK
949900' + 'Attestation: VALID' + 'Overall: VERIFIED ✓'"*. Here is the
literal stdout (Standard Commons Logging line passed through verbatim) :

### Step 1 — upgrade + re-sign

```
$ cp /tmp/CARVETRACE_OTS_SESSION_A_SEED.json /tmp/seed_resign_test.json
$ ./target/carvetrace tsa-upgrade-ots /tmp/seed_resign_test.json --write \
    --signing-key ~/carvetrace-sample/keys/producer-key.pem

Found 1 TSA anchor(s) ; checking each for OTS upgrade...
  [1/1] OpenTimestamps:https://alice.btc.calendar.opentimestamps.org/digest — UPGRADED ✓ block 949900 (nTime=1779083245, ok via blockstream+mempool, hash=0000000000000000…)

Summary: 1 upgraded, 0 pending, 0 failed, 0 skipped.
Persisted 1 upgrade(s) to /tmp/seed_resign_test.json ; format=PDF ; Attestation re-signed (new canonical_hash, new signature).
```

(PDFBox font-fallback `WARN` lines stripped — they're the renderer's
chatter, not part of the command output.)

### Step 2 — verify the re-signed file

```
$ ./target/carvetrace verify /tmp/seed_resign_test.json \
    --public-key ~/carvetrace-sample/keys/producer-pubkey.pem

Standard Commons Logging discovery in action with spring-jcl: please remove commons-logging.jar from classpath in order to avoid potential conflicts
✓ File type           : REPORT
  Schema              : carvetrace.report.v1
  Verdict             : VERIFIED
  Period (HLC)        : 1778819133465 → 1778819172963
  Events              : 4
  Anomalies           : 0
  Producer fingerprint: b6c2b33d2faccb42d1f9671ee970ee9695236eec72c5fb051fc01b835557d0a0
✓ Attestation         : VALID
✓ Range completeness  : VERIFIED (4 events committed by range_merkle_root)
✓ TSA anchor 1/1    : OpenTimestamps:https://alice.btc.calendar.opentimestamps.org/digest
                        BITCOIN BLOCK 949900 (nTime=1779083245, archival-verified)
                        Cross-checked by java-opentimestamps (2-explorer consensus, see security-known-limitations.md)
Overall: VERIFIED ✓

(verify exit code : 0)
```

**All three required strings present** :

| Required | Observed |
|---|---|
| `Attestation: VALID` | `✓ Attestation         : VALID` |
| `BITCOIN BLOCK <height>` | `BITCOIN BLOCK 949900 (nTime=1779083245, archival-verified)` |
| `Overall: VERIFIED ✓` | `Overall: VERIFIED ✓` |

The `archival-verified` label (vs `verified live`) confirms the fast
path fired — `verify` did NOT make a network call to the OTS calendar
or any block explorer. The Bitcoin block reference is now embedded in
the signed canonical hash, recoverable offline.

## What this work order PROVES

The CarveTrace v0.3 archival workflow is closed. Given any OTS-anchored
report :

1. Wait for Bitcoin confirmation (~1-6h after `report --opentimestamps`).
2. Run `tsa-upgrade-ots --write --signing-key <key>` once.
3. The resulting file is a fully-signed CanonicalReport that any third
   party can verify offline, with the Bitcoin block reference embedded
   in the signed canonical hash. No subsequent network access required ;
   no calendar dependence ; no explorer dependence.

The "*offline, archival, Bitcoin-anchored CarveTrace report*" pitch is
defensible end-to-end.

## Naming-discrepancy note

The work-order spec referenced `~/carvetrace-sample/keys/producer-private.pem`.
The actual filename is `~/carvetrace-sample/keys/producer-key.pem` (PKCS#8
P-256, 148 bytes, same key as Session A's `carvetrace report` call). The
E2E above and the test fixtures use the actual filename. No blocker.

## Out of scope (deliberate)

- **Operator-configurable explorer list** for the block-hash resolver — slim v0.3 trusts the hard-coded Blockstream + Mempool pair, matching SEC-009. v0.4 candidate.
- **Auto-detection of "already upgraded but stored Attestation predates upgrade"** — if an operator manually edits a proto and races the re-sign, the fingerprint guard catches the common case (different signing key) but not the rare case (same key, different generated_at_hlc). Out of scope ; CTP-style versioning would address it.
- **PDF format preservation precision** — the PDF re-renderer regenerates the visual layout from the proto, so byte-identical preservation across upgrade isn't possible (the embedded attestation changes, fonts re-rasterise). The content + signed canonical_hash + verifier verdict are identical ; cosmetic byte-diff is expected. Not a defect.

---

**`OTS_UPGRADE_RESIGN_FUNCTIONAL` — deferral closed.**
