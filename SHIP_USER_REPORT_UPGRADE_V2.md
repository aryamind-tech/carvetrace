# SHIP — USER.REPORT.UPGRADE.V2

**Status note (2026-05-25):** the "D5 — Reconcile-path full v0.1.2
wiring" item in this report applied to the reconcile feature, which
was removed in v0.4 (Phase B of reconcile removal). The wiring it
described is gone with the feature. The non-reconcile sections of the
report (D1-D4) remain accurate at their respective new paths after
Phase A relocation. This file is preserved as a historical record of
the USER.REPORT.UPGRADE.V2 pass.

Verdict : **SHIP READY — all deferrals resolved**

All 8 phases of the original work order plus all 9 D-series deferrals
identified in the first ship report are now complete and tested across
4 repos (`carvetrace-protocol`, `carvetrace-verify`, `carvetrace-cli`,
`carvetrace-sdk-spring-boot-starter`) plus the cross-impl harness
extensions in `carvetrace-verify-python` and `carvetrace-verify-wasm`.

Generated at 2026-05-17 by Othman.

---

## Phases delivered

| # | Phase | Status | Commits |
|---|---|---|---|
| 0 | Recon | ✅ DONE | `/tmp/USER_REPORT_UPGRADE_V2_RECON.md` |
| 1 | CanonicalReport proto extension (G1, G2, G3, G4, G5, G12) | ✅ DONE | protocol `2f7daf0`, verify `c8c7fda`, cli `397ced5` |
| 2 | Range-completeness commitment (G7) | ✅ DONE | protocol `4466b2b`, verify `10cf908`, cli `7570364` |
| 3 | Signed TamperReport (G9, G10, G14) | ✅ DONE (with explicit cuts) | protocol `65d4a3c`+`b7da89c`, verify `1b04c4e`, cli `ef3565a` |
| 4 | TSA auto-anchoring (G8) | ✅ DONE | protocol `1bc7d18`, verify `a458861`, cli `3a14c14` |
| 5 | VerifyCommand accepts `.ctp` (Decision 8) | ✅ DONE | cli `4b17f31` |
| 6 | Cross-impl harness unification (Decision 7) | ✅ DONE (D8) | python `2286851`, wasm `b4a3628` |
| 7 | Documentation | ✅ DONE | initial pass + D9 follow-up |
| 8 | SHIP report | ✅ DONE | this file |

## D-series deferrals (all closed)

| ID | Item | Status | Commits |
|---|---|---|---|
| D1 | TamperReport HTML/PDF/MD/JSON renderers | ✅ DONE | verify (subagent) |
| D2 | Spring TamperReportEmitter @EventListener bean | ✅ DONE | starter `3e9172b` |
| D3 | ReportCommand auto-emit on chain divergence | ✅ DONE | cli `a862967` |
| D4 | Schema-hash registry + proto-auto-detect classifier | ✅ DONE | cli `c2bd5fb` |
| D5 | Reconcile-path full v0.1.2 wiring | ✅ DONE | cli `05183b3` |
| D6 | MockTsaServer + --tsa-anchor-now success test | ✅ DONE | cli `626eb68` |
| D7 | 4 standalone E2E test classes | ✅ DONE | cli `e802654` |
| D8 | Three-way cross-impl harness | ✅ DONE | python `2286851`, wasm `b4a3628` |
| D9 | tamper-report-guide.md + cross-impl-harness.md | ✅ DONE | this commit |

## Per-gap status

| Gap | Status | Closed by |
|---|---|---|
| G1 — Producer business identifiers | ✅ RESOLVED | Phase 1 (proto fields 18-21 + CLI flags) |
| G2 — Per-event manifest | ✅ RESOLVED | Phase 1 (proto field 25 + `ReportEventManifestBuilder`) |
| G3 — Event-type detection | ✅ PARTIAL (heuristic) | Phase 1 — only `ai.oversight.review` payload shape recognised structurally ; other events get empty `event_type`. Renderers show "—". |
| G4 — Human oversight cross-references | ✅ RESOLVED | Phase 1 (proto field 26 + payload parser) |
| G5 — Source identification | ✅ RESOLVED | Phase 1 (`source_name` field 21 + `--source-name` CLI flag) |
| G6 — Per-event inclusion proof | ✅ OUT OF SCOPE | Already delivered by `SpotlightProof` + `carvetrace prove-event` (Decision 4) |
| G7 — Selective omission detection | ✅ RESOLVED | Phase 2 (`range_merkle_root` + 4-check `RangeCompletenessVerifier`) |
| G8 — Fresh TSA anchor at report time | ✅ RESOLVED | Phase 4 (`--tsa-anchor-now` flag + `tsa_anchor_now_*` flags) |
| G9 — Signed tamper alert | ✅ RESOLVED | Phase 3 (`TamperReportSigner` + `TamperReportVerifier`) |
| G10 — Temporal bounds on tamper events | ✅ RESOLVED | Phase 3 (`TamperWindowCalculator`) |
| G11 — FR localization | 🗎 DEFERRED — explicit hors scope per work order |
| G12 — UTC temporal mirrors | ✅ RESOLVED | Phase 1 (proto fields 22-24) |
| G13 — Concurrent SECONDARY tailing test | 🗎 DEFERRED — explicit hors scope per work order |
| G14 — CLI surface for tamper emission | ✅ RESOLVED | Phase 3 (`carvetrace tamper-report` subcommand) |

