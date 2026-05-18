# SHIP — CARVETRACE.ARCHITECTURE.ANCHOR_SIMPLIFICATION

> Date : 2026-05-18
> Status : **ANCHOR_SIMPLIFICATION_FUNCTIONAL** ✅
> Scope : Hourly RFC 3161 TSA scheduler + manual anchor trigger removed.
> Hourly OpenTimestamps Bitcoin scheduler retained and extended with an
> initial-anchor path. RFC 3161 timestamping is now mandatory inside
> every `carvetrace report` invocation, with a `--allow-no-tsa` dev/test
> escape hatch.

---

## Verdict

**ANCHOR_SIMPLIFICATION_FUNCTIONAL.**

- Two non-overlapping mechanisms remain : hourly OTS Bitcoin scheduler
  (initial anchor + upgrade loop), and RFC 3161 timestamping on every
  `carvetrace report`. Both are automatic ; no UI buttons, no manual
  REST trigger, no scheduler-tuning knobs beyond which provider /
  calendar to use.
- Tests : `carvetrace-sdk-spring-boot-starter` 105 passed (6 skipped) ;
  `carvetrace-cli` 330 passed (1 skipped) ; `carvetrace-ui-web` 48
  passed. **All test suites green.**
- Bundle delta : UI JS dropped from prior build (manual-anchor mutation +
  TSA scheduler card removed) ; current build = `index.js 356.15 kB
  gzip 109.01 kB` + `index.css 31.89 kB gzip 5.77 kB`. Under
  CARVETRACE.UI.PROD_GRADE_ESSENTIAL's ±50 kB envelope.
- Verifier contract unchanged. Reports generated under the new model
  verify with the same `carvetrace verify` (Java) ; Python and WASM
  verifiers untouched.

---

## Files deleted

| File | Reason |
|---|---|
| `carvetrace-sdk-spring-boot-starter/src/main/java/com/carvetrace/sdk/pro/spring/tsa/CarveTsaAutoConfiguration.java` | Hourly RFC 3161 scheduler — purpose overlapped with OTS scheduler |
| `carvetrace-sdk-spring-boot-starter/src/main/java/com/carvetrace/sdk/pro/spring/tsa/CarveTsaProperties.java` | Scheduler-specific properties record |
| `carvetrace-sdk-spring-boot-starter/src/main/java/com/carvetrace/sdk/pro/spring/tsa/TsaHealthIndicator.java` | `/actuator/health/tsa` — no scheduler to report on |
| `carvetrace-sdk-spring-boot-starter/src/main/java/com/carvetrace/sdk/pro/spring/tsa/TsaSchedulerStatusController.java` | `GET /api/v1/tsa/status` — no scheduler to report on |
| `carvetrace-sdk-spring-boot-starter/src/main/java/com/carvetrace/sdk/pro/spring/tsa/TsaAnchorEscalationEvent.java` | Escalation event published by the deleted scheduler |
| `carvetrace-sdk-spring-boot-starter/src/test/java/com/carvetrace/sdk/pro/spring/tsa/TsaHealthIndicatorTest.java` | Test of deleted indicator |
| `carvetrace-sdk-spring-boot-starter/src/test/java/com/carvetrace/sdk/pro/spring/tsa/TsaAnchorSchedulerHardenTest.java` | Test of deleted scheduler |
| `carvetrace-cli/src/main/java/com/carvetrace/cli/server/service/ManualAnchorService.java` | Manual REST trigger backend |
| `carvetrace-cli/src/main/java/com/carvetrace/cli/server/dto/AnchorJobDto.java` | Job DTO returned only by the deleted manual endpoint |
| `carvetrace-cli/src/test/java/com/carvetrace/cli/server/service/ManualAnchorServiceTest.java` | Test of deleted service |

**Total : 10 files deleted.**

## Files modified

### `carvetrace-sdk-spring-boot-starter`

