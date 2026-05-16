# External anchor publishing (v0.2.7 — CARVETRACE.ANCHOR.PUBLISHER)

CarveTrace v0.2.7 fans out every in-chain TSA anchor to one or more
**customer-controlled destinations** (an S3 bucket with object lock, a
syslog server, a SIEM HEC endpoint, a local append-only file).

The detection guarantee is the **"two-out-of-two compromise needed"**
property : an attacker who controls the producer key can rewrite the
local chain (scenario 5 from `RECON_TAMPER_PROTECTIONS.md`) but cannot
retroactively erase the anchors already published to the customer's
infrastructure. Detecting the rewrite is then a comparison between the
local chain and the external anchor archive.

This document assumes the operator has already shipped v0.2.5
(`mode: chain` anchor-in-chain) — the publisher fans out the anchor
events emitted by `TsaAnchorChainEmitter`.

## Configuration

```yaml
carvetrace:
  anchor:
    publisher:
      enabled: true            # default false (opt-in)
      timeout: PT5S            # per-target timeout
      targets:
        - type: FILE
          id: local-evidence
          directory: /var/lib/carvetrace/anchors
        - type: WEBHOOK
          id: splunk-hec
          url: https://splunk.corp.acme.com:8088/services/collector
          hmac-secret-env: SPLUNK_HMAC_SECRET
          producer-id-header: payments-eu-west-3
```

When `enabled: true` AND at least one target instantiates successfully,
the `TsaAnchorScheduler` invokes the composite publisher after every
chain-mode anchor write. Failure of every target throws an
`AnchorPublisherException` (caught by the scheduler ; logged at WARN ;
chain write stays authoritative). Partial failure is silent — the
successful targets are sufficient for the detection guarantee.

## Target types

### `FILE`

Append-only JSONL writer. Useful for customers that rsync a local
mount (or NFS volume) to their own infrastructure.

| Property | Required | Notes |
|---|---|---|
| `directory` | yes | Must exist or be creatable by the producer's user. |

Files are written as `<directory>/anchors-YYYY-MM-DD.jsonl` where the
date is derived from the anchor's `anchoredAt` (UTC). On POSIX
filesystems the file is created with mode `0640` (owner rw, group r,
others none) on first write.

### `WEBHOOK`

POST JSON to a customer-controlled URL with an HMAC-SHA256 signature.
Integrates with Splunk HEC, Datadog Logs, Elasticsearch ingest, or any
custom endpoint.

| Property | Required | Notes |
|---|---|---|
| `url` | yes | HTTPS recommended ; HTTP allowed for on-prem only. |
| `hmac-secret-env` | yes | Name of env var holding the shared HMAC secret (min 16 chars ; 32+ recommended). |
| `producer-id-header` | no | Free-form string sent as `X-CarveTrace-Producer-Id`. |

Headers sent :

- `Content-Type: application/json`
- `X-CarveTrace-Signature: sha256=<hex>` — HMAC-SHA256 over the request body using the configured secret.
- `X-CarveTrace-Producer-Id: <producer-id-header>` — operator-supplied identifier.

Status code semantics :

- `2xx` → success.
- `4xx` (except `429`) → permanent failure ; do not retry.
- `429` or `5xx` → transient failure ; the caller's retry policy kicks in.

### Verifying webhook signatures (consumer side)

```bash
# Compute the expected signature and compare with the request header.
echo -n "$REQUEST_BODY" | openssl dgst -sha256 -hmac "$SHARED_SECRET" | awk '{print $2}'
```

Use a constant-time comparison in your consumer to avoid timing side
channels.

## JSON payload

Every publisher emits the same canonical JSON shape — deterministic so
HMAC signatures and idempotency keys are stable across producer
restarts.

```json
{
  "seq": 142,
  "anchored_at": "2026-05-16T14:00:00Z",
  "anchored_chain_hash_hex": "abcd1234...",
  "tsa_authority_subject": "DigiCert SHA256 RSA4096 TSA",
  "tsa_token_der_base64": "MIIB...",
  "producer_id": "payments-eu-west-3"
}
```

Field order is fixed. The TSA token bytes are opaque to the publisher —
the customer can independently verify them against any standard RFC 3161
client (Java BouncyCastle, OpenSSL `ts -verify`, Python `cryptography`).

## Observability

Per-target Micrometer metrics emitted by `CompositeAnchorPublisher` :

- `carvetrace_anchor_publisher_publish_total{publisher_id, outcome="success"|"failure"|"timeout"}` — Counter
- `carvetrace_anchor_publisher_publish_duration_seconds{publisher_id}` — Timer

Recommended alerts :

```promql
# Any publisher failing in the last 10 minutes :
rate(carvetrace_anchor_publisher_publish_total{outcome="failure"}[10m]) > 0

# Any publisher timing out :
rate(carvetrace_anchor_publisher_publish_total{outcome="timeout"}[10m]) > 0

# A specific publisher hasn't succeeded in 1 hour :
rate(carvetrace_anchor_publisher_publish_total{publisher_id="splunk-hec", outcome="success"}[1h]) == 0
```

## Threat-model impact

| Scenario | Pre-v0.2.7 | v0.2.7 |
|---|---|---|
| 5 — rewrite the chain offline, re-sign with same key | NOT DETECTED | **DETECTED CONDITIONALLY** — comparison between local chain and customer-side anchor archive surfaces the divergence |

The "conditional" qualifier reflects that detection requires the
customer to actually inspect their external anchor archive — CarveTrace
publishes ; CarveTrace does NOT poll the customer's destination.
Operator tooling for periodic reconciliation is a future enhancement.

## Hard guarantees

- Publication is **fire-and-forget** : failure NEVER aborts the chain
  write.
- The chain is the **primary truth** ; external publication is an
  **assurance layer**, not a condition of validity.
- The publisher MUST NOT pull producer secrets or the private key into
  the published payload. The TSA token bytes are already TSA-signed —
  no additional signing of the payload is required.

## What's NOT included in v0.2.7

- `S3AnchorPublisher` (object lock + write-once retention) — defers AWS
  SDK dep ; tracked for v0.2.10.
- `SyslogAnchorPublisher` (UDP / TCP RFC 5424) — niche, defers.
- Dead-letter persistence — current behaviour drops the record after
  internal retries are exhausted ; in-memory dead-letter queue with
  cron-replay is tracked for v0.2.10.
- REST `/api/v1/anchors/publisher-status` and Dashboard card — the
  pattern is identical to the v0.2.4 chain-integrity surface ; tracked
  for v0.2.10.
- Retry policy : v0.2.7 trusts each publisher's internal timeout +
  invokes once per scheduler tick. The next anchor tick re-publishes
  the next anchor — there is no automatic re-publication of a previous
  failed anchor today.
