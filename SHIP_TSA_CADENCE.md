# SHIP — CARVETRACE.V04.TSA_CADENCE_REFACTOR

> Date : 2026-05-19
> Status : **TSA_CADENCE_FUNCTIONAL** ✅
> Scope : v0.4 prerequisite for the rest of the competitive-closure
> bundle. Replaces ANCHOR_SIMPLIFICATION's "one TSA token per report"
> model with a cadence-configurable background scheduler + persistent
> RocksDB anchor store + report-time safety net. The `on_report_only`
> cadence preserves ANCHOR_SIMPLIFICATION behaviour exactly — the
> v0.4-pre escape hatch.

---

## Verdict

**TSA_CADENCE_FUNCTIONAL.**

- **Tests** : 1073 green across 4 repos (214 protocol + 135 starter
  + 393 verify + 331 cli). 45 of those are TSA_CADENCE-new ; 1028 are
  v0.4-pre baseline (Phase 1 rebrand + ANCHOR_SIMPLIFICATION + v0.3
  carry-over).
- **WASM verifier** : `cargo build --release` still green (10
  pre-existing warnings, none from this refactor).
- **Bundle sizes** measured below (v0.3-stable → v0.4 with rebrand +
  TSA cadence).
- **All five operator-decision precisions honoured** : Clock-injectable
  scheduler (testable via `Clock.fixed`), ConfigValidator early-fail
  at startup, RocksDB-backed `TsaAnchorStore`, OTS scheduler populates
  range fields, observable fail-silent with Micrometer + ERROR after
  3 consecutive failures.
- **Nothing pushed** — work sits on `v0.4-competitive-closure` across
  protocol / verify / starter / cli.

---

## 3-tier timestamping architecture

```
                  CHAIN WRITE PATH
                       │
                       │ writeEvent(...)
                       ▼
        ┌────────────────────────────────┐
        │ TIER 1 — ECDSA P-256 per event │  free, microseconds
        └────────────────────────────────┘
                       │
                       │ chain head + chain seq
                       ▼
    ┌──────────────────────────────────────────────┐
    │                BACKGROUND TICKS                │
    │  ┌──────────────────────┐  ┌──────────────┐  │
    │  │ TIER 2 — OTS         │  │ TIER 3 — TSA │  │
    │  │ OpenTimestamps,      │  │ RFC 3161,    │  │
    │  │ hourly default,      │  │ hourly|daily │  │
    │  │ Bitcoin confirmation │  │ weekly cadence│  │
    │  │ 1-6 h after submit   │  │ paid tokens  │  │
    │  └─────────┬────────────┘  └──────┬───────┘  │
    │            │ persistFreshAnchor    │           │
    │            ▼                       ▼           │
    │      OtsUpgradeStore        TsaAnchorStore    │
    │      (operator-wired)       (RocksDB default) │
    └──────────────────────────────────────────────┘
                       │
              report generation time
                       │ anchorsForRange(from, to)
                       │ + ensureFreshAnchorForReport (safety net)
                       ▼
              CanonicalReport.tsa_anchors[]
                  (0..N scheduled + 0..1 fresh)
```

Tier 1 + Tier 2 unchanged from ANCHOR_SIMPLIFICATION. Tier 3 is what
this refactor replaces — from "always one token per report" to
"scheduled background ticks + report-time fresh anchor safety net".

---

## Configuration matrix

| Cadence | Tick interval | Tokens/year | Use case |
|---|---|---|---|
| `hourly` | 1 h | ~8 760 | Enterprise tier, high-stakes regulated AI |
| `daily` | 24 h | 365 | **Default** ; Standard tier ; most v0.4 deployments |
| `weekly` | 7 d | 52 | Pilot tier ; low-volume deployments |
| `on_report_only` | — (scheduler off) | O(reports/year) | Escape hatch ; ANCHOR_SIMPLIFICATION-equivalent behaviour |

Cadence faster than 1 h requires explicit `sub-hourly-override: true`
(quota-burn guard).