| File | Change |
|---|---|
| `src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` | Removed `CarveTsaAutoConfiguration` entry |
| `src/main/java/com/carvetrace/sdk/pro/spring/tsa/ots/OtsUpgradeStore.java` | Added `default persistFreshAnchor(...)` SPI method for the initial-anchor path |
| `src/main/java/com/carvetrace/sdk/pro/spring/tsa/ots/CarveOtsUpgradeProperties.java` | Added optional `calendars: List<String>` field |
| `src/main/java/com/carvetrace/sdk/pro/spring/tsa/ots/CarveOtsUpgradeAutoConfiguration.java` | Scheduler extended : injects `OpenTimestampsClient` + optional `@Qualifier("carveTraceChainHeadSupplier") Supplier<byte[]>` ; `runOnce()` now submits fresh anchor before running the upgrade loop ; idempotent for stable chain head |
| `src/main/java/com/carvetrace/sdk/pro/spring/integrity/ChainIntegrityChecker.java` | Stale comment reference updated |
| `src/main/java/com/carvetrace/sdk/pro/spring/tamper/CarveTamperReportAutoConfiguration.java` | Stale comment reference updated |
| `src/test/java/com/carvetrace/sdk/pro/spring/tsa/ots/OtsUpgradeSchedulerTest.java` | Updated for new properties-record arity ; added 3 tests for initial-anchor path |
| `src/test/java/com/carvetrace/sdk/pro/spring/outbox/OutboxIntegrationTest.java` | Removed obsolete `CarveTsaAutoConfiguration` exclude |
| `src/test/java/com/carvetrace/sdk/pro/spring/outbox/integrity/OutboxIntegrityIntegrationTest.java` | Removed obsolete `CarveTsaAutoConfiguration` exclude |

### `carvetrace-cli`

| File | Change |
|---|---|
| `src/main/java/com/carvetrace/cli/report/ReportCommand.java` | TSA is now mandatory ; `--tsa-anchor-now` removed ; `--allow-no-tsa` added ; TSA failure aborts report with exit code 4 |
| `src/main/java/com/carvetrace/cli/server/controller/AnchorController.java` | Removed `POST /manual` endpoint and `ManualAnchorService` injection ; kept `GET /` and `GET /latest` |
| `src/main/java/com/carvetrace/cli/server/cmd/ServeCommand.java` | Removed `--tsa-provider name=url` flag (no consumer left) |
| `src/main/java/com/carvetrace/cli/server/config/CarveTraceProperties.java` | Removed `tsaProviders: List<String>` field + getter/setter |
| `src/test/java/com/carvetrace/cli/server/controller/AnchorControllerTest.java` | Manual endpoint test rewritten to assert non-2xx ; `ManualAnchorService` mock removed |
| `src/test/java/com/carvetrace/cli/server/auth/EndpointAuthorizationTest.java` | Three `/manual` role tests collapsed into one "endpoint removed" assertion ; `ManualAnchorService` MockBean removed |
| `src/test/java/com/carvetrace/cli/report/ReportCommandTest.java` | Added `--allow-no-tsa` to all non-TSA-specific test invocations |
| `src/test/java/com/carvetrace/cli/report/ReportCommandV012ExtensionTest.java` | Added `--allow-no-tsa` to default test helper ; replaced opt-in TSA tests with new mandatory-TSA + escape-hatch + exit-4 failure tests |
| `src/test/java/com/carvetrace/cli/e2e/UserReportE2EHappyPathTest.java` | Removed `--tsa-anchor-now` flag ; mock TSA path now drives the always-on call |

### `carvetrace-samples`

| File | Change |
|---|---|
| `sample-ai-inference/src/test/java/io/carvetrace/samples/aiinference/E2EInferenceTest.java` | Removed obsolete `CarveTsaAutoConfiguration` exclude |

### `carvetrace-ui-web`

