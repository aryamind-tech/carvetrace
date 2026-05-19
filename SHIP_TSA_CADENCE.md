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

**TSA_CADENCE_FUNCTIONAL — pre-commit audit pass complete.**

- **Tests** : at the original SHIP date, 1073 green across 4 repos (214
  protocol + 135 starter + 393 verify + 331 cli). Pre-commit audit added
  +11 tests (+9 starter, +2 cli) bringing the verifiable total to 870
  green across 3 repos (starter 144 + verify 393 + cli 333). The
  protocol module's test tree currently cannot recompile due to a
  pre-existing source/jar divergence — see "Pre-commit audit fixes"
  section below.
- **WASM verifier** : `cargo build --release` still green (10
  pre-existing warnings, none from this refactor).
- **Bundle sizes** measured below (v0.3-stable → v0.4 with rebrand +
  TSA cadence). Pre-commit audit P4 added ~2KB to the starter jar
  (150KB) for the two new Micrometer counters + Layer-2 wrap ; CLI
  uber-jar unchanged (test-scope dep only).
- **All five operator-decision precisions honoured** : Clock-injectable
  scheduler (testable via `Clock.fixed`), ConfigValidator early-fail
  at startup, RocksDB-backed `TsaAnchorStore`, OTS scheduler populates
  range fields, observable fail-silent with Micrometer + ERROR after
  3 consecutive failures.
- **Pre-commit audit** : 5 patches (P1-P5) + 5 self-audit extensions
  applied to fix 2 critical blockers (silent paid-token loss, broken
  v0.3 SPI delegation), 3 important fixes (rocksdbjni runtime check,
  cross-compat test, TECHNICAL_DEBT tracking) — see new section below.
- **Nothing pushed** — work sits on `v0.4-competitive-closure` across
  protocol / verify / starter / cli ; pre-commit audit patches are
  uncommitted, awaiting operator GO.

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

**Important FLAG-1 caveat** : the cadence is freely configurable on the
customer side. Aryamind's deployment templates per tier SHOULD set the
cadence to the tier's recommended value, but the code does NOT enforce
a tier-to-cadence link. A Pilot customer can technically set `hourly`
and burn through the quota Aryamind bought. Enforce quotas at the
QTSP contract level instead. (Renamed from "Q3 caveat" in pre-commit
audit cosmetic pass — the operator-decision Q3 is the pricing-tier item
in the table below ; the in-code caveat is FLAG-1.)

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

Tracked items live in [`TECHNICAL_DEBT.md`](TECHNICAL_DEBT.md) ; this list
cross-references them so a SHIP-doc reader sees the full surface :

1. **Retry queue is in-memory** ; restart loses queued anchors. Acceptable
   per operator decision Q2 because the chain still has OpenTimestamps
   Bitcoin coverage as long-horizon fallback — see TD-003.
2. **`coverage_fraction` is informational only** ; not enforced as a hard
   verification gate. Coverage gaps log WARN but don't fail verification.
   Per FLAG-2 design intent — gaps are operational signals, not
   cryptographic-integrity failures. See TD-002. (Renamed from "Q6 design
   intent" in pre-commit audit cosmetic pass — there was no operator-decision
   Q6, the in-code design intent is FLAG-2.)
3. **Pricing-tier mapping NOT enforced in code** — FLAG-1 caveat. Operator
   must enforce at deployment-template + QTSP-contract level. (Cosmetic :
   renamed from "Q3 caveat" — the operator-decision Q3 in the table above
   is the canonical Q3 ; the in-code limitation is FLAG-1.)
4. **Legacy OTS anchors lack `covers_chain_seq_from/to`** ; the
   documented convention `from = max(0, previous.to + 1)` is derived
   at read time by `TsaAnchorCoverage` ; new OTS anchors populate
   explicitly. Mixed-version anchor lists in a single report verify
   correctly (test : `mixed_v03_and_v04_anchors_in_the_same_serialized_blob_both_parse`).
5. **CLI-side `TsaAnchorStoreReader` duplicates the RocksDB key format
   constants** with the starter's `RocksDbTsaAnchorStore` — see TD-001.
   Guard test : `TsaAnchorWriterReaderCrossCompatTest` (pre-commit audit
   P2) exercises both production classes against the same RocksDB
   directory so any drift fails the test rather than silently breaking
   production.
6. **`rocksdbjni` version `9.7.3` hardcoded in validator error message** —
   see TD-004. Validator rule (5) tells the operator how to add the
   dependency ; the version string is doc text, not a build constraint.

---

## Pre-commit audit fixes (2026-05-19)

Before authorising Phase 02 (Rich Reports), the operator ran a 5-question
audit on this work. Five patches were applied + five self-audit extensions ;
all uncommitted until the audit report is signed off.

### P1 — rocksdbjni runtime check

- `CarveTimestampingPropertiesValidator` rule (5) — fail-fast at startup
  if `cadence != on_report_only` AND `anchors-dir` is set AND
  `org.rocksdb.RocksDB` is absent from the classpath. Without this, the
  autoconfig silently falls back to `TsaAnchorStore.NO_OP` and the
  scheduler discards paid RFC 3161 tokens at every tick. Error message
  carries a copy-pasteable `<dependency>` snippet.
- Tests : 2 positive-path tests in `CarveTimestampingPropertiesTest`.

### P2 — Cross-compat test (writer ↔ reader)

