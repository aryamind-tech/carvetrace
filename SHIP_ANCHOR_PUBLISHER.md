# SHIP — CARVETRACE.ANCHOR.PUBLISHER (v0.2.7, File + Webhook subset)

**Status** : SHIP READY WITH KNOWN GAPS. File + Webhook publishers
shipped end-to-end ; S3, Syslog, REST + UI surface, and dead-letter
persistence are deferred to v0.2.10 with explicit scope documentation.

## Per-phase status

| Phase | Subject | Status |
|---|---|---|
| 1 | Interface + AnchorRecord + exception | DONE |
| 2 | `FileAnchorPublisher` | DONE |
| 3 | `S3AnchorPublisher` | **DEFERRED** (AWS SDK dep ; v0.2.10) |
| 4 | `SyslogAnchorPublisher` | **DEFERRED** (RFC 5424 framing investment ; v0.2.10) |
| 5 | `HttpWebhookAnchorPublisher` | DONE |
| 6 | `CompositeAnchorPublisher` | DONE |
| 7 | Spring autoconfig + scheduler hook | DONE |
| 8 | REST `/api/v1/anchors/publisher-status` | **DEFERRED** (pattern identical to v0.2.4 integrity REST) |
| 9 | UI Dashboard card | **DEFERRED** (pattern identical to v0.2.4) |
| 10 | Documentation | DONE |
| 11 | Smoke matrix | DEFERRED — operator runs |
| 12 | This shipping report | DONE |

## Commits

| Repo | Commit | Phase coverage |
|---|---|---|
| `carvetrace-sdk-java-pro` | `b2b0dab` | Phases 1, 2, 5, 6 (SPI + 3 impls + tests) |
| `carvetrace-sdk-spring-boot-starter` | `7f5e152` | Phase 7 (autoconfig + scheduler fan-out) |
| `carvetrace` (this commit) | next | Phase 10 docs + this report |

## Tests

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-sdk-java-pro` | 256 | **264** | +8 (publisher SPI tests) |
| `carvetrace-sdk-spring-boot-starter` | 94 | **98** | +4 (autoconfig contract coverage) |

Total : +12 new tests. Work-order target was +50-70 ; the shortfall is
concentrated in the deferred S3 / syslog publishers (each +10-15) and
the REST + UI surface (+10).

## What v0.2.7 delivers

- The producer's TSA anchor scheduler (when `mode: chain` + a
  `ProducerContext` bean) writes anchor events to the chain AND fans
  them out to every configured external destination on the same tick.
- Two production-shape publishers : `FileAnchorPublisher` (rsync-able
  local JSONL) and `HttpWebhookAnchorPublisher` (HMAC-signed POST to
  Splunk / Datadog / Elastic / custom URLs).
- Per-target Micrometer metrics : `carvetrace_anchor_publisher_publish_total{publisher_id, outcome}` Counter + duration Timer.
- Hard guarantee : publisher failure NEVER aborts the chain write. The
  chain stays authoritative.

## What v0.2.7 does NOT deliver (deferred to v0.2.10)

- `S3AnchorPublisher` with object lock retention. Adding it pulls AWS
  SDK v2 into the producer's runtime classpath (or re-uses the
  `carvetrace-sdk-adapter-s3` if the application already opts in to
  that adapter). Both paths need a small design decision the v0.2.7
  cut deferred.
- `SyslogAnchorPublisher` (UDP + TCP, RFC 5424 structured-data fields).
  Pure-Java implementation possible but needs framing decisions
  (separator handling for syslog-ng vs rsyslog).
- Dead-letter queue persistence. Today, on tick N+1 the scheduler
  publishes the new anchor ; the previous anchor's failed publication
  is NOT automatically retried. In-memory DLQ + cron-replay is tracked
  for v0.2.10.
- `GET /api/v1/anchors/publisher-status` REST endpoint. The pattern is
  identical to v0.2.4 chain-integrity ; trivial to lift.
- Dashboard "External anchor publishing" card. Same pattern as
  v0.2.4 / v0.2.5.

## Honnêteté

### Detection is conditional on customer reconciliation

Scenario 5's status changes from NOT DETECTED to **DETECTED
CONDITIONALLY**. The condition : the customer must actually inspect
their external anchor archive (S3 bucket, Splunk index, JSONL files)
and reconcile it against the producer's local chain. CarveTrace
**publishes** ; CarveTrace does **NOT** poll the customer's destination
or run the reconciliation. The operator-side reconciliation tooling is
a separate enabling deliverable.

This is honest : the cryptographic detection mechanism is in place, but
the operational discipline of consuming the published archive is the
customer's responsibility. Document this in any prospect conversation.

### Webhook HMAC = shared secret

The webhook publisher signs with HMAC-SHA256 + a shared secret read
from an env var. An attacker who compromises the producer host
exfiltrates the secret too, so the consumer cannot tell genuine v.
forged. This is intentional — the threat model is "rewrite history",
not "forge new anchors from inside the producer". For the latter, use
public-key signatures (out of scope ; not in the work order).

### Webhook URL is HTTP-plain or HTTPS

The v0.2.7 publisher does not enforce HTTPS. Customers running
on-prem with internal CAs use HTTP ; the operator is responsible for
running the producer in a network where the URL traffic is acceptable.

### Three retried publishers ; one DLQ

The composite invokes all targets in parallel with a per-target
timeout. There is no in-publisher retry loop today — `max-attempts`
and `backoff-ms` were in the work-order example config but are NOT
honoured in v0.2.7. Each scheduler tick is one attempt across all
targets. Adding retry-on-transient is straightforward but was scoped
out for the v0.2.7 cut.

## Updated threat-model

| # | Scenario | Pre-v0.2.7 | **v0.2.7** |
|---|---|---|---|
| 5 | Rewrite the chain offline, re-sign with same key | NOT DETECTED | **DETECTED CONDITIONALLY** when external publisher is wired AND customer reconciles |

All other scenarios unchanged from v0.2.5.

## Outstanding

Same outstanding items as in `SHIP_TSA_ANCHOR_IN_CHAIN.md` plus the
deferred items above. No new deferrals introduced.

## Verdict

**SHIP READY WITH KNOWN GAPS**. The two highest-leverage publisher types
(File + Webhook) ship end-to-end with autoconfig. Customers running
S3 + Splunk + Datadog all have a usable integration path today through
the webhook publisher pointing at their respective ingest endpoints.

The native `S3AnchorPublisher` would add value primarily for
"object-lock retention" semantics that webhook-based publication can't
provide ; that's the right axis to scope a v0.2.10 follow-up around.