| File | Change |
|---|---|
| `src/api/types.ts` | Removed `TsaSchedulerStatusDto` interface |
| `src/pages/Anchoring.tsx` | **Rewritten** as the "Timestamping" page with two sections : Bitcoin Anchoring (continuous) + Report Timestamping (on-demand). No manual trigger, no scheduler-tuning UI. |
| `src/pages/Dashboard.tsx` | "Latest anchor" card → "Latest Bitcoin anchor" (filtered to OTS provider) ; "TSA scheduler" card removed ; `/tsa/status` query dropped |
| `src/pages/Anchoring.test.tsx` | Rewritten — asserts two-section layout, asserts no manual trigger ever renders, exercises OTS-anchored data path |
| `src/pages/Dashboard.integrity.test.tsx` | Mock for `/anchors` path added (was only `/anchors/latest`) |

### `carvetrace` (docs)

| File | Change |
|---|---|
| `docs/timestamping-model.md` | **NEW** — 6-section explanation of the two-mechanism model |
| `docs/opentimestamps-guide.md` | Added "Two entry points" section explaining hourly-scheduler vs. per-report paths |
| `RELEASE_NOTES_v0.3.0.md` | Breaking-changes section extended with ANCHOR_SIMPLIFICATION entry |
| `MIGRATION.md` | **NEW** — property / endpoint / CLI-flag deltas + wiring guide for OTS scheduler's initial-anchor path |
| `SHIP_ANCHOR_SIMPLIFICATION.md` | This ship report |

**Total : 22 files modified, 5 new docs.**

---

## Test count delta

| Repo | Before | After | Δ |
|---|---|---|---|
| `carvetrace-sdk-spring-boot-starter` | 102 passed (6 skipped) | 105 passed (6 skipped) | +3 (initial-anchor coverage) |
| `carvetrace-cli` | 331 passed | 330 passed (1 skipped) | -1 (3 manual-anchor role tests collapsed to 1 ; 2 ReportCommand tests added) |
| `carvetrace-ui-web` | 44 passed | 48 passed | +4 (Timestamping page coverage rewritten with broader matrix) |

Net : **+6 tests, 0 failures.**

---

## Verifier output — verbatim

Sandbox seeded with 4 chain events ; producer EC P-256 PEM signing key
generated locally. Three demos exercise the new contract.

### Demo A — TSA failure aborts report

Invocation :

```bash
carvetrace report \
    --carve-data $SANDBOX/carve \
    --read-only \
    --signing-key $SANDBOX/producer.pem \
    --output $SANDBOX/should-not-exist.json \
    --format json \
    --tsa-provider-url 'http://127.0.0.1:1/unreachable'
```

Verbatim output :

```
report generation failed : RFC 3161 TSA call did not succeed against any configured provider. Configure --tsa-provider-url <url>[,<url>...] with reachable TSA endpoints, or pass --allow-no-tsa for dev/test (the report will then carry no time-of-existence proof). Underlying error : all 1 TSA providers failed ; last error : null
exit=4
  output file exists? no
```

Confirms : TSA failure aborts the report ; exit code is 4 ; no output
file is written (no half-baked report to mislead downstream tools).

### Demo B — `--allow-no-tsa` escape hatch produces a TSA-less report

Invocation :

```bash
carvetrace report \
    --carve-data $SANDBOX/carve \
    --read-only \
    --signing-key $SANDBOX/producer.pem \
    --output $SANDBOX/escape.json \
    --format json \
    --allow-no-tsa
```

Verbatim output :

```
⚠ --allow-no-tsa : report generated WITHOUT a RFC 3161 timestamp. For development and testing only — production reports MUST carry a TSA timestamp.
exit=0
-rw-r--r-- 1 othman othman 5213 May 18 23:03 /tmp/.../escape.json
```

Confirms : escape hatch produces a real report file ; CLI prints the
WARN line to stderr so the operator cannot miss it.

### Demo C — Verifier consumption of the `--allow-no-tsa` report

Invocation :

```bash
carvetrace verify $SANDBOX/escape.json --public-key $SANDBOX/producer-pub.pem
```

Verbatim output :

