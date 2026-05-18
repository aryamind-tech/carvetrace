# Migration notes

Cross-release migration deltas for CarveTrace operators. Linked from
`RELEASE_NOTES_v0.3.0.md` "Breaking changes". Per-feature migration
guides live in `docs/migration/`.

---

## ANCHOR_SIMPLIFICATION (v0.3 follow-up)

> Status : ships within v0.3.0. v0.3-pre operators must apply this
> migration before deploying the final v0.3 binaries.

**Conceptual change.** Anchoring is now two automatic mechanisms with
non-overlapping responsibilities, no configurability beyond which
provider / calendar to use, and no manual triggers :

1. OpenTimestamps Bitcoin scheduler — hourly automatic anchor of the
   chain head, persisted via the operator-wired `OtsUpgradeStore` SPI.
2. RFC 3161 TSA call inside `carvetrace report` — mandatory on every
   report unless `--allow-no-tsa` is passed (dev/test only).

See [`docs/timestamping-model.md`](docs/timestamping-model.md) for the
full mental model.

### What was removed

| Removed | Status |
|---|---|
| `CarveTsaAutoConfiguration` + `TsaAnchorScheduler` | Deleted |
| `TsaHealthIndicator` + `/actuator/health/tsa` | Deleted |
| `TsaSchedulerStatusController` + `GET /api/v1/tsa/status` | Deleted |
| `TsaAnchorEscalationEvent` | Deleted |
| `ManualAnchorService` + `POST /api/v1/anchors/manual` | Deleted |
| Frontend "Anchor now" button + confirmation modal | Deleted |
| Frontend "TSA scheduler" dashboard card | Deleted |
| `carvetrace serve --tsa-provider name=url` flag | Deleted (no consumer remained after the manual endpoint was removed) |
| `carvetrace report --tsa-anchor-now` flag | Deleted (TSA is now always on) |

### Property changes