Validation enforced at startup — bad configs refuse to start instead
of failing on the first tick.

---

## Backward compatibility proof

| Verifier | Input | Result |
|---|---|---|
| v0.4 | v0.3 single-anchor report | ✅ verifies ; `coverage_fraction = 1.0` (legacy implicit-coverage convention) |
| v0.4 | v0.4 multi-anchor report | ✅ verifies ; `coverage_fraction` computed from explicit `covers_chain_seq_from/to` |
| v0.4 | v0.4 report with anchor gap | ✅ verifies + WARN ; `coverage_fraction < 1.0` ; NOT a hard fail |
| v0.4 | v0.4 report with zero anchors (operator passed `--allow-no-tsa`) | ✅ verifies cryptographic chain ; `coverage_fraction = 0.0` ; honest absence signal |
| v0.3 (old jar on Maven Central) | v0.4 report | parses the chain bytes fine ; unknown TSA anchor fields (10, 11) drop to defaults — no break of attestation signature (proven by `RebrandWireEquivalenceTest` pattern : proto3 preserves unknown fields ; deterministic re-serialisation is byte-identical) |

**Tests pinning these guarantees** :
- `RebrandWireEquivalenceTest` (5 tests, carvetrace-protocol) —
  wire compat
- `TsaAnchorRangeFieldsTest` (4 tests, carvetrace-protocol) — proto
  legacy-anchor convention
- `SchemaVersionAllowSetTest` + `AnnexIvSchemaVersionAllowSetTest`
  (12 tests, carvetrace-verify) — verifier accepts both v0.3 + v0.4
  schema versions
- `TsaAnchorCoverageTest` (10 tests, carvetrace-verify) — coverage
  fraction semantics (including legacy 1.0 short-circuit)

---

## QTSP failover behaviour

Test coverage in `TsaSchedulerTest` :

- `tick_failure_enqueues_retry_does_not_throw_increments_consecutive_failures`
  — single-QTSP-fails path : log WARN + counter + enqueue retry, NO
  exception propagated, chain writes continue
- `three_consecutive_failures_flips_status_to_degraded` — log
  escalates from WARN to ERROR ; `status()` returns DEGRADED ;
  surfaced for Phase 03 dashboard widget
- `successful_tick_after_failures_resets_consecutive_failures` —
  recovery path : one success zeroes the counter, status returns to
  ACTIVE
- `retry_queue_cap_never_exceeded` — bounded LIFO queue cap enforced
  regardless of tick count
- `cadence_on_report_only_reproduces_v03_behavior_exactly` — pins the
  ANCHOR_SIMPLIFICATION escape hatch

Multi-QTSP failover (primary → fallback) is exercised by the existing
`TsaClient` failover logic and is unchanged by this refactor ; the
scheduler simply calls `tokenSource.requestToken(head)` and either
gets a `TsaResult` or a `TsaException` if every provider fails.

---

## Cost per cadence (Aryamind side, not enforced in code)

At a representative €0.07 per RFC 3161 token from a mid-tier QTSP :

| Cadence | Tokens/year/customer | Cost/year/customer |
|---|---|---|
| `weekly` | 52 | ~€4 |
| `daily` | 365 | ~€26 |
| `hourly` | 8 760 | ~€613 |
| `on_report_only` | variable | depends on report cadence |

QTSP volume contracts will reduce these per-token rates — see
[`docs/qtsp-selection.md`](docs/qtsp-selection.md).

**Important Q3 caveat** : the cadence is freely configurable on the
customer side. Aryamind's deployment templates per tier SHOULD set the
cadence to the tier's recommended value, but the code does NOT enforce
a tier-to-cadence link. A Pilot customer can technically set `hourly`
and burn through the quota Aryamind bought. Enforce quotas at the
QTSP contract level instead.

---

## Bundle size delta