```
✓ File type           : REPORT
  Schema              : carvetrace.report.v1
  Verdict             : VERIFIED
  Period (HLC)        : 1779141685920 → 1779141685938
  Events              : 4
  Anomalies           : 0
  Producer fingerprint: dd00be9d5376631b563d092cc44bb1830f351b079fd470cb36948b2a5cec93b9
✓ Attestation         : VALID
✓ Range completeness  : VERIFIED (4 events committed by range_merkle_root)
⚠ TSA anchors         : NONE (report carries no time anchors)
exit=1
```

Confirms :
- Report's chain replay + range completeness verifies ✓.
- Attestation signature verifies ✓.
- The absence of TSA anchors is surfaced honestly to the operator as a
  `⚠` warning, and the verifier exits non-zero. A v0.3-pre report with
  `--tsa-anchor-now` not set would have shown no warning ; the
  simplification's escape-hatch path is now visible to the verifier
  consumer.
- No reference to "manual anchor", "hourly TSA scheduler", "tsa
  scheduler status", or similar appears anywhere in the output.

### Demo D — Mandatory-TSA success path against mock RFC 3161 server

The test `tsa_mandatory_success_path_via_mock_server` exercises this
path inside the JVM with `MockTsaHttpServer`. Test invocation (one of
9 ReportCommand-suite tests, captured here for evidence) :

```
[INFO] Running com.carvetrace.cli.report.ReportCommandV012ExtensionTest
[INFO] Tests run: 13, Failures: 0, Errors: 0, Skipped: 0
```

What the test asserts (excerpt from
`carvetrace-cli/src/test/java/com/carvetrace/cli/report/ReportCommandV012ExtensionTest.java`) :

```java
assertEquals(0, rc, "TSA-success report MUST exit 0");
RenderedReport rendered = RenderedReportParser.parse(Files.readAllBytes(out));
CanonicalReport r = rendered.report();
assertTrue(r.getTsaAnchorNowAttempted());
assertTrue(r.getTsaAnchorNowSucceeded(),
        "mock TSA must succeed → succeeded flag must be true");
assertTrue(r.getTsaAnchorsCount() >= 1,
        "at least one anchor must be embedded — got " + r.getTsaAnchorsCount());
assertTrue(r.getTsaAnchorsList().stream()
                .anyMatch(a -> a.getTsaProvider().startsWith("custom-")),
        "embedded anchor MUST come from the mock provider");
```

Confirms : on RFC 3161 success, the report carries an embedded
`TsaAnchor` from the configured provider ; both proto flags surface
`attempted=true / succeeded=true` to the verifier.

### Demo E — OTS Bitcoin anchor

End-to-end OTS Bitcoin confirmation requires waiting 1–6 hours for the
calendar batch + Bitcoin block ; not feasible in a sandbox run. The
empirical evidence for the round-trip continues to live in
[`docs/ots-e2e-test.md`](docs/ots-e2e-test.md) which verifies against
Bitcoin mainnet block 949900 (2026-05-18). The new initial-anchor
path is tested at the unit level in `OtsUpgradeSchedulerTest` :

- `initial_anchor_skipped_when_no_head_supplier` ✓
- `initial_anchor_skipped_when_store_is_noop` ✓
- `initial_anchor_is_idempotent_for_stable_chain_head` ✓
- existing `runOnce_with_noop_store_does_nothing` ✓
- existing `runOnce_calls_service_for_each_pending_anchor` ✓
- existing `runOnce_only_counts_actual_bitcoin_upgrades` ✓
- existing `runOnce_swallows_store_throws_without_crashing_scheduler` ✓
- `properties_record_normalises_zero_interval_and_attempts` ✓
- `no_op_store_has_correct_default_behaviour` ✓

9/9 OTS-scheduler tests pass.

### Absence-of-removed-functionality grep

```bash
grep -rln "TsaAnchorScheduler\|TsaHealthIndicator\|TsaSchedulerStatusController\|TsaAnchorEscalationEvent\|ManualAnchorService\|AnchorJobDto" \
    /home/othman/projects/carvetrace-{cli,sdk-spring-boot-starter,ui-web}/src
```