| Old property | New behaviour |
|---|---|
| `carvetrace.tsa.enabled` | Removed. No consumer. |
| `carvetrace.tsa.anchor-interval` | Removed. (Was scheduler-specific.) |
| `carvetrace.tsa.anchors-dir` | Removed. (The `tsa-anchors/` directory stops growing ; existing files in it remain readable by `carvetrace report --tsa-anchors-dir <path>` if you want to embed them in a one-off report.) |
| `carvetrace.tsa.providers[]` (SDK starter) | Removed. The `carvetrace report` CLI reads `--tsa-provider-url <url>[,<url>...]` instead, and defaults to DigiCert + Sectigo when no override is supplied. |
| `carvetrace.tsa.failure-policy.*` | Removed. (Was scheduler-specific.) |
| `carvetrace.tsa.mode` | Removed. (Was scheduler-specific.) |
| `carvetrace.tsa-providers[N]` (server) | Removed. (Was the `serve` command's flag-to-property bridge.) |
| `carvetrace.ots.upgrade.enabled` | **Unchanged.** Still gates the OTS scheduler. |
| `carvetrace.ots.upgrade.interval` | **Unchanged.** Default `PT1H`. |
| `carvetrace.ots.upgrade.max-attempts-per-anchor` | **Unchanged.** Default 10. |
| `carvetrace.ots.upgrade.calendars[]` | **NEW.** Optional override of the default OpenTimestamps calendars used by the scheduler's initial-anchor submission. Empty = defaults. |

### CLI changes

| Old invocation | New equivalent |
|---|---|
| `carvetrace report ... --tsa-anchor-now` | `carvetrace report ...` (TSA is now always on) |
| `carvetrace report ... --tsa-anchor-now --tsa-provider-url <url>` | `carvetrace report ... --tsa-provider-url <url>` |
| `carvetrace report ...` (no TSA call) | `carvetrace report ... --allow-no-tsa` (dev/test only ; flag prints a WARN line on stderr) |
| `carvetrace serve --tsa-provider name=url` | Flag removed. Consumer was the deleted `ManualAnchorService`. |
| `POST /api/v1/anchors/manual` (curl / UI button) | No replacement. Run `carvetrace report --tsa-provider-url <url> --output <path>` to produce a one-off TSA-stamped artefact. |
| `GET /api/v1/tsa/status` | No replacement. Scheduler no longer exists ; use `GET /api/v1/anchors` to list embedded RFC 3161 anchors + OTS anchors. |

### New exit code

| Exit code | Trigger |
|---|---|
| 4 | `carvetrace report` invoked without `--allow-no-tsa` and the TSA call failed against every configured provider. The report file is NOT written. |

### Wiring the OTS scheduler's initial-anchor path

The hourly Bitcoin anchoring only fires when three pieces are wired
inside the producer's Spring Boot app :

```yaml
carvetrace:
  ots:
    upgrade:
      enabled: true
      interval: PT1H
      # Optional — defaults to the public Eternity Wall calendars.
      calendars:
        - https://alice.btc.calendar.opentimestamps.org/digest
        - https://bob.btc.calendar.opentimestamps.org/digest
```

```java
@Configuration
class OtsAnchoringConfig {

    @Bean(name = "carveTraceChainHeadSupplier")
    Supplier<byte[]> chainHeadSupplier(EventQueryService events) {
        return () -> events.currentChainHead(); // 32-byte SHA-256
    }

    @Bean
    OtsUpgradeStore otsStore(/* your persistence dependencies */) {
        return new MyOtsUpgradeStore(...); // override persistFreshAnchor + pending + record
    }
}
```

Without these, the scheduler still runs but does nothing — the
default `NO_OP` store yields no anchors and skips the initial-anchor
path. Existing v0.3-pre wiring that only implemented `pending()` +
`record(...)` continues to work for the upgrade loop, but will not
contribute fresh hourly anchors.

### Existing chain data is unaffected

- Already-emitted events remain valid.
- Already-generated reports remain valid (their embedded
  `TsaAnchor` entries verify with the same Java / Python / WASM
  verifiers ; nothing about the verifier's contract changed).
- `.tsaa` files persisted under the removed scheduler's
  `anchors-dir` are still readable by `carvetrace report
  --tsa-anchors-dir <path>` (the loader path was preserved precisely
  for this case).

### Verifier contract

**Unchanged.** Java, Python, and WASM verifiers produce byte-identical
verdicts on reports generated before and after the simplification.
A pending OTS anchor (no Bitcoin block yet) is still surfaced as
`⏳ PENDING_BITCOIN_CONFIRMATION`, not as a failure.

### Test surface delta

| Test class | Status |
|---|---|
| `TsaAnchorSchedulerHardenTest` | Deleted |
| `TsaHealthIndicatorTest` | Deleted |
| `ManualAnchorServiceTest` | Deleted |
| `AnchorControllerTest` | Updated — manual endpoint test rewritten to assert 404 |
| `EndpointAuthorizationTest` | Updated — manual endpoint test rewritten to assert 404 |
| `OtsUpgradeSchedulerTest` | Extended with three new tests covering the initial-anchor path (skip without supplier, skip on NO_OP store, idempotent for stable head) |
| `ReportCommandTest` + `ReportCommandV012ExtensionTest` | Updated — added `--allow-no-tsa` to non-TSA-specific tests, replaced opt-in-flag tests with mandatory-TSA + escape-hatch tests, added new `tsa_failure_aborts_report_with_exit_4` test |
| `UserReportE2EHappyPathTest` | Updated — dropped `--tsa-anchor-now` flag, mock TSA path now drives the always-on call |
| `Anchoring.test.tsx` | Rewritten — asserts two-section layout, asserts no manual trigger ever renders |
| `Dashboard.integrity.test.tsx` | Updated — mock for `/anchors` path added (was only `/anchors/latest`) |

---

## See also

- [`RELEASE_NOTES_v0.3.0.md`](RELEASE_NOTES_v0.3.0.md)
- [`docs/timestamping-model.md`](docs/timestamping-model.md)
- [`docs/opentimestamps-guide.md`](docs/opentimestamps-guide.md)
- [`docs/migration/ctp-removal.md`](docs/migration/ctp-removal.md)
