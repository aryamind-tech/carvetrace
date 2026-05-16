# TSA Anchoring — RFC 3161 in CarveTrace v0.1.1

**Status:** v0.1.1 GA. Apache 2.0.

## Why TSA anchors

A producer's ECDSA signature over an event proves "the holder of this private
key produced these bytes" but does NOT prove WHEN. Without an external time
witness, a customer running adversarial CarveTrace could rewrite a chain by
re-signing fresh events with the same key + back-dated HLCs — an auditor
inspecting the .ctp would have no way to refute the fabrication.

RFC 3161 timestamp authorities solve this. A TSA is an independent third
party (DigiCert, Sectigo, GlobalSign, FreeTSA, ...) that signs your chain
root with a TimeStampToken carrying the TSA's claimed time. The token is
cryptographically tied to the chain root via the TSA's own RSA / EC
signature. To rewrite history, an adversary would need the TSA's private
key — out of customer reach by construction.

CarveTrace v0.1.1 ships :
- `TsaClient` (carvetrace-verify) — outbound RFC 3161 client, multi-provider
  failover
- `TsaAnchorService` (carvetrace-verify) — periodic anchoring + persistence
- Spring Boot autoconfig (carvetrace-sdk-spring-boot-starter) — fully
  declarative scheduler
- `TsaAnchorVerifier` (carvetrace-verify) — offline anchor validation
- Wiring into `carvetrace report --tsa-anchors-dir` + `carvetrace reconcile
  --tsa-anchors-dir` so anchors land inside signed reports
- `carvetrace verify` displays per-anchor TSA gen-time

## Configuration (Spring Boot)

In `application.yml` :

```yaml
carvetrace:
  tsa:
    enabled: true
    anchor-interval: PT1H
    anchors-dir: /var/lib/carvetrace/tsa-anchors
    providers:
      - name: DigiCert
        url: http://timestamp.digicert.com
      - name: Sectigo
        url: http://timestamp.sectigo.com
      - name: GlobalSign
        url: http://timestamp.globalsign.com/tsa/r6advanced1
```

Defaults : disabled. The application MUST also provide a
`carveTraceChainHeadSupplier` bean returning the current 32-byte chain head.

## Frequency trade-offs

| Anchor interval | Storage / cost | Time-witness resolution |
|---|---|---|
| PT1M (every minute) | High (1440 anchors / day = ~150 MB / month) | Sub-minute precision |
| PT1H (default) | Medium (24 / day, ~2.5 MB / month) | Hourly precision |
| PT24H (daily) | Low (~100 KB / month) | Daily precision |

Most regulatory contexts (audit, compliance, RGPD) only need daily-to-hourly
resolution. Real-time AI inference workloads with disputes-likely contexts
(insurance pricing, credit decisions) may want PT5M or PT15M.

Cost : commercial TSAs typically charge per token after a free tier. FreeTSA
has no quota but no SLA. DigiCert / Sectigo / GlobalSign have generous free
tiers (~10K tokens/month) — enough for hourly anchoring of dozens of producers.

## Multi-provider failover

`TsaClient` tries providers in declaration order. First HTTP 200 +
parseable TimeStampResponse wins. If all providers fail (network down,
provider outage, all return 5xx), the scheduler logs a WARNING and retries
on the next interval — never crashes the app.

Recommended config : 2-3 providers minimum, mixed across CAs (avoid
single-vendor outages). FreeTSA as a no-cost fallback.

## Anchor file layout

Persisted under `anchors-dir/anchor-<hlc>.tsaa`, where each file is a
serialized `TsaAnchor` proto containing :

- `anchor_time_hlc` : when the anchor was created
- `chain_head_at_anchor` : 32-byte chain head being anchored
- `tsa_token_der` : RFC 3161 DER-encoded TimeStampToken
- `tsa_provider` : human label ("DigiCert" etc.)

The `carvetrace report --tsa-anchors-dir <dir>` and
`carvetrace reconcile --tsa-anchors-dir <dir>` flags read every `.tsaa`
file and embed the anchors in the signed report.

## Offline verification

`carvetrace verify` validates each TSA anchor independently :

1. Parse `tsa_token_der` as RFC 3161 TimeStampToken (BouncyCastle).
2. Extract the embedded TSA cert (self-validating mode in v0.1.1 ;
   trust-root-pinned variant lands in v0.2 via `TsaTrustStore`).
3. Verify the CMS signature on the token under the embedded cert.
4. Compare the TSTInfo MessageImprint hash to the report's `chain_root` —
   the anchor's claim is "this TSA timestamped this chain head".

Output line per anchor :

```
✓ TSA anchor 1/3      : VALID (DigiCert, 2026-05-15T11:00:00Z)
✗ TSA anchor 2/3      : FAILED — HASH_MISMATCH : ...
```

