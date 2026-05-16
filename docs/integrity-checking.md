# Chain integrity checking (v0.2.4 — CARVETRACE.SELFVERIFY.WIRE)

CarveTrace v0.2.4 ships self-verification of a producer's chain: a background
job walks the events table and recomputes every event's `parent_hash` and
canonical hash. Divergence ⇒ the producer publishes a Spring `ChainIntegrityDivergenceEvent`,
logs an `ERROR`, and (optionally) fails fast by closing the application context.

## What it covers

| Tamper scenario (from RECON_TAMPER_PROTECTIONS) | v0.2.3 | v0.2.4 |
|---|---|---|
| 1. Edit a committed event's payload in RocksDB | NOT DETECTED | **DETECTED** |
| 2. Delete the tail event | DETECTED CONDITIONALLY | **DETECTED** |
| 3. Reorder two committed events | NOT DETECTED | **DETECTED** |
| 5. Rewrite the entire chain offline, re-sign with same key | NOT DETECTED | **STILL NOT DETECTED** (key holder ⇒ external anchor needed) |
| 6. Bit-flip a committed event | NOT DETECTED | **DETECTED** (when the modified block is re-hashed) |
| 10. Strip a co-signer from a multi-party event | NOT DETECTED | DETECTED ONLY IF `ChainVerifier` recomputes multi-party hashes — see [`MULTIPARTY.VERIFY.WIRE`](roadmap.md#v026--multiparty-verify-wire) (v0.2.6) |

## Architecture

The starter exposes a `ChainIntegrityChecker` and a `ChainIntegrityScheduler`
auto-configured under prefix `carvetrace.integrity`:

```yaml
carvetrace:
  integrity:
    enabled: true                   # default
    check-interval-ms: 600000       # default 10 minutes
    full-check-on-startup: true     # first pass at boot
    fail-fast-on-divergence: false  # close the application context on FAIL
```

The checker depends on an application-supplied `Supplier<Iterator<CarveEvent>>`
bean qualified `carveTraceChainEventsSupplier`. This mirrors the pattern used
by the v0.1.1 TSA scheduler (`carveTraceChainHeadSupplier`). When the supplier
bean is absent the autoconfig registers nothing — same graceful pattern.

```java
@Bean(name = "carveTraceChainEventsSupplier")
public Supplier<Iterator<CarveEvent>> chainEventsSupplier(ProducerContext producer) {
    return producer::events;
}
```

## REST surface

The CLI server's `serve` mode exposes `/api/v1/integrity/`:

- `GET /api/v1/integrity/status` — VIEWER. Returns the last cached result.
- `POST /api/v1/integrity/check` — OPERATOR. Triggers a synchronous check and
  returns the fresh result.

Response shape (`IntegrityResultDto`):

```json
{
  "status": "PASS",
  "lastCheckedAt": "2026-05-16T14:32:18Z",
  "eventsChecked": 142,
  "durationMillis": 1230,
  "firstDivergenceSeq": -1,
  "divergenceReason": null
}
```

On FAIL the same shape carries the offending seq and reason:

```json
{
  "status": "FAIL",
  "firstDivergenceSeq": 42,
  "divergenceReason": "parent_hash mismatch: expected ... but event references ..."
}
```

## CLI

```
carvetrace integrity check --carve-data /var/lib/carvetrace/data [--format json] [--exit-on-divergence]
```

- Exit code 0 — PASS (or FAIL when `--exit-on-divergence` is not set)
- Exit code 1 — ERROR (RocksDB inaccessible, etc.)
- Exit code 2 — FAIL (only when `--exit-on-divergence`)

## Metrics

Emitted via Micrometer (visible at `/actuator/prometheus` when actuator is
on the classpath):

- `carvetrace_chain_integrity_check_total{outcome="pass"|"fail"|"error"}` — Counter
- `carvetrace_chain_integrity_check_duration_seconds` — Timer
- `carvetrace_chain_integrity_events_checked_total` — Counter
- `carvetrace_chain_integrity_last_check_timestamp_seconds` — Gauge
- `carvetrace_chain_integrity_divergence_seq` — Gauge (`-1` if no divergence)

## Hooking your own alerting

Listen for the Spring event:

```java
@EventListener
public void onDivergence(ChainIntegrityDivergenceEvent ev) {
    IntegrityCheckResult r = ev.result();
    // page oncall, freeze writes, etc.
}
```

## Limits

Self-verification detects chain modifications **by parties without the
producer's private key**. It does NOT detect tampering by an attacker who
possesses the private key and re-signs a fabricated chain — for that threat
model, combine integrity checking with external anchor publishing
(v0.2.7 `ANCHOR.PUBLISHER`).

Bit-flips inside RocksDB SST files are detected only on the next pass that
re-reads the affected block ; RocksDB's per-block CRC32 surfaces *some*
corruption at the storage layer, but the application-layer guarantee is
"if the bytes change between two passes, the next pass catches it".

The scheduler keeps `lastCheckedSeq` in memory only — a restart re-walks
the full chain. Persistent incremental state lands in a later release.
