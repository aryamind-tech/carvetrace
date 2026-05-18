# OpenTimestamps end-to-end test — block 949900

Captures the **real** Session A → Session B roundtrip executed on
2026-05-18 against Bitcoin mainnet. Every block hash, merkleroot, and
timestamp below is reproducible from public Bitcoin sources.

This document is the operator-facing artefact for the
*CARVETRACE.OTS.COMPLETE_ROUNDTRIP* work order's Phase 9/10 demo-truth
assertion : *"If any step fails or is faked, the work order is NOT done."*

---

## Test harness

| Component | Path / version |
|---|---|
| CarveTrace CLI launcher | `target/carvetrace` (built from carvetrace-cli at HEAD) |
| LGPL companion jar (`target/lib/`) | `java-opentimestamps-1.20.jar` (split-shade per B1) |
| Carve-data | `~/carvetrace-sample/ai-data` (4 chain events, pre-existing sample) |
| Producer signing key | `~/carvetrace-sample/keys/producer-key.pem` |
| Producer public key (verify side) | `~/carvetrace-sample/keys/producer-pubkey.pem` |
| OTS calendar | `https://alice.btc.calendar.opentimestamps.org/digest` |
| Block explorers cross-checked | Blockstream.info + Mempool.space (the library's internal pair, per security-known-limitations.md SEC-009) |

## Step 1 — fire the anchor (Session A close)

```bash
./target/carvetrace report \
    --carve-data ~/carvetrace-sample/ai-data \
    --signing-key ~/carvetrace-sample/keys/producer-key.pem \
    --output /tmp/CARVETRACE_OTS_SESSION_A_SEED.json \
    --opentimestamps
```

Wall-clock at fire : **2026-05-18T05:25:31Z** (Europe/Paris 06:25)
Bitcoin tip at fire : **block 949897**

The OTS calendar accepted the chain head and returned a partial proof
embedded in the signed CanonicalReport.

## Step 2 — pre-upgrade verify (honest PENDING state)

```bash
./target/carvetrace verify /tmp/CARVETRACE_OTS_SESSION_A_SEED.json \
    --public-key ~/carvetrace-sample/keys/producer-pubkey.pem
```

Verbatim output :

```
✓ File type           : REPORT
  Schema              : carvetrace.report.v1
  Verdict             : VERIFIED
  Period (HLC)        : 1778819133465 → 1778819172963
  Events              : 4
  Anomalies           : 0
  Producer fingerprint: b6c2b33d2faccb42d1f9671ee970ee9695236eec72c5fb051fc01b835557d0a0
✓ Attestation         : VALID
✓ Range completeness  : VERIFIED (4 events committed by range_merkle_root)
⏳ TSA anchor 1/1    : PENDING_BITCOIN_CONFIRMATION (OpenTimestamps:https://alice.btc.calendar.opentimestamps.org/digest)
                        Partial proof valid ; not yet bundled into a Bitcoin block. Re-run `carvetrace tsa upgrade-ots` after ~1-6h to upgrade.
Overall: VERIFIED ✓
```

The **⏳ PENDING_BITCOIN_CONFIRMATION** line is the honest pre-upgrade
verdict. The partial proof is cryptographically valid (it commits the
calendar to publishing the chain head into Bitcoin) but the Bitcoin
block hasn't been mined yet.

## Step 3 — wait for Bitcoin

Documented window : 1-6 h. Actual time observed : **~2 h 31 min**.

| Marker | Value |
|---|---|
| Fire | 2026-05-18T05:25:31Z (tip 949897) |
| Upgrade observed | 2026-05-18T07:56:10Z (tip 949910, anchor in block 949900) |
| Δ wall-clock | 2 h 30 m 39 s |
| Δ blocks | 13 blocks |

## Step 4 — run `tsa-upgrade-ots` (dry-run, no file mutation)

```bash
./target/carvetrace tsa-upgrade-ots /tmp/CARVETRACE_OTS_SESSION_A_SEED.json
```

Verbatim (key lines only ; PDFBox / SAX noise stripped) :

```
Found 1 TSA anchor(s) ; checking each for OTS upgrade...
Got 1 attestation(s) from https://alice.btc.calendar.opentimestamps.org
https://blockstream.info/api/block-height/949900 0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff
https://blockstream.info/api/block/0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff BlockHeader{merkleroot='c3221b724552865f203719bc2e5ebd91d0ec143a07781890c1448abe9c95cdc7', blockHash='0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff', time='1779083245'}
Lite-client verification, assuming block 0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff is valid
  [1/1] OpenTimestamps:https://alice.btc.calendar.opentimestamps.org/digest — UPGRADED ✓ block 949900 (nTime=1779083245, ok via blockstream+mempool)

Summary: 1 upgraded, 0 pending, 0 failed, 0 skipped.
(Dry-run — pass --write to persist these upgrades.)

Upgraded anchor chain heads (for explorer cross-check):
  block 949900  chain-head=38c46ed5994b2ea957108818112a556cde81ff7b87b8ed409bc13fa229f8db6f
```

The lines beginning `https://blockstream.info/...` and the line that
mentions `BlockHeader{merkleroot='c3221b72...'}` are the
`java-opentimestamps:1.20` library's own internal log lines as it
queries the explorers — these are not CarveTrace-side print statements,
they are the library's transparent evidence.

## Step 5 — independent dual-explorer ground-truth check

To prove the library's cross-check is honest (per the work-order
anti-pattern : *"never accept a Merkle root from just one explorer"*),
the same block was queried out-of-band :

