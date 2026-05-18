# CarveTrace observability guide

How to wire Prometheus scraping + Grafana dashboards into a CarveTrace
deployment. Covers metric naming conventions, the recommended Spring
Boot configuration, the supplied dashboard JSON, and a starter set of
PromQL queries.

## Audience

This guide and the supplied `carvetrace-dashboard.json` target **SRE
teams operating CarveTrace** — producer throughput, anchoring latency,
outbox backlog, chain disk usage. It is an operational health dashboard.

**Compliance officers are not the audience.** Article 12 / Annex IV
evidence (operator identification, dataset references, biometric match
audits, retention proofs, bias monitoring) is surfaced through the AI
Act web UI (`docs/ui-ai-act-guide.md`) and signed evidence reports
(`docs/evidence-report-guide.md`), not through Prometheus counters.
The dedicated compliance officer interface — **F1/F2/F3 (work order 14)** —
is the planned single-pane surface for that audience; until it ships,
direct compliance users to the AI Act UI rather than to Grafana.

## CLI metrics caveat

`carvetrace_reconcile_*` and `carvetrace_verify_*` are emitted by
`carvetrace-cli`. They only become visible to a Prometheus scraper in
one of two configurations:

1. **Long-lived `carvetrace serve` process (recommended).** The CLI
   `serve` subcommand starts an embedded Spring Boot HTTP server
   exposing `/actuator/prometheus`. Reconcile / verify operations
   invoked via the HTTP API accumulate into the running registry and
   are scraped on the standard pull interval.
2. **Pushgateway (not bundled).** Ephemeral one-shot invocations
   (`carvetrace reconcile --ctp ... && exit`) write to the Micrometer
   global registry, which is destroyed when the JVM exits. To capture
   those, wire a Prometheus pushgateway client into the CLI host or
   run the same operation against `carvetrace serve` over HTTP.

A short-lived CLI invocation **without** either of the above produces
no Prometheus-visible signal — the counters increment in-memory and
are then discarded with the JVM. This is expected behaviour for
push-style metrics in pull-only scrape models; document it for your
on-call runbook.

## Current state (v0.2.1)

CarveTrace embeds Micrometer as a compile-scope dependency in
`carvetrace-sdk-java-pro`, `carvetrace-sdk-adapter-rocksdb`,
`carvetrace-sdk-spring-boot-starter`, `carvetrace-verify`, and
`carvetrace-cli`. The Spring Boot starter registers a
`/actuator/carvetrace` endpoint exposing per-consumer aggregate
metrics. Adding `io.micrometer:micrometer-registry-prometheus` to the
application classpath wires the same metrics to the
`/actuator/prometheus` endpoint (standard Spring Boot 3.x behaviour,
no extra code).

**v0.2.1 — comprehensive metrics are wired.** Producer, TSA, outbox,
reconcile, and verify operations all register `Counter` / `Timer` /
`Gauge` meters against `Metrics.globalRegistry` (no-op until an
application binds a real registry, then live). The dashboard panels
populate immediately once a Prometheus registry is bound.

## Enabling Prometheus scraping

`application.yml` snippet:

```yaml
management:
  endpoints:
    web:
      exposure:
        include: carvetrace,health,info,prometheus
  endpoint:
    prometheus:
      access: read_only
    carvetrace:
      access: read_only
  metrics:
    tags:
      application: ${spring.application.name:carvetrace}
      env: ${ENV:dev}
```

Maven dependencies (in your application's `pom.xml`, *not* in the
starter):

```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
```

After redeploy, `/actuator/prometheus` returns the standard text/plain
exposition format; point any Prometheus scraper at it.

## Metric naming convention

CarveTrace follows the standard Prometheus naming rules + the
`carvetrace_<component>_<metric>_<unit>` shape:

- Component prefixes: `events`, `writeEvent`, `tsa`, `outbox`,
  `reconcile`, `verify`, `chain`.
- Tag set kept minimal — `producer_id`, `shard_id`, `event_type`,
  `provider`, `status`, `verdict`, `anomaly_type` — to keep cardinality
  bounded for Prometheus.

## Metric catalogue (v0.2.1 shipped)

