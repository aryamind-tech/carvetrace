# TSA Cadence Configuration

> **Audience.** Operators configuring the v0.4 RFC 3161 timestamping
> subsystem. Compliance officers can skip this — it's pure operations.
>
> **Scope.** Covers `carvetrace.timestamping.tsa.*` properties, the
> four cadence modes, the persistent RocksDB anchor store, and the
> operational observability surface (Micrometer counters + WARN/ERROR
> logs + DEGRADED status). Companion to
> [`timestamping-model.md`](timestamping-model.md) which describes the
> 3-tier architecture.

CarveTrace v0.4 replaces the v0.3 "one TSA token per report" model
with a cadence-configurable background scheduler plus a report-time
safety net. The change unlocks daily / weekly / hourly cadence as a
pricing-tier differentiator AND closes the temporal-granularity gap
identified for customers who generate reports infrequently.

## Configuration

All keys live under `carvetrace.timestamping.tsa.*` in
`application.yml`. Bound to
`com.carvetrace.sdk.pro.spring.tsa.CarveTimestampingProperties`.

```yaml
carvetrace:
  timestamping:
    tsa:
      enabled: true                                   # master gate
      cadence: daily                                  # hourly | daily | weekly | on_report_only
      providers:                                      # RFC 3161 endpoints, failover order
        - { name: DigiCert,  url: http://timestamp.digicert.com }
        - { name: Sectigo,   url: http://timestamp.sectigo.com }
      timeout: PT10S                                  # per-request HTTP timeout
      re-anchor-on-report: true                       # mint a fresh anchor at report time if stale
      re-anchor-threshold: 0.5                        # re-anchor if last anchor older than cadence × threshold
      sub-hourly-override: false                      # required to set a custom interval < 1h
      custom-interval: null                           # override cadence with arbitrary Duration
      anchors-dir: /var/lib/carvetrace/tsa-anchors    # RocksDB-backed TsaAnchorStore path
```

### Cadence options

| Value | Tick interval | Tokens/year (approx) | Typical pricing tier |
|---|---|---|---|
| `hourly` | 1 h | ~8 760 | Enterprise |
| `daily` | 24 h | 365 | Standard (default) |
| `weekly` | 7 d | 52 | Pilot |
| `on_report_only` | — (scheduler off) | O(reports/year) | escape hatch / v0.4-pre behaviour |

`on_report_only` reproduces the ANCHOR_SIMPLIFICATION behaviour exactly
— no scheduled ticks, anchors only minted by `carvetrace report` at
its always-on TSA call. Use it when you want to keep paying for one
TSA token per report only.

### Sub-hourly cadence

If you need a custom interval shorter than 1 h, the validator refuses
to start unless `sub-hourly-override: true` is also set. This is a
deliberate quota-burn guard — at €0.05–0.10 per TSA token, a typo of
`every_5m` could rack up €5 000+/year unintentionally.

### Re-anchor-on-report threshold

When `carvetrace report` runs and `re-anchor-on-report: true`, the
scheduler's `ensureFreshAnchorForReport(...)` method checks whether
the most recent persisted anchor is older than
`cadence × re-anchor-threshold`. If yes, it mints a fresh anchor
synchronously before the report finalises ; if no, the existing
anchor is reused.

The default `0.5` means a fresh anchor is minted when the existing
one is more than half a cadence stale (e.g. > 12 h for daily). Set to
`1.0` to disable the safety net (only the existing anchor is used),
or to `0.0` to mint fresh on every report (defeats the cadence
optimisation).

## The persistent anchor store (RocksDB)

TSA tokens are PAID (~€0.05–0.10 each via a QTSP) and CANNOT be
re-fetched once lost — unlike OpenTimestamps proofs which the public
calendars can re-issue. The v0.4 default `TsaAnchorStore` is
`RocksDbTsaAnchorStore`, a dedicated RocksDB instance that survives
JVM restarts.

```yaml
carvetrace:
  timestamping:
    tsa:
      anchors-dir: /var/lib/carvetrace/tsa-anchors    # MUST be on persistent storage
```

Storage layout :
- Key : `tsa_anchor:<zero-padded-20-digit-covers_chain_seq_to>`
- Value : `TsaAnchor` proto bytes

Range queries (`anchorsForRange(fromSeq, toSeq)`) are O(log N) for
the seek + O(matching) for the scan, thanks to the zero-padded key
ordering being numeric-equivalent.

**Sizing** : each anchor entry is ~600 bytes (token DER ~500 B +
metadata). 8 760 anchors/year × 600 B ≈ 5.3 MB/year on hourly
cadence. Negligible vs. the chain RocksDB.

**Backup** : standard filesystem-level backup ; no need for online
snapshots since the producer is the single writer.

## Observability

### Micrometer counters

