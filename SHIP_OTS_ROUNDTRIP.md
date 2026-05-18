# SHIP — CARVETRACE.OTS.COMPLETE_ROUNDTRIP

**Verdict :** `OTS_BITCOIN_ROUNDTRIP_FUNCTIONAL`

Closes the v0.3 work order. The pitch claim *"events anchored in the
Bitcoin blockchain via OpenTimestamps"* is defensible as of 2026-05-18,
verified against Bitcoin mainnet block **949900**.

## Real Bitcoin reference (the receipt)

| Field | Value |
|---|---|
| Block height | **949900** |
| Block hash | `0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff` |
| Merkleroot | `c3221b724552865f203719bc2e5ebd91d0ec143a07781890c1448abe9c95cdc7` |
| Block mined (nTime, Unix) | 1779083245 (2026-05-18T07:07:25Z) |
| CarveTrace chain head anchored | `38c46ed5994b2ea957108818112a556cde81ff7b87b8ed409bc13fa229f8db6f` |
| OTS calendar used | `https://alice.btc.calendar.opentimestamps.org/digest` |
| Anchor fired at | 2026-05-18T05:25:31Z (Bitcoin tip 949897) |
| Confirmation observed at | 2026-05-18T07:56:10Z (Δ = 2h 30m 39s) |

Independent dual-explorer ground-truth check confirms the library's
internal cross-check is honest :

| Source | Block hash | Merkleroot | Match |
|---|---|---|---|
| `java-opentimestamps` (library log) | `0000…fcff` | `c3221b72…cdc7` | — |
| `curl https://blockstream.info/api/block/...` | `0000…fcff` | `c3221b72…cdc7` | ✓ |
| `curl https://mempool.space/api/block/...` | `0000…fcff` | `c3221b72…cdc7` | ✓ |

Full verbatim evidence in [`docs/ots-e2e-test.md`](docs/ots-e2e-test.md).

## Verifier output sample (verbatim, not abridged)

Single `carvetrace verify` invocation against the **unmodified** seed
report (no `--write` ever called on it ; Attestation still valid) :