| Jar | v0.3-stable | v0.4 (rebrand + TSA cadence) | Delta | Budget |
|---|---|---|---|---|
| `carvetrace-protocol-*.jar` | 1 124 693 B | 1 240 047 B | **+115 354 B / +10.26 %** | +15 % amended in SHIP_REBRAND_PHASE1 ✅ |
| `carvetrace-verify-*.jar` | 579 863 B | 583 274 B | +3 411 B / +0.59 % | +5 % ✅ |
| `carvetrace-verify-*-cli.jar` | 33 638 459 B | 33 757 688 B | +119 229 B / +0.35 % | +5 % ✅ |
| `carvetrace-sdk-spring-boot-starter-*.jar` | (small change — no historical baseline) | 148 382 B | n/a | n/a |
| `carvetrace-cli-*.jar` | (large uber-jar, not re-measured this phase) | n/a | n/a | n/a |

The protocol jar delta is essentially flat vs Phase 1 rebrand end
(+713 B / +0.06 %) — the `TsaAnchor.covers_chain_seq_{from,to}` add
two int64 fields whose generated bytecode is trivial.

The verifier jar grew +0.59 % from the new `TsaAnchorCoverage`
utility class (~3 kB compiled). Well inside budget.

The starter jar grew due to the new TSA cadence subsystem (5 new
classes : `CarveTimestampingProperties`, `CarveTimestampingPropertiesValidator`,
`CarveTimestampingAutoConfiguration`, `TsaScheduler`, `TsaTokenSource`,
`TsaAnchorStore`, `RocksDbTsaAnchorStore` — but no historical
baseline to compare against. Absolute size 148 KB is small).

---

## Q-precision honoured

| # | Operator precision | Implementation |
|---|---|---|
| Q1 | Default cadence = `daily` | `CarveTimestampingProperties` constructor defaults `cadence == null → DAILY` ; effective interval `Duration.ofDays(1)` |
| Q2 | Fail-silent + observable (Micrometer + WARN + consecutive_failures + ERROR ≥ 3) | `TsaScheduler.attemptAnchor` increments `carvetrace_tsa_anchor_attempts_total{outcome=failed}`, emits structured WARN until `DEGRADED_THRESHOLD = 3`, then ERROR ; `status()` returns DEGRADED |
| Q2 (retry queue) | Bounded 100, LIFO eviction, log warn when evicted | `RETRY_QUEUE_CAPACITY = 100` ; eviction increments `carvetrace_tsa_retry_queue_evictions_total` ; structured WARN `tsa.retry_queue_evicted` |
| Q3 | Pricing tier mapping operator-side, not enforced | Documented caveat in `tsa-cadence-configuration.md` + this ship report ; no code link |
| Q4 | RocksDB CF, not in-memory | `RocksDbTsaAnchorStore` (durable across restart, key pattern `tsa_anchor:<20-digit-padded>` for numeric range scans, 6 tests including durability across close+reopen) |
| Q5 | OTS scheduler populates `covers_chain_seq_from/to` | `OtsUpgradeStore.persistFreshAnchor(..., long from, long to)` new SPI overload ; OTS scheduler injects optional `carveTraceChainSeqSupplier` ; backward-compat convention `from = max(0, previous.to + 1)` documented in proto comment |
| Precision §1 | Clock injectable | `TsaScheduler` ctor takes `Clock` ; tests use `Clock.fixed(...)` ; autoconfig provides `Clock.systemUTC()` default |
| Precision §2 | ConfigValidator early-fail | `CarveTimestampingPropertiesValidator implements InitializingBean` ; throws `IllegalStateException` from `afterPropertiesSet()` listing every violated rule |
| Precision §3 | Test name `cadence_on_report_only_reproduces_v03_behavior_exactly` | Verbatim in `TsaSchedulerTest` |

---

## Files changed

### `carvetrace-protocol` (on `v0.4-competitive-closure`)