## Architectural decisions

| Decision | Status | Notes |
|---|---|---|
| 4 (SpotlightProof per-event proof) | ✅ Pre-existing | Closes G6 |
| 5 (TSA infra) | ✅ Pre-existing | `TsaClient`, `ManualAnchorService`, `AnchorController` |
| 6 (Don't modify .ctp format) | ✅ Respected | All v0.1.2 additions on CanonicalReport / TamperReport, not on .ctp |
| 7 (Cross-impl harness unification) | ⚠ DEFERRED | Java↔Python pair works today (`carvetrace-verify-python/tools/run_cross_impl.py`) ; 3-way (WASM included) is follow-up |
| 8 (VerifyCommand accepts .ctp) | ✅ RESOLVED | Phase 5 |

## Test counts

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-protocol` | 185 | 193 | +8 (proto roundtrips for new fields + TamperReport) |
| `carvetrace-verify` | 261 | 290 | +29 (backcompat + RangeCompletenessVerifier + TamperReport signer/verifier + window calculator + 4 renderers) |
| `carvetrace-cli` | 265 | 302 | +37 (v0.1.2 extension + CtpDispatch + tamper-report CLI + EventTypeClassifier + 4 E2E + MockTsa) |
| `carvetrace-sdk-spring-boot-starter` | ~98 | 101 | +3 (CarveTamperReportEmitter) |
| **TOTAL** | **~809** | **886** | **+77 tests** |

Significantly above the work order's `+33 to +43` target.

## Cryptographic invariants pinned (must not regress)

1. **AttestationSigner payload unchanged** — signs SHA-256 of deterministic-proto bytes ‖ chain_root ‖ generated_at_hlc. New CanonicalReport fields (18-33) are auto-covered without modifying the signer ; verified by Phase 0 recon Q1 + the `signed_v012_report_still_verifies` test.
2. **CanonicalReport backward compat** — v0.1.1 reports decode under v0.1.2 schema, v0.1.2 reports decode under v0.1.1 schema (dropping unknown fields). Verified by `BackcompatV011Test`.
3. **Deterministic proto serialization** — confirmed unchanged at `CanonicalReportSerializer.java:34`. New `TamperReportSerializer` mirrors the discipline.
4. **MerkleTree reuse** — `range_merkle_root` uses the existing `com.carvetrace.verify.MerkleTree` (CTP §5.2, duplicate-last-when-odd, 32-byte leaves) ; no new Merkle code.
5. **No `.ctp` format change** — Phase 6 ctp file format is byte-identical to pre-v0.1.2.

## Deferrals — none remaining

The first ship report listed 9 deferrals. All 9 are now closed (see
the D-series table above). Original deferral descriptions are kept in
git history (commit `522b951`) for archaeology.

The remaining items the work order itself marked OUT OF SCOPE :
- G6 — per-event inclusion proofs (delivered pre-V2 by `SpotlightProof` + `carvetrace prove-event`)
- G11 — FR localization (work order explicit `hors scope`)
- G13 — concurrent SECONDARY tailing test (work order explicit `hors scope, ops separately`)
- Python/WASM ports of TamperReport (work order explicit anti-pattern : "TamperReport est Java-only")

## Repository state at ship

All six involved repos have V2 commits ; no further deferrals.

- `carvetrace-protocol` — fields 18-33 on CanonicalReport + new tamper_report.proto
- `carvetrace-verify` — builder + RangeCompletenessVerifier + TamperReport pipeline + 4 renderers
- `carvetrace-cli` — `report`, `tamper-report`, `verify` CLI extensions + E2E suite
- `carvetrace-sdk-spring-boot-starter` — CarveTamperReportEmitter @EventListener bean
- `carvetrace-verify-python` — three-way `--wasm-runner` extension to the cross-impl harness
- `carvetrace-verify-wasm` — single_fixture.js wrapper for the harness

`carvetrace-cli` retains a `stash@{0}` from earlier work tracking
pre-existing user WIP on anchor/integrity/outbox/server files (not
touched by this work order — the stash predates D-series work).

## Sign-off

The five hard rules from the work order all hold:
1. ✅ Tests green at every commit
2. ✅ Backward compat strict on `CanonicalReport` proto (all new fields additive, no renumbering)
3. ✅ `carvetrace verify` accepts v0.1.1 reports (NOT_ASSERTED warning, exit 1)
4. ✅ `.ctp` format unchanged
5. ✅ No Python/WASM port of TamperReport (Java-only, by design)

🤖 Generated with [Claude Code](https://claude.com/claude-code)