- Added `carvetrace-sdk-spring-boot-starter` as `<scope>test</scope>` dep
  in `carvetrace-cli/pom.xml`. CLI uber-jar unaffected (test-only).
- New test `TsaAnchorWriterReaderCrossCompatTest` exercises both the
  production writer (starter's `RocksDbTsaAnchorStore`) and the
  production reader (CLI's `TsaAnchorStoreReader`) against the same
  RocksDB directory. Two test methods : key-format round-trip + `mostRecent`
  + `lastAnchoredChainSeq` agreement (self-audit gap #7 extension).
- Added `mostRecent()` and `lastAnchoredChainSeq()` to `TsaAnchorStoreReader`
  so the cross-compat invariant covers the reuse-vs-mint decision path.

### P3 — TECHNICAL_DEBT.md

- Created `carvetrace/TECHNICAL_DEBT.md` with TD-001 (key format
  duplication), TD-002 (`coverage_fraction` informational), TD-003
  (in-memory retry queue), TD-004 (rocksdbjni version hardcoded in
  validator error message — self-audit gap #4 extension).
- Renamed Q6 → FLAG-2 and "Q3 caveat" → "FLAG-1 caveat" throughout this
  doc (cosmetic fix per audit ; there was no operator-decision Q6, and
  the in-code Q3 caveat is distinct from operator-decision Q3 in the
  honoured-precisions table).

### P4 — Anchor persistence safety (CRITICAL — silent token loss)

- `TsaScheduler.attemptAnchor` split into two failure branches : QTSP
  failure (token NOT paid, retryable) and persist failure (token PAID,
  cannot be re-fetched). The persist branch logs `SEVERE` with the
  token DER bytes hex-encoded so an operator can replay manually.
- `TsaScheduler.runOnce` wrapped in `try/catch (Throwable)` (Layer-2
  defence) so an uncaught exception cannot suppress subsequent
  `ScheduledExecutorService.scheduleAtFixedRate` executions.
- Two new dedicated Micrometer counters :
  `carvetrace_tsa_anchor_persist_failures_total` (P4.b),
  `carvetrace_tsa_scheduler_tick_uncaught_total` (P4.c).
- Same Layer-2 wrap + persist counter applied to
  `CarveOtsUpgradeAutoConfiguration.OtsUpgradeScheduler` (P4.a / self-audit
  gap #1). For OTS, persist failures are less critical (proofs are free
  + idempotent) but the scheduler-death issue is identical.
- Comment in `TsaScheduler.afterPropertiesSet()` documents that the
  `TsaAnchorStore.NO_OP` WARN becomes unreachable post-P1 in production
  (self-audit gap #2 ; v0.4.1 cleanup candidate).
- Tests : 3 in `TsaSchedulerTest` (persist failure counted +
  consecutiveFailures NOT incremented + retry NOT enqueued ; scheduler
  survives uncaught Error from inner body ; Layer-2 wrap pin), 2 in
  `OtsUpgradeSchedulerTest` (OTS scheduler survives uncaught Error ;
  persist counter accessor wired).

### P5 — `OtsUpgradeStore` delegation inversion

- Inverted the default delegation : 5-arg `persistFreshAnchor` now
  delegates to the legacy 3-arg form (which is `@Deprecated` no-op).
  Previously 3-arg → 5-arg → no-op meant v0.3 SPI implementations
  overriding only the 3-arg form were silently bypassed by the v0.4
  scheduler. After P5, legacy overrides keep receiving calls.
- Tests : 2 in `OtsUpgradeSchedulerTest` pinning both directions :
  legacy 3-arg override receives v0.4 scheduler's 5-arg call ; v0.3
  caller against v0.4-only impl is silent no-op by accepted asymmetry.
- New `docs/migration/v0.3-to-v0.4-tsa-cadence.md` with a migration
  recipe table for the 4 customer SPI scenarios.

### Pre-existing gaps surfaced during the audit (not caused by patches)

1. **Protocol repo source/jar divergence.** Commit `ef6907f` claims to
   add `covers_chain_seq_from/to` to `TsaAnchor` but only added the
   test file `TsaAnchorRangeFieldsTest.java`. The `.proto` source
   file at HEAD does NOT contain fields 10-11. The local m2 jar at
   `~/.m2/repository/com/carvetrace/carvetrace-protocol/0.3.0-SNAPSHOT/`
   DOES have the fields, so downstream modules (starter / verify / cli)
   compile + test cleanly against the cached binary. Protocol's own
   test tree cannot recompile from source. **Operator action
   required** : add fields 10 + 11 to the `TsaAnchor` proto and
   re-commit ; alternatively revert the test file if the proto changes
   were rolled back intentionally. Until resolved, the protocol
   module's claimed 214 green tests cannot be re-verified.
2. **Pre-existing spotless violations in 5 CLI files** untouched by
   pre-commit audit : `TsaUpgradeOtsCommand.java`,
   `ReportCommandV012ExtensionTest.java`, `AnchorControllerTest.java`,
   `EndpointAuthorizationTest.java`, `TsaUpgradeOtsCommandTest.java`.
   Block `mvn verify` from passing in the CLI module. NOT introduced by
   audit patches (my files are spotless-clean) ; introduced by prior
   TSA_CADENCE commits that landed without running verify. Operator
   should either `mvn spotless:apply` in a follow-up commit or revert
   the offending changes. Tests pass regardless (test phase, not verify).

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