These are the metrics the dashboard JSON queries against. Lines marked
**(v0.2.1)** are wired in source. The `(deferred)` row for anomalies
remains a follow-up because the anomaly-type breakdown requires drilling
into `ReconcileResult` detail; the verdict-tagged counter is shipped.

### Producer (carvetrace-sdk-java-pro + carvetrace-sdk-adapter-rocksdb)

| metric | type | tags | notes |
|---|---|---|---|
| `carvetrace_events_written_total` | counter | `producer_id`, `shard_id` | v0.2.1 |
| `carvetrace_writeEvent_duration_seconds` | timer (histogram) | `producer_id` | v0.2.1 |
| `carvetrace_writeEvent_errors_total` | counter | `producer_id` | v0.2.1 |

### TSA anchoring (carvetrace-verify TsaAnchorService + the starter scheduler)

| metric | type | tags | notes |
|---|---|---|---|
| `carvetrace_tsa_anchors_total` | counter | `provider`, `status` | v0.2.1 |
| `carvetrace_tsa_anchor_duration_seconds` | timer | `provider` | v0.2.1 |
| `carvetrace_tsa_anchor_age_seconds` | gauge | (none) | v0.2.1 — single global gauge (last anchor across all chains), not per-shard |

### Outbox (carvetrace-sdk-spring-boot-starter CarveOutboxAspect + OutboxScheduler)

| metric | type | tags | notes |
|---|---|---|---|
| `carvetrace_outbox_pending_count` | gauge | (none) | v0.2.1 |
| `carvetrace_outbox_published_total` | counter | `producer_id`, `status` | v0.2.1 |
| `carvetrace_outbox_publish_duration_seconds` | timer | (none) | v0.2.1 |
| `carvetrace_outbox_publish_lag_seconds` | histogram | (none) | v0.2.1 |

### Reconcile (carvetrace-cli reconcile command + carvetrace-verify ComparisonEngine)

| metric | type | tags | notes |
|---|---|---|---|
| `carvetrace_reconcile_runs_total` | counter | `verdict` | v0.2.1 |
| `carvetrace_reconcile_duration_seconds` | timer | (none) | v0.2.1 |
| `carvetrace_reconcile_anomalies_total` | counter | `anomaly_type` | deferred |

### Verifier (carvetrace-cli verify command)

| metric | type | tags | notes |
|---|---|---|---|
| `carvetrace_verify_operations_total` | counter | `format`, `verdict` | v0.2.1 |
| `carvetrace_verify_duration_seconds` | timer | `format` | v0.2.1 |

### Chain state (polled gauges in carvetrace-sdk-adapter-rocksdb)

| metric | type | tags | notes |
|---|---|---|---|
| `carvetrace_chain_seq_current` | gauge | `producer_id`, `shard_id` | v0.2.1 |
| `carvetrace_chain_size_bytes` | gauge | `producer_id`, `shard_id` | v0.2.1 |

### Per-consumer (currently exposed via /actuator/carvetrace, v0.2.0)

| metric | type | source |
|---|---|---|
| `carvetrace.registered_consumers` | gauge | `CarveMetricsActuatorEndpoint` |
| `carvetrace.consumer_invocations_total` | counter | per-consumer aggregate |
| `carvetrace.consumer_errors_total` | counter | per-consumer aggregate |

These three are visible immediately via the existing endpoint. Adding
the Prometheus registry to the application classpath exposes them at
`/actuator/prometheus` under the names above.

## Importing the dashboard

The dashboard JSON lives at `carvetrace/docs/grafana/carvetrace-dashboard.json`.

In Grafana 9.0+:

1. Dashboards → Import.
2. Upload `carvetrace-dashboard.json` (or paste the JSON body).
3. Set the `Prometheus datasource` template variable to your Prometheus
   data source.
4. Save.

The dashboard has six rows (health overview, throughput, TSA, outbox,
reconcile results, resource usage) totalling ~15 panels.

## PromQL examples

Per-producer events/sec, last 5 minutes:

```promql
sum by (producer_id) (rate(carvetrace_events_written_total[5m]))
```

writeEvent p99 latency across all producers:

```promql
histogram_quantile(
  0.99,
  sum by (le) (rate(carvetrace_writeEvent_duration_seconds_bucket[5m]))
)
```

Stale anchors — anchored hash older than 6 hours:

```promql
max(carvetrace_tsa_anchor_age_seconds) > 21600
```

Outbox publish lag breach — backlog older than 60s:

```promql
histogram_quantile(
  0.95,
  sum by (le) (rate(carvetrace_outbox_publish_lag_seconds_bucket[5m]))
) > 60
```

Reconcile failure rate in last 24h:

```promql
sum(increase(carvetrace_reconcile_runs_total{verdict!="VERIFIED"}[24h]))
/
sum(increase(carvetrace_reconcile_runs_total[24h]))
```

## Alerting (suggested)

Drop these into Prometheus / Alertmanager (adjust thresholds to your SLO):

```yaml
groups:
  - name: carvetrace.tsa
    rules:
      - alert: CarvetraceTsaAnchorStale
        expr: max(carvetrace_tsa_anchor_age_seconds) > 21600
        for: 5m
        labels: {severity: warning}
        annotations:
          summary: "TSA anchor older than 6h"
          description: "The latest TSA anchor for the chain is older than 6 hours. Check upstream TSA reachability."
      - alert: CarvetraceTsaAnchorFailureRate
        expr: sum by (provider) (rate(carvetrace_tsa_anchors_total{status!="success"}[15m])) / sum by (provider) (rate(carvetrace_tsa_anchors_total[15m])) > 0.10
        for: 15m
        labels: {severity: warning}
        annotations:
          summary: "TSA anchor failure rate > 10% for provider {{ $labels.provider }}"
  - name: carvetrace.outbox
    rules:
      - alert: CarvetraceOutboxBacklog
        expr: carvetrace_outbox_pending_count > 10000
        for: 10m
        labels: {severity: warning}
        annotations:
          summary: "Outbox backlog > 10k events"
          description: "Outbox publisher is not keeping up with the producer; check the downstream sink."
  - name: carvetrace.producer
    rules:
      - alert: CarvetraceWriteEventErrors
        expr: sum by (producer_id) (rate(carvetrace_writeEvent_errors_total[5m])) > 0.1
        for: 5m
        labels: {severity: critical}
        annotations:
          summary: "Producer {{ $labels.producer_id }} write error rate > 0.1/s"
```

## Integration patterns

### Prometheus Operator (kube-prometheus-stack)

Use a `ServiceMonitor` per CarveTrace pod:

```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: carvetrace
  namespace: carvetrace
  labels: {release: kube-prometheus-stack}
spec:
  selector:
    matchLabels: {app: carvetrace}
  endpoints:
    - port: management
      path: /actuator/prometheus
      interval: 30s
      scrapeTimeout: 10s
```

### Standalone Prometheus

Scrape config:

```yaml
scrape_configs:
  - job_name: carvetrace
    metrics_path: /actuator/prometheus
    static_configs:
      - targets:
          - carvetrace-producer-01:8080
          - carvetrace-producer-02:8080
```

### Cloud-managed Prometheus (AWS AMP / Azure Monitor / GCP Cloud Monitoring)

All three cloud-managed Prometheus offerings can scrape via standard
remote-write from a self-hosted Prometheus, or use their native scraping
config (AMP via `aws ssm` exec collector, Azure Monitor via
`azureMonitorForPrometheus`, GCP via the Managed Service for Prometheus
collector). The `/actuator/prometheus` endpoint format is the standard
text/plain exposition, compatible with all of them.

## What's deferred

- **`carvetrace_reconcile_anomalies_total{anomaly_type}`** — the
  verdict-tagged `_runs_total` counter ships in v0.2.1 (see catalogue
  above). The per-anomaly-type breakdown requires drilling into
  `ReconcileResult` to enumerate per-event anomaly classifications;
  scheduled for v0.2.2.

All other metrics in the catalogue are wired and emit through
`Metrics.globalRegistry`. Applications that bind a Prometheus registry
(via `micrometer-registry-prometheus` + Spring Boot auto-config) see
the values populate in `/actuator/prometheus` immediately, no source
changes needed.