```bash
curl -s https://blockstream.info/api/block/0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff
curl -s https://mempool.space/api/block/0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff
```

Both APIs returned identical canonical fields :

| Field | Blockstream | Mempool | Library report |
|---|---|---|---|
| `id` (block hash) | `0000…88b9cf8d…fcff` | `0000…88b9cf8d…fcff` | `0000…88b9cf8d…fcff` |
| `height` | 949900 | 949900 | 949900 |
| `timestamp` | 1779083245 | 1779083245 | 1779083245 |
| `merkle_root` | `c3221b72…cdc7` | `c3221b72…cdc7` | `c3221b72…cdc7` |

**Three independent sources agree.** The merkleroot the OTS library
verified against is the same merkleroot Bitcoin mainnet's consensus
agrees on. The library's 2-explorer cross-check is acting as advertised.

## Step 6 — post-upgrade `verify` (live OTS-aware slow path)

```bash
./target/carvetrace verify /tmp/CARVETRACE_OTS_SESSION_A_SEED.json \
    --public-key ~/carvetrace-sample/keys/producer-pubkey.pem
```

Verbatim :

```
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
                        BITCOIN BLOCK 949900 (nTime=1779083245, verified live)
                        Cross-checked by java-opentimestamps (2-explorer consensus)
Overall: VERIFIED ✓
```

This is the post-upgrade Bitcoin-confirmed verdict. The verifier did NOT
need an out-of-band `tsa-upgrade-ots` round-trip ; the slow path inside
`verifyOtsAnchor()` calls `OtsService.upgrade()` (not `verify()` alone)
so the live calendar response is consulted on every `verify` invocation.

**The original report bytes are UNCHANGED on disk.** No `--write` was
called against the seed file. The Attestation therefore still validates
(it signed canonical hash of the original bytes, which we haven't
mutated).

## Step 7 — operator browser cross-check (Phase 10 B3(a))

The operator must independently open Blockstream.info in a browser and
take a screenshot showing block 949900 with the expected merkleroot.
Suggested URL :

```
https://blockstream.info/block/0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff
```

Expected screenshot contents :
- Block height : 949900
- Block hash : `0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff`
- Merkle root : `c3221b724552865f203719bc2e5ebd91d0ec143a07781890c1448abe9c95cdc7`
- Block time : 2026-05-18 (UTC ~07:00ish ; nTime 1779083245)

Save the screenshot alongside the v0.3 release tag's release notes.

## Reproducibility for auditors

A third-party auditor with no access to the operator's filesystem can
verify the end-to-end claim by :

1. Receiving `CARVETRACE_OTS_SESSION_A_SEED.json` + `producer-pubkey.pem`.
2. Running `carvetrace verify <file> --public-key <pem>` ; expecting
   `BITCOIN BLOCK 949900` in the output (or `PENDING_BITCOIN_CONFIRMATION`
   if the OTS calendar happens to be unreachable from their network ;
   in which case they can retry, or run `tsa-upgrade-ots --write`
   first).
3. Reading `c3221b724552865f203719bc2e5ebd91d0ec143a07781890c1448abe9c95cdc7`
   from the verifier's output ; opening the same block on
   any block explorer of their choice (Blockstream, Mempool, mempool.observer,
   a local `bitcoind`, etc.) ; confirming the merkleroot matches.

This is the VCP Axis 5 *"don't trust, verify"* commitment for OTS-anchored
events : the auditor does NOT need to trust CarveTrace, the OTS calendar,
or the explorer choice. They need only trust Bitcoin's proof-of-work.

## Verdict

**OTS_BITCOIN_ROUNDTRIP_FUNCTIONAL as of 2026-05-18, verified against
Bitcoin mainnet block 949900** (hash `0000…88b9cf8d…fcff`, merkleroot
`c3221b72…cdc7`, nTime 1779083245 = 2026-05-18T07:07:25Z).

The pitch claim *"events anchored in the Bitcoin blockchain via
OpenTimestamps"* is defensible against any auditor with an Internet
connection.