## Threat model

What TSA anchors PROTECT against :

- **Customer adverse rewriting** : without TSA, a customer with the
  signing key could re-sign an alternate chain. With TSA tokens spread
  across independent CAs, they would also need the CA's private key.
- **Backdating** : the TSA token's gen-time is signed by the CA, so claims
  about "when the chain was built" can be cross-checked against TSA times.

What TSA anchors do NOT protect against :

- **Anchoring forwards** : a customer could anchor a chain only AT the
  moment of anchoring, then back-fill events afterward and re-anchor. The
  TSA only attests "this chain head existed at this time", not "no events
  before this time were signed after this time". Auditors should require
  multiple anchors over the period.
- **TSA collusion** : if the TSA itself is compromised, the anchor
  guarantee falls. Mixed providers + observability mitigate.
- **Local clock skew at signing time** : the producer's HLC is its own
  clock ; TSA anchors don't validate per-event HLCs, only the chain root.

## Limitations + future work

v0.1.2 limitations (down from v0.1.1) :

- ~~Trust roots NOT yet pinned in `TsaAnchorVerifier`.~~ **RESOLVED in v0.1.2.**
  `TsaAnchorVerifier.verify(anchor, expectedChainRoot, trustStore)` accepts a
  `TsaTrustStore`. When supplied, the embedded TSA cert MUST equal a cert in
  the store OR have an issuer DN matching a trusted cert's subject DN ;
  otherwise rejected with `Reason.UNTRUSTED_TSA_CERT`. The 2-arg overload is
  preserved for back-compat self-validating mode (useful for in-process test
  TSAs and dev environments).
- Full X.509 chain building (CertPathValidator-based path construction with
  intermediate cert support) deferred to v0.2 — the v0.1.2 issuer-DN match
  + exact-cert-equality check is sufficient for the typical "pin a small set
  of well-known TSA root certs" usage pattern.
- Anchor files persist as flat `.tsaa` per file — at PT1M intervals over
  years this accumulates many small files. v0.2 will add a rollup format.
- No automatic anchor pruning — operators MUST rotate the anchors dir
  manually if storage matters.

## Failure policy and escalation (v0.2.9)

The v0.2.9 scheduler tracks consecutive failures and the gap since the
last successful anchor. Configuration under `carvetrace.tsa.failure-policy` :

```yaml
carvetrace:
  tsa:
    failure-policy:
      max-consecutive-failures: 5      # default
      gap-alert-threshold: PT1H        # 1h max acceptable gap
      on-escalation: WARN              # WARN | HALT | PUBLISH
```

Behavior :

| `on-escalation` | When threshold crossed |
|---|---|
| `WARN` (default) | Log `SEVERE` + publish `TsaAnchorEscalationEvent`. Producer keeps running. |
| `HALT` | Log + publish + call `ConfigurableApplicationContext.close()` so the producer exits before serving more requests with a stale anchor state. |
| `PUBLISH` | Log `INFO` + publish. Used when an upstream alerting pipeline listens to the event and the operator does not want the scheduler to escalate locally. |

Metrics emitted on each tick :

- `carvetrace_tsa_anchor_consecutive_failures` — Gauge
- `carvetrace_tsa_anchor_gap_seconds` — Gauge (∞ until first successful anchor)
- `carvetrace_tsa_anchor_escalation_total{reason="consecutive_failures"|"staleness"}` — Counter

### What to do when an escalation fires

1. Check `/actuator/health` for the `tsa` health indicator (when Actuator
   is wired).
2. Confirm the TSA endpoint is reachable from the producer host
   (`curl http://timestamp.digicert.com` etc.).
3. If multiple providers are configured and the primary is down, the
   TSA client tries the fallback — check logs for the provider attempt
   sequence.
4. If all providers are down for an extended window, the operator
   decides whether to keep the producer running (accepting an audit gap)
   or stop accepting new writes until anchoring resumes.

The escalation event does NOT stop the producer's chain writes. Stopping
writes is an operator decision ; the v0.2.9 `HALT` mode is the
opinionated way to enforce it programmatically.

### Parse failures on existing `.tsaa` files

v0.2.9 surfaces the previously-silent parse-failure path of
`TsaAnchorService.readAll` through a new structured method
`readAllWithFailures()` returning `ReadResult(anchors, parseFailures)`.
A non-zero `carvetrace_tsa_anchor_file_parse_failures_total` indicates
one of :

- Corrupted `.tsaa` file on disk (filesystem error, partial write).
- A `.tsaa` file written by an incompatible CarveTrace version.
- Deliberate tampering (recon scenario 8).

The legacy `readAll()` signature is preserved and returns only the
successful entries ; downstream callers continue to work unchanged.