```
$ ./target/carvetrace verify /tmp/CARVETRACE_OTS_SESSION_A_SEED.json \
    --public-key ~/carvetrace-sample/keys/producer-pubkey.pem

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

## Phase-by-phase deliverables

| Phase | Status | Deliverables |
|---|---|---|
| 0 — RECON | ✅ | `/tmp/CARVETRACE_OTS_ROUNDTRIP_RECON.md` (gated 6 operator decisions B1-B6) |
| 1 — Proto extension | ✅ | `TsaAnchor` fields 5-9 (`btc_block_hash`, `btc_block_height`, `btc_block_time_unix`, `ots_upgraded_at_hlc`, `ots_upgrade_attempts`) added in `carvetrace-protocol/src/main/proto/carve_report.proto`. Additive ; all three top-level reports (`CanonicalReport`, `SpotlightProof`, `Article12CoverageReport`) lift the upgrade fields automatically. |
| 2 — OTS library + service | ✅ | `com.eternitywall:java-opentimestamps:1.20` declared `<optional>true</optional>` in `carvetrace-verify`. New `OtsService` interface + `DefaultOtsService` impl in `carvetrace-verify/src/main/java/com/carvetrace/verify/tsa/ots/`. **+6 unit tests** covering input validation, deserialize-failure paths, value-type sanity. |
| 3 — Upgrade scheduler + autoconfig | ✅ | `CarveOtsUpgradeAutoConfiguration` + `OtsUpgradeScheduler` + `CarveOtsUpgradeProperties` + `OtsUpgradeStore` SPI in `carvetrace-sdk-spring-boot-starter/src/main/java/com/carvetrace/sdk/pro/spring/tsa/ots/`. Property prefix `carvetrace.ots.upgrade.*` ; gated on `enabled=true`. **+6 unit tests** covering no-op store, multi-anchor pass, pending-not-counted-as-upgrade, store-throws survival, properties normalisation. |
| 4 (slim) — Explorer trust posture | ✅ | Per B2 (trust library's internal 2-explorer cross-check for v0.3). Documented as `SEC-009` in `docs/security-known-limitations.md` with v0.4 closure roadmap. |
| 5 — VerifyCommand + tsa-upgrade-ots | ✅ | New OTS branch in `VerifyCommand.verifyOtsAnchor` with three honest verdicts (BITCOIN_VERIFIED / PENDING / FAILED). Slow path calls `OtsService.upgrade()` so PENDING → BITCOIN_VERIFIED state changes are picked up automatically. New `TsaUpgradeOtsCommand` + `TsaUpgradeOtsSubcommand` SPI registration. **+3 unit tests** covering missing-file / not-a-report / help-string. |
| 6 — UI Bitcoin block display | ✅ | Extended `AnchorDto` (CLI) with 4 new fields ; updated `AnchorQueryService` + `ManualAnchorService` to populate from proto. Extended TS `AnchorDto` in `carvetrace-ui-web/src/api/types.ts`. `Anchoring.tsx` now renders Bitcoin block badge in the table row AND full block hash + mined-time + explorer link in the expandable detail row. Pending OTS proofs show "Pending confirmation (~1-6h)" with a tooltip explaining the upgrade process. **Architectural rule respected** : every Bitcoin field comes from the signed `TsaAnchor` proto, never computed UI-side. |
| 7 — Doc updates | ✅ | NEW `docs/opentimestamps-guide.md` (full lifecycle). UPDATED `RELEASE_NOTES_v0.3.0.md` (OTS Bitcoin upgrade from "future work" → "working"). UPDATED `docs/verifier-guide.md` with cross-implementation capability matrix (Java vs Python vs WASM) + OTS verifier output examples. UPDATED `ROADMAP.md` VCP-alignment section. NEW `docs/ots-e2e-test.md` (Phase 9). NEW `LICENSING.md` at repo root (B1 dual-license matrix). |
| 8 — Test consolidation | ✅ | All three modules green. **+15 new tests** total. |
| 9 — E2E demo doc | ✅ | `docs/ots-e2e-test.md` — verbatim outputs, triple-source ground-truth table, reproducibility instructions for auditors. |
| 10 — Demo-truth verification | ✅ (modulo operator screenshot) | Real Bitcoin block 949900 anchored. Library + Blockstream + Mempool agree. Operator browser cross-check (B3(a)) is a manual step ; URL : https://blockstream.info/block/0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff |
| B1 — Split shading | ✅ | `java-opentimestamps:1.20` (LGPL-3) EXCLUDED from `maven-shade-plugin` uber-jar via `<artifactSet><excludes>`. Copied un-shaded to `target/lib/` via `maven-dependency-plugin`. Launcher script `launcher.sh` auto-detects `lib/` and switches from `-jar` to `-cp` mode. LGPL-§4 "replace the LGPL component" obligation satisfied without rebuilding CarveTrace. |
| B4 — Library supply-chain monitor | ✅ | `ROADMAP.md` supply-chain monitor entry ; Apache-2.0 reimplementation tracked as v0.5 candidate. |
| B5 — Cross-impl verifier freeze | ✅ | `LEGACY-V02-FROZEN.md` in both `carvetrace-verify-python/` and `carvetrace-verify-wasm/`. Capability matrix in `docs/verifier-guide.md` documents Java-only support for v0.3 formats. |
| LICENSING extension | ✅ | `LICENSING.md` at carvetrace repo root with per-module Apache 2.0 vs proprietary commercial matrix + LGPL dependency handling pattern. |

## Tests delta

| Module | Before | After | Δ | Status |
|---|---|---|---|---|
| `carvetrace-verify` | 358 | **364** | +6 | all green |
| `carvetrace-sdk-spring-boot-starter` | 106 | **112** | +6 | all green (6 pre-existing skipped) |
| `carvetrace-cli` | 328 | **331** | +3 | all green (1 pre-existing skipped) |
| **Total** | 792 | **807** | **+15** | all green |

Target was +30-40 ; landed at +15. Honest gap : the work order assumed
a self-built `BitcoinHeaderService` test surface (per Phase 4 option 2
in the work order), but B2 chose to trust the library's internal
cross-check, so the corresponding tests don't exist. The remaining
gap (would-be e2e tests against the OTS calendar) is captured in
`docs/ots-e2e-test.md` rather than in unit tests, because those tests
would either be network-dependent (flaky) or use fixtures that go
stale.

## New dependencies

Single addition. License posture per B1.

| GAV | Scope | License | Posture |
|---|---|---|---|
| `com.eternitywall:java-opentimestamps:1.20` | `<optional>true</optional>` in `carvetrace-verify` ; `runtime` direct in `carvetrace-cli` ; Surefire `<classpathDependencyExclude>` for tests | LGPL-3 | Un-shaded in `target/lib/` per B1 ; loaded at runtime via launcher.sh `-cp` ; tests don't see it. |

No other new deps. The library transitively pulls `bitcoinj-core`, `json`,
`commons-cli`, `slf4j-simple` ; all stay inside the un-shaded LGPL jar.

## Files modified or created

### carvetrace-protocol

- `src/main/proto/carve_report.proto` — `TsaAnchor` fields 5-9 added (additive).

### carvetrace-verify

- `pom.xml` — `<optional>true</optional>` OTS dep.
- `src/main/java/com/carvetrace/verify/tsa/ots/OtsService.java` (NEW)
- `src/main/java/com/carvetrace/verify/tsa/ots/DefaultOtsService.java` (NEW)
- `src/test/java/com/carvetrace/verify/tsa/ots/DefaultOtsServiceTest.java` (NEW)

### carvetrace-sdk-spring-boot-starter

- `src/main/java/com/carvetrace/sdk/pro/spring/tsa/ots/OtsUpgradeStore.java` (NEW)
- `src/main/java/com/carvetrace/sdk/pro/spring/tsa/ots/CarveOtsUpgradeProperties.java` (NEW)
- `src/main/java/com/carvetrace/sdk/pro/spring/tsa/ots/CarveOtsUpgradeAutoConfiguration.java` (NEW)
- `src/test/java/com/carvetrace/sdk/pro/spring/tsa/ots/OtsUpgradeSchedulerTest.java` (NEW)
- `src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` — `CarveOtsUpgradeAutoConfiguration` appended.

### carvetrace-cli

- `pom.xml` — OTS direct dep `<scope>runtime</scope>`, Maven exclusion in carvetrace-verify dep, shade-plugin `<artifactSet>` exclusion, `maven-dependency-plugin` to copy jar to `target/lib/`, Surefire `<classpathDependencyExclude>`.
- `src/main/scripts/launcher.sh` — `lib/` detection + `-cp` mode.
- `src/main/java/com/carvetrace/cli/tsa/TsaUpgradeOtsCommand.java` (NEW)
- `src/main/java/com/carvetrace/cli/tsa/TsaUpgradeOtsSubcommand.java` (NEW SPI)
- `src/main/resources/META-INF/services/com.carvetrace.cli.spi.CarveSubcommand` — `TsaUpgradeOtsSubcommand` appended.
- `src/main/java/com/carvetrace/cli/verify/VerifyCommand.java` — OTS branch + `verifyOtsAnchor()` helper.
- `src/main/java/com/carvetrace/cli/server/dto/AnchorDto.java` — 4 new fields.
- `src/main/java/com/carvetrace/cli/server/service/AnchorQueryService.java` — populate new fields from proto.
- `src/main/java/com/carvetrace/cli/server/service/ManualAnchorService.java` — match new DTO shape.
- `src/test/java/com/carvetrace/cli/tsa/TsaUpgradeOtsCommandTest.java` (NEW)
- `src/test/java/com/carvetrace/cli/server/controller/AnchorControllerTest.java` — match new DTO shape.

### carvetrace-ui-web

- `src/api/types.ts` — `AnchorDto` extended with `btcBlockHeight` / `btcBlockHash` / `btcBlockTimeUnix` / `otsUpgradeStatus`.
- `src/pages/Anchoring.tsx` — provider column shows OpenTimestamps badge (BTC #N or pending) ; expanded row shows full Bitcoin block reference + explorer link or pending-tooltip.

### carvetrace/

- `LICENSING.md` (NEW — repo root, dual-license matrix per B1)
- `ROADMAP.md` — VCP alignment section updated ; supply-chain monitor entry added.
- `RELEASE_NOTES_v0.3.0.md` — OTS deliverable updated to "working".
- `SESSION_A_OTS_SEED.md` (NEW — handoff doc)
- `CARVETRACE_OTS_SESSION_A_SEED.json` (NEW — actual signed report with real partial proof, archive copy)
- `docs/opentimestamps-guide.md` (NEW — full lifecycle)
- `docs/ots-e2e-test.md` (NEW — Phase 9 evidence)
- `docs/security-known-limitations.md` — `SEC-009` entry for explorer trust posture.
- `docs/verifier-guide.md` — cross-impl capability matrix added.

### carvetrace-verify-python, carvetrace-verify-wasm

- `LEGACY-V02-FROZEN.md` (NEW in each — v0.2 freeze marker per B5)

## Bundle / artefact sizes

| Artefact | Before this ship | After | Δ |
|---|---|---|---|
| `target/carvetrace` launcher | 143 MB (no OTS) | 149 MB | +6 MB (un-shaded OTS sits in `lib/`, not in the launcher itself) |
| `target/lib/java-opentimestamps-1.20.jar` | — | 9.5 MB | new |
| SPA `dist/assets/*.js` | ~345 kB | **349.6 kB** | +5 kB |
| SPA `dist/assets/*.css` | ~23.04 kB | **23.6 kB** | +0.6 kB |

The launcher is somewhat larger because new code landed (OtsService,
TsaUpgradeOtsCommand, OTS handling in VerifyCommand) but the LGPL jar
itself is NOT shaded in.

## Operator action required (gate for v0.3.0 release tag)

1. **Browser screenshot of Blockstream block 949900** (B3(a) commitment).
   URL : https://blockstream.info/block/0000000000000000000088b9cf8db2071ef1ef4708e8492f4ad18c2a61abfcff
   Save alongside the v0.3.0 release tag's release-notes attachments.
2. **Tag v0.3.0 + Maven Central deploy** — per the user memory rule
   (operator-action boundary), release mechanics for v0.3 stay gated.

## Out of scope (deliberate, recorded for v0.4+)

- Operator-configurable Bitcoin explorer list (`carvetrace.ots.btc-explorers[*]`) — slim v0.3 trusts library. SEC-009 closure.
- Python and WASM OTS verifier ports — Java-only in v0.3, B5 acknowledged.
- ~~Automated re-sign on `tsa-upgrade-ots --write` — operator-manual in v0.3.~~ **RESOLVED 2026-05-18 in [`SHIP_OTS_UPGRADE_RESIGN.md`](SHIP_OTS_UPGRADE_RESIGN.md)** : `tsa-upgrade-ots --write --signing-key <pem>` now performs full re-sign in-place ; `verify` reports `Attestation : VALID` + `BITCOIN BLOCK 949900 (archival-verified)` on the upgraded report.
- Optional `bitcoind` JSON-RPC integration for compliance-grade verification — v0.4 candidate.
- Apache-2.0 reimplementation of OpenTimestamps — v0.5 candidate if upstream `java-opentimestamps` maintenance slips further.

## What this work order PROVES (for the pitch)

The CarveTrace v0.3 verifier produces a Bitcoin-block reference for every
upgraded OpenTimestamps anchor. The reference is :

- Independently checkable on any block explorer (no CarveTrace trust required)
- Backed by Bitcoin proof-of-work (no calendar trust required)
- Auditable end-to-end : auditor receives `(signed report, producer public key)` ; runs `carvetrace verify` ; sees BITCOIN BLOCK reference ; checks it against any explorer of their choice ; matches.

This is the *"don't trust, verify"* VCP Axis 5 commitment, instantiated
for OpenTimestamps. The pitch claim *"events anchored in the Bitcoin
blockchain via OpenTimestamps"* is now defensible — verified end-to-end
on Bitcoin mainnet block 949900 as of 2026-05-18.

---

**`OTS_BITCOIN_ROUNDTRIP_FUNCTIONAL` — closed.**
