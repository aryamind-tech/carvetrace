# SHIP — Grafana dashboard + observability-guide cleanup

**Status note (2026-05-25):** the reconcile feature referenced
throughout this SHIP report was removed in v0.4 (TD-RECONCILE-REPORT-
GHOST chantier). The "Reconcile verdicts" panel discussed below was
removed entirely from `docs/grafana/carvetrace-dashboard.json`, and
the `carvetrace_reconcile_*` metrics no longer exist. This file is
preserved as a historical record of the v0.3-era cleanup pass.

Closes the dashboard-vs-reality drift surfaced while auditing the
v0.2.0 Grafana JSON against the v0.3.0 codebase shipped 2026-05-17.
Pure documentation + dashboard JSON cleanup ; no source-code changes,
no new metrics, no version bump.

## Caveat #1 — dashboard JSON vs v0.3 codebase

Verified every PromQL query in `docs/grafana/carvetrace-dashboard.json`
against current Micrometer registrations in
`carvetrace-sdk-adapter-rocksdb`, `carvetrace-verify`,
`carvetrace-sdk-spring-boot-starter`, and `carvetrace-cli`.

| Finding | Severity | Action |
|---|---|---|
| Panel "Anomalies by type (last 24h)" queries `carvetrace_reconcile_anomalies_total{anomaly_type}` — metric not emitted (documented as deferred since v0.2.1) | broken panel ("No data") | **Removed.** Reconcile verdicts piechart widened to fill the row. |
| Source emits `carvetrace_writeEvent_errors_total{producer_id, shard_id}` but observability-guide.md catalogue and dashboard PromQL list `producer_id` only | tag-set drift, not a broken panel — dashboard `sum by (producer_id)` collapses the extra dimension | no action (working as intended) |
| Source emits `carvetrace_writeEvent_duration_seconds{producer_id, shard_id}` but dashboard `histogram_quantile` aggregates by `le, producer_id` only | same as above | no action |
| `carvetrace_tsa_anchor_age_seconds` documented in observability-guide.md with tags `producer_id, shard_id`, but `TsaAnchorService.java:76` emits a single global gauge with **no tags** | doc drift, not a broken panel — dashboard uses `max(...)` which works either way | **Fixed in observability-guide.md catalogue.** |
| No metric renames between v0.2.1 and v0.3.0 (verified via git log on Micrometer `Counter.builder` / `Timer.builder` / `Gauge.builder` call sites) | no drift | n/a |

**Net result:** 1 panel removed, 0 panels renamed, 0 metrics renamed.
Dashboard version field left at `1` per scope rules (drift was a single
non-emitted metric documented as deferred — not enough to warrant a
version bump that downstream importers would have to re-pin).

## Caveat #2 — CLI metrics scrape availability

Reconcile and verify metrics (`carvetrace_reconcile_runs_total`,
`carvetrace_reconcile_duration_seconds`, `carvetrace_verify_*`) are
registered against `Metrics.globalRegistry` from
`carvetrace-cli/.../ReconcileCommand` and `.../VerifyCommand`.

Process model verified by inspecting `CarveTraceCli.java` (PicoCLI
entry) and `ServeCommand.java`:

| Invocation mode | Prometheus visibility |
|---|---|
| `carvetrace serve` (long-lived Spring Boot HTTP server, default port 8080) | ✅ scrapeable at `/actuator/prometheus` ; `micrometer-registry-prometheus` 1.13.0 already on the CLI classpath (`carvetrace-cli/pom.xml:196`) |
| `carvetrace reconcile ...` / `carvetrace verify ...` (ephemeral one-shot) | ❌ counters increment in-memory, then JVM exits before any scrape can hit ; no pushgateway integration present (zero hits for `pushgateway`, `PushGateway`, `prometheus.push` across the repo) |

So the CLI metrics ARE real, but only land in Prometheus when reconcile
/ verify runs go through the `serve` HTTP API. Ephemeral CLI shells
produce no scrape-visible signal. Documented in the new "CLI metrics
caveat" section of `observability-guide.md`.

## Files changed

| File | Change |
|---|---|
| `docs/grafana/carvetrace-dashboard.json` | Removed "Anomalies by type (last 24h)" barchart panel ; widened "Reconcile verdicts (last 24h)" piechart from `w:12` to `w:24` to occupy the row |
| `docs/observability-guide.md` | Added **Audience** section (SRE teams, not compliance officers ; pointer to AI Act UI and F1/F2/F3 work order 14 for compliance) ; added **CLI metrics caveat** section (long-lived `carvetrace serve` vs pushgateway vs invisible-on-ephemeral) ; fixed `carvetrace_tsa_anchor_age_seconds` tag row in the catalogue (was `producer_id, shard_id`, now `(none)` with note that it is a single global gauge) |

## Out of scope (deliberate)

- No new AI Act / Article 12 metrics added — deferred to v0.4 or
  post-Discovery per `ROADMAP.md`.
- No separate "compliance" dashboard — compliance audience routes
  through the AI Act UI and evidence reports, not Grafana.
- No dashboard `version` bump — single non-emitted metric removed,
  no consumer-visible query renames.
- No source-code changes — tag drift on `writeEvent_*` left in place ;
  source is authoritative and dashboard queries already aggregate
  correctly.

## Verification

- `carvetrace-dashboard.json` is valid JSON: `jq . carvetrace-dashboard.json > /dev/null` (re-run after merge).
- 18 remaining dashboard queries map 1:1 to actively-instrumented
  Micrometer meters (verified file:line in the audit transcript).
- `observability-guide.md` catalogue row for
  `carvetrace_tsa_anchor_age_seconds` now matches
  `TsaAnchorService.java:76-86`.

## Operator-gated next steps (none triggered)

- No release artefacts to publish (docs-only, no Maven coordinates touched).
- No remote pushes performed.
- Re-import the dashboard in Grafana (`Dashboards → Import → replace existing`) at operator discretion — no schema change beyond the panel removal.