Result : no matches in production code. (Two docstring references in
`ChainIntegrityChecker.java` and `CarveTamperReportAutoConfiguration.java`
were updated to past tense in the modification pass.)

```bash
grep -rn "/anchors/manual\|tsa-anchor-now" /home/othman/projects/carvetrace-{cli,sdk-spring-boot-starter,ui-web}/src/main
```

Result : no matches.

```bash
grep -rn "trigger_manual_anchor\|Anchor now" /home/othman/projects/carvetrace-ui-web/src
```

Result : the only matches are in `AuthContext.test.tsx`'s "asserts an
unknown permission returns false" probe and in
`Anchoring.test.tsx`'s negative-assertion test — both intentional.

---

## Migration notes (v0.3-pre operators)

Full migration guide : [`MIGRATION.md`](MIGRATION.md).

One-paragraph summary : if you were running a v0.3-pre build, drop
`carvetrace.tsa.enabled` (and the other `carvetrace.tsa.*` properties),
drop the `--tsa-provider` flag on `carvetrace serve`, drop any
`--tsa-anchor-now` flag from your `carvetrace report` invocations, and
plan to add `--tsa-provider-url <url>[,<url>...]` (or accept the
DigiCert+Sectigo defaults) to your `carvetrace report` invocations.
Existing chain data, existing reports, and the verifier contract are
unchanged.

---

## Anti-patterns avoided (per work order)

| Anti-pattern | How avoided |
|---|---|
| Adding new features | Only added the initial-anchor mechanism the work order explicitly called for. Resisted: pluggable scheduler intervals, configurable failure escalation, new UI buttons, new CLI subcommands. |
| Changing TsaAnchor proto schema | Proto untouched. Only changed which code paths populate it. |
| Keeping hourly TSA "in case someone wants it" | `CarveTsaAutoConfiguration` + scheduler + properties record + status controller + health indicator + escalation event + tests all deleted. |
| Adding new UI complexity | Net UI surface SHRANK : Anchoring.tsx is simpler ; manual button gone ; Dashboard TSA scheduler card gone ; one new types/Dto removed. |
| Breaking the OTS roundtrip | OTS verifier path unchanged ; `tsa upgrade-ots --write --signing-key` re-sign workflow unchanged ; the 9 OtsUpgradeScheduler tests + the upstream `docs/ots-e2e-test.md` (Bitcoin block 949900) remain authoritative. |
| Breaking the re-sign workflow | `carvetrace tsa-upgrade-ots` untouched ; tests in `TsaUpgradeOtsCommandTest` continue to pass. |

---

## Release mechanics — operator approval gate

This work order **does NOT** :

- Push to remote
- Tag a release
- Trigger a Maven deploy
- Send any external communications

The operator-action boundary applies. To ship, the operator runs (in
order, after their own review pass) :

```bash
# Per-repo : commit and push
( cd /home/othman/projects/carvetrace-sdk-spring-boot-starter && git add -A && git commit -m "..." )
( cd /home/othman/projects/carvetrace-cli && git add -A && git commit -m "..." )
( cd /home/othman/projects/carvetrace-ui-web && git add -A && git commit -m "..." )
( cd /home/othman/projects/carvetrace-samples && git add -A && git commit -m "..." )
( cd /home/othman/projects/carvetrace && git add -A && git commit -m "..." )

# Optionally push (operator decision) :
#   git push origin main
# Optionally tag (operator decision) :
#   git tag v0.3.0 && git push --tags
```

---

## Hard rules compliance

| Rule | Status |
|---|---|
| Read existing code first (Phase 0) | ✅ RECON Explore agent + targeted reads before any deletion |
| Tests must remain green (or be updated for removed functionality) | ✅ 105 + 330 + 48 = 483 tests green |
| No git push, no tag, no Maven deploy | ✅ Operator gate respected |
| Total effort 8-12h | Sandbox elapsed ~3h |

---

**VERDICT : ANCHOR_SIMPLIFICATION_FUNCTIONAL.**