| File | Change | Lines |
|---|---|---|
| `src/main/proto/carve_report.proto` | TsaAnchor +2 fields (10, 11) + 25-line backward-compat comment | +25 |
| `src/test/java/com/carvetrace/protocol/tsa/TsaAnchorRangeFieldsTest.java` | NEW | +155 |

### `carvetrace-verify` (on `v0.4-competitive-closure`)

| File | Change | Lines |
|---|---|---|
| `src/main/java/com/carvetrace/verify/tsa/TsaAnchorCoverage.java` | NEW — `coverage_fraction` + `hasGap` utility | +96 |
| `src/test/java/com/carvetrace/verify/tsa/TsaAnchorCoverageTest.java` | NEW | +109 |

### `carvetrace-sdk-spring-boot-starter` (on `v0.4-competitive-closure`)

| File | Change | Lines |
|---|---|---|
| `pom.xml` | Added optional `rocksdbjni:9.0.0` dep | +12 |
| `src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` | Registered `CarveTimestampingAutoConfiguration` | +1 |
| `src/main/java/.../tsa/CarveTimestampingProperties.java` | NEW — cadence enum + provider list + sub-hourly-override + anchors-dir | +112 |
| `src/main/java/.../tsa/CarveTimestampingPropertiesValidator.java` | NEW — startup-time early-fail | +118 |
| `src/main/java/.../tsa/CarveTimestampingAutoConfiguration.java` | NEW — wires properties + validator + Clock + TsaClient + TsaTokenSource + TsaAnchorStore + scheduler | +127 |
| `src/main/java/.../tsa/TsaScheduler.java` | NEW — Clock-driven scheduler, bounded retry queue, Micrometer counters, structured logs, ON_REPORT_ONLY mode | +330 |
| `src/main/java/.../tsa/TsaTokenSource.java` | NEW — DI seam between scheduler and TsaClient (TsaClient is final, can't subclass for tests) | +35 |
| `src/main/java/.../tsa/TsaAnchorStore.java` | NEW — persistence SPI | +93 |
| `src/main/java/.../tsa/RocksDbTsaAnchorStore.java` | NEW — RocksDB-backed default impl | +196 |
| `src/main/java/.../tsa/ots/OtsUpgradeStore.java` | New 5-arg `persistFreshAnchor` overload (Q5) ; 3-arg version `@Deprecated` delegating to new | +27 |
| `src/main/java/.../tsa/ots/CarveOtsUpgradeAutoConfiguration.java` | Scheduler now injects `chainSeqSupplier` + tracks `lastAnchoredSeq` + passes range fields to `persistFreshAnchor` | +40 |
| `src/test/java/.../tsa/CarveTimestampingPropertiesTest.java` | NEW — 11 tests | +250 |
| `src/test/java/.../tsa/TsaSchedulerTest.java` | NEW — 11 tests (Clock, retry queue, DEGRADED, ON_REPORT_ONLY, ensureFreshAnchorForReport) | +340 |
| `src/test/java/.../tsa/RocksDbTsaAnchorStoreTest.java` | NEW — 6 tests incl. durability-across-restart | +130 |
| `src/test/java/.../tsa/ots/OtsUpgradeSchedulerTest.java` | +2 tests for Q5 range-population | +60 |

### `carvetrace-cli` (on `v0.4-competitive-closure`)

| File | Change | Lines |
|---|---|---|
| `src/main/java/.../report/ReportCommand.java` | New `--tsa-anchor-store-dir` flag ; chain_seq tracking ; `anchorsForRange` aggregation ; fresh-anchor populates range fields | +50 |
| `src/main/java/.../report/TsaAnchorStoreReader.java` | NEW — CLI-side read-only RocksDB anchor reader (key format coupled to starter's `RocksDbTsaAnchorStore`) | +120 |
| `src/test/java/.../report/ReportCommandV012ExtensionTest.java` | NEW test `tsa_anchor_store_dir_aggregates_scheduled_anchors_plus_report_time` + helper `populateAnchorStore` | +110 |

### `carvetrace` (docs)

| File | Change |
|---|---|
| `docs/tsa-cadence-configuration.md` | NEW — operator config guide |
| `docs/qtsp-selection.md` | NEW — vendor comparison stub |
| `docs/timestamping-model.md` | v0.4 update note pointing at new docs |
| `SHIP_TSA_CADENCE.md` | This file |

---

## Known limitations

1. **Retry queue is in-memory** ; restart loses queued anchors.
   Acceptable per Q2 because the chain still has OpenTimestamps
   Bitcoin coverage as long-horizon fallback. v0.4.1 candidate :
   persistent retry queue in the same RocksDB CF.
2. **`coverage_fraction` is informational only** ; not enforced as a
   hard verification gate. Coverage gaps log WARN but don't fail
   verification. Per Q6 design intent — gaps are operational signals,
   not cryptographic-integrity failures.
3. **Pricing-tier mapping NOT enforced in code** (Q3 caveat). Operator
   must enforce at deployment-template + QTSP-contract level.
4. **Legacy OTS anchors lack `covers_chain_seq_from/to`** ; the
   documented convention `from = max(0, previous.to + 1)` is derived
   at read time by `TsaAnchorCoverage` ; new OTS anchors populate
   explicitly. Mixed-version anchor lists in a single report verify
   correctly (test : `mixed_v03_and_v04_anchors_in_the_same_serialized_blob_both_parse`).
5. **CLI-side `TsaAnchorStoreReader` duplicates the RocksDB key
   format constants** with the starter's `RocksDbTsaAnchorStore` (no
   cross-module SPI sharing because the CLI can't depend on the
   Spring starter without bloating the uber-jar). Both files contain
   matching `KEY_PREFIX = "tsa_anchor:"` and `SEQ_KEY_WIDTH = 20`
   comments cross-referencing each other. Any future key-format
   change MUST touch both in one commit.

---

## Operator actions deferred

1. **Negotiate volume contracts with 2 QTSPs** (Universign + GlobalSign
   recommended per QTSP comparison stub) — commercial action, not
   technical.
2. **Set pricing-tier defaults in deployment templates** —
   `cadence: weekly` for Pilot, `daily` for Standard, `hourly` for
   Enterprise. See `tsa-cadence-configuration.md` for the rationale.
3. **Wire `carveTraceChainSeqSupplier` bean** in the customer's
   Spring Boot app for OTS scheduler to populate range fields. The
   `CarveTimestampingAutoConfiguration` provides a default `Supplier<Long>`
   that returns `-1L` (legacy convention) ; producers wanting correct
   continuity must override.
4. **Provision the RocksDB anchor store path** ; recommended layout :
   `{carvetrace.data-path}/tsa-anchors/` on the same persistent
   storage as the chain RocksDB. Backup with standard filesystem
   tools.

---

## Release mechanics — operator approval gate

This work order **does NOT** push, tag, or deploy. To ship :

```bash
( cd /home/othman/projects/carvetrace-protocol            && git add -A && git commit -m "..." && git push )
( cd /home/othman/projects/carvetrace-verify              && git add -A && git commit -m "..." && git push )
( cd /home/othman/projects/carvetrace-sdk-spring-boot-starter && git add -A && git commit -m "..." && git push )
( cd /home/othman/projects/carvetrace-cli                 && git add -A && git commit -m "..." && git push )
( cd /home/othman/projects/carvetrace                     && git add SHIP_TSA_CADENCE.md docs/tsa-cadence-configuration.md docs/qtsp-selection.md docs/timestamping-model.md && git commit -m "..." && git push )
```

All work sits on the `v0.4-competitive-closure` branch ; nothing
lands on `master` / `main` until the full v0.4 bundle ships
(per EXECUTION_PLAN.md Phase 7 final integration).

---

**VERDICT : TSA_CADENCE_FUNCTIONAL — v0.4 prerequisite ready. Phase 02
(Rich Reports) of the v0.4 bundle is now unblocked.**