| Metric | Tags | Surface |
|---|---|---|
| `carvetrace_tsa_anchor_attempts_total` | `qtsp=any\|primary\|fallback`, `outcome=success\|failed` | Per-tick success/failure counts |
| `carvetrace_tsa_retry_queue_evictions_total` | — | Bounded retry queue overflow signal |

### Status (`TsaScheduler.status()`)

| Status | Trigger |
|---|---|
| `DISABLED` | `carvetrace.timestamping.tsa.enabled=false` |
| `ON_REPORT_ONLY` | `cadence: on_report_only` |
| `ACTIVE` | Healthy — `consecutive_failures < 3` |
| `DEGRADED` | `consecutive_failures >= 3` ; surface in the dashboard widget |

### Structured logs

Each failed tick emits :

```
tsa.scheduled_anchor_failed
  primary_qtsp=universign
  fallback_qtsp=globalsign
  attempt_at=2026-05-19T10:00:00Z
  consecutive_failures=2
  head=ab12…
  covers=100..199
  err=connection timeout
```

Severity is WARN until `consecutive_failures >= 3`, then ERROR with
`status=DEGRADED` appended.

### Retry queue

When every provider in the failover chain fails, the chain head is
enqueued into a bounded LIFO queue (capacity 100). Next tick pops
the most recent retry before attempting a fresh anchor. Queue
overflow (>100 pending retries) evicts the oldest entry and emits
`tsa.retry_queue_evicted` WARN.

The queue is in-memory only — restart loses queued retries. This is
acceptable because the chain still has OpenTimestamps Bitcoin
coverage as the long-horizon fallback.

## Failure modes — what to expect

| Scenario | Behaviour |
|---|---|
| Primary QTSP down, fallback up | Single WARN per tick + counter increment ; fallback used |
| Both QTSPs down | WARN escalates to ERROR after 3 consecutive failures + DEGRADED status ; chain head enqueued for next-tick retry ; chain writes UNAFFECTED |
| RocksDB anchor store on read-only filesystem | `IllegalStateException` on first persistFreshAnchor ; scheduler logs the failure ; tokens lost (operator alert : check disk space + permissions) |
| `cadence: on_report_only` + `--allow-no-tsa` on report | No TSA anchor in report ; verifier reports `coverage_fraction = 0.0` ; honest absence signal |
| `enabled: true` + `providers: []` + cadence ≠ `on_report_only` | Validator rejects at startup with "providers must list at least one RFC 3161 endpoint when cadence is …" |
| Bad config (negative timeout, threshold > 1.0, etc.) | Application refuses to start with a list of every violated rule (see `CarveTimestampingPropertiesValidator`) |

## Migration from v0.3 (post-ANCHOR_SIMPLIFICATION)

If you ran v0.4-pre (ANCHOR_SIMPLIFICATION), the simplest migration
path is `cadence: on_report_only` — reproduces your existing behaviour
exactly. Then opt into a scheduled cadence when ready :

1. Provision a QTSP contract (Universign, GlobalSign, etc. — see
   [`qtsp-selection.md`](qtsp-selection.md))
2. Set `cadence: daily` (or your tier's default)
3. Restart producer JVM
4. Watch `carvetrace_tsa_anchor_attempts_total{outcome=success}`
   increment hourly/daily/weekly per cadence

Already-signed v0.3 reports continue to verify under v0.4 verifiers
unchanged (proven by `RebrandWireEquivalenceTest` + the
`covers_chain_seq` legacy-anchor convention documented in the
`TsaAnchor` proto comment).

## Pricing tier mapping (operator-side, not enforced in code)

The cadence is freely configurable on the customer side. Aryamind's
deployment templates per tier SHOULD set the cadence to the tier's
expected value, but the code does NOT enforce a tier-to-cadence link
(operator decision Q3) :

| Tier | Recommended cadence | Tokens/year | Cost @ €0.07/token |
|---|---|---|---|
| Pilot | `weekly` | 52 | ~€4/year |
| Standard | `daily` | 365 | ~€26/year |
| Enterprise | `hourly` | 8 760 | ~€613/year |

A Pilot customer can technically set `hourly` ; they'll burn through
the QTSP quota limit Aryamind bought, but no software guard prevents
it. Set quotas at the QTSP contract level instead.

## See also

- [`timestamping-model.md`](timestamping-model.md) — three-tier
  architectural overview
- [`opentimestamps-guide.md`](opentimestamps-guide.md) — Bitcoin
  anchoring (tier 2)
- [`qtsp-selection.md`](qtsp-selection.md) — picking a QTSP
- `STRATEGY_DECISIONS.md` § TSA Anchoring Architecture (in
  `carvetrace_v04_prompts_v2/00_tsa_cadence/`) — the operator
  decision record