## Anchors in chain (v0.2.5 — CARVETRACE.TSA.ANCHOR.IN.CHAIN)

v0.2.5 ships an alternative anchor storage mode that writes the TSA
anchor as a chain event instead of an orphan `.tsaa` file. The mode is
**opt-in** via `carvetrace.tsa.mode: chain` ; v0.2.3 file-mode remains
the default and is fully supported.

### Mechanism

When `mode: chain` :

1. The scheduler reads `ProducerContext.currentHead()` at each tick.
2. It asks the configured `TsaClient` for an RFC 3161 TimeStampToken
   over SHA-256(head) — same machinery as file-mode.
3. It wraps `(head, token, tsa identity, hlc)` in an
   `ExternalTimeAnchor` payload (the existing v0.2.0 lifecycle event
   type — no new wire format).
4. It calls `ProducerContext.writeEvent(payload, EXTERNAL_TIME_ANCHOR_SCHEMA, [])`.

The resulting event has the chain head as its `parent_hash`. Every
prior event in the chain is now cryptographically fixed by the anchor :
tampering with any earlier event breaks the hash cascade through the
anchor event, surfacing in the v0.2.4 self-verify pass.

### Wiring (Spring Boot)

```yaml
carvetrace:
  tsa:
    enabled: true
    mode: chain                                 # opt-in
    providers:
      - name: DigiCert
        url: http://timestamp.digicert.com
```

The application must supply a `ProducerContext` bean (any
implementation — RocksDb-backed in production, in-memory for tests).
When `mode: chain` AND a `ProducerContext` bean is present, the
scheduler routes through `TsaAnchorChainEmitter`. When either condition
is missing, the scheduler falls back to file-mode and writes a
`.tsaa` file (logged at INFO at boot).

### Self-verify integration

The v0.2.5 `ChainIntegrityChecker` recognizes anchor events
automatically when an `Rfc3161AnchorVerifier` bean is wired (the
autoconfig provides one seeded with `TsaTrustStore.defaultBundledRoots()`
by default). For each anchor event :

- Asserts `anchored_chain_hash == event.parent_hash` (cryptographic
  binding to the chain).
- Validates the RFC 3161 token via the configured trust store.
- Increments `carvetrace_chain_anchors_total{outcome="valid"|"invalid"}`.
- On failure publishes a `ChainIntegrityDivergenceEvent` carrying the
  reason.

### Threat-model impact

The `.tsaa` file mode (default) was DETECTED CONDITIONALLY for scenario
8 from `RECON_TAMPER_PROTECTIONS.md` — tamper with a `.tsaa` file was
only caught when the file ended up inside a verified `CanonicalReport`.

Chain mode upgrades scenario 8 to **DETECTED** : the anchor lives in
the chain, so any tamper of the anchor's bytes breaks the chain
cascade and is caught by the self-verify pass on the next tick.

The chain-mode also tightens scenarios 1, 2, 3, 6 (all detected since
v0.2.4) by making the **time of last-known-good** explicit and signed
by an external TSA. A producer rewriting the chain offline (scenario 5
— still NOT DETECTED in v0.2.5 because the producer key is enough) can
be detected by an external anchor publisher (v0.2.7).

### Cross-language status

| Surface | Java | Python | WASM |
|---|---|---|---|
| Producer emits anchor event | YES (v0.2.5) | n/a (read-only) | n/a (read-only) |
| Live-chain self-verify re-validates anchor RFC 3161 | YES (v0.2.5) | DEFERRED (Phase 4) | DEFERRED (Phase 5) |
| `.ctp` `TsaAnchorSummary` surface readable | YES | TODO | TODO |

The Python and WASM verifier ports for in-chain RFC 3161 validation
require ASN.1 / CMS libraries (`asn1crypto+oscrypto` for Python,
`rasn+rasn-cms` for Rust). They are tracked as v0.2.10 follow-up.

## CLI exit codes (v0.2.9)

`carvetrace verify <file>` returns :

| Exit | Meaning |
|---|---|
| 0 | VERIFIED — attestation OK + all TSA anchors valid |
| 1 | VERIFIED with warnings (no TSA anchors in the artefact) |
| 2 | FAILED — attestation or TSA anchor verification failed |
| 3 | Input error (file not found, parse failure, no public key supplied / discoverable) |

Pre-v0.2.9 the "no public key found" path returned 1, conflating
"warning" with "input error". Operator scripts that distinguished
`1` from `2` got the wrong signal in that case ; v0.2.9 fixes this.

## See also

- `evidence-report-guide.md` — how anchors land in signed reports
- `reconcile-guide.md` — `--tsa-anchors-dir` flag
- BouncyCastle RFC 3161 docs : `org.bouncycastle.tsp` package
- RFC 3161 itself : <https://www.rfc-editor.org/rfc/rfc3161>
