# Tamper-Report Guide — `carvetrace tamper-report` + signed alerts

USER.REPORT.UPGRADE.V2 Phase 3 introduces a distinct artefact family
alongside the existing periodic + spotlight reports : the **signed
TamperReport**. This document explains what it is, how it differs from
the periodic CanonicalReport, how to produce one, and how an external
verifier (operator, regulator, customer) checks it.

## What a TamperReport is

A `TamperReport` is a cryptographic incident notice. It says :

> "At HLC X, on producer P shard S, we walked our local chain. The walk
> surfaced a divergence at sequence N : the event at that position links
> to an unexpected parent hash. Here is what we expected, what we found,
> the time window during which this could have occurred (bracketed by
> RFC 3161 TSA anchors), and a producer-signed attestation that proves
> this alert came from P and has not been edited since signing."

The key property is **authenticity**. Before v0.1.2, integrity divergence
was a Spring `ApplicationEvent` in clear — anyone could forge such an
alert by sending an HTTP request to a downstream sink. Now the alert
is a proto-binary file signed with the producer's ECDSA P-256 key. An
attacker without the producer key cannot forge a signed alert ; a key
holder who *does* forge one is signing under their own identity, which
the verifier surfaces.

## Distinction from CanonicalReport

| Aspect | CanonicalReport | TamperReport |
|---|---|---|
| Purpose | "chain looked like this for this period, here's the evidence" | "we detected tampering at this specific point" |
| When emitted | On operator request (`carvetrace report`) or scheduler | Reactively when integrity check fails OR on operator request (`carvetrace tamper-report`) |
| Verdict | VERIFIED / PASSED_WITH_GAPS / TAMPERING_DETECTED | always indicates a specific TamperType |
| Output | HTML / PDF / MD / JSON (4 renderers) | proto-binary `.tamp` today ; renderers TODO follow-up |
| Verifier | `AttestationVerifier` + `RangeCompletenessVerifier` | `TamperReportVerifier` |
| Signature | Over `SHA-256(deterministic_proto(report))` `‖ chain_root ‖ generated_at_hlc` | Over `SHA-256(deterministic_proto(report \ attestation))` `‖ actual_parent_hash ‖ generated_at_hlc` |

Both share the `Attestation` proto type so a single signing pipeline
covers both families.

## TamperType enum

| Variant | When emitted |
|---|---|
| `TAMPER_CHAIN_LINK_BROKEN` | An event's `parent_hash` doesn't equal the previous event's hash |
| `TAMPER_SIGNATURE_INVALID` | An event's producer signature fails ECDSA verification |
| `TAMPER_TSA_ANCHOR_INVALID` | A `.tsaa` anchor's RFC 3161 token fails validation |
| `TAMPER_MULTI_PARTY_THRESHOLD` | A multi-party event's threshold of valid signatures is not met |
| `TAMPER_HLC_REGRESSION` | An event's HLC is less than its predecessor's |
| `TAMPER_INTENDED_AFTER_MISSING` | An `intended_after` reference points at an event not in the chain |

v0.1.2 ships detection logic for `TAMPER_CHAIN_LINK_BROKEN` in
`carvetrace report` + the standalone `carvetrace tamper-report` CLI.
The other variants are surfaced by `ChainIntegrityChecker` in the
Spring SDK, where the `CarveTamperReportEmitter` bean writes them.

## Producing a TamperReport

### Operator path — CLI

```bash
carvetrace tamper-report \
  --carve-data /var/lib/carvetrace/payments \
  --producer-id acme-payments \
  --producer-display-name "Acme Payments" \
  --shard-id 0 \
  --signing-key /etc/carvetrace/keys/producer.pem \
  --output /tmp/incident.tamp \
  --tsa-anchors-dir /var/lib/carvetrace/tsa-anchors
```

Exit codes :
- `0` — divergence detected, signed `.tamp` written
- `1` — chain clean, no report needed
- `3` — input error

### Automatic path — `carvetrace report` auto-emit

When `carvetrace report` detects a chain-link break during its RocksDB
walk, it writes a sibling `.tamp` file (same basename as the main
report, `.tamp` extension) AND flips the main report's verdict to
`TAMPERING_DETECTED`. Operators get both artefacts from a single
invocation.

### Reactive path — Spring auto-emitter

```yaml
carvetrace:
  integrity:
    tamper-reports:
      enabled: true
      dir: /var/lib/carvetrace/tamper-reports
      signing-key-path: /etc/carvetrace/keys/producer.pem
      producer-id: acme-payments
      producer-display-name: "Acme Payments"
      producer-shard-id: 0
      carve-data-source: postgres-prod
```

`CarveTamperReportEmitter` listens on `ChainIntegrityDivergenceEvent`
and writes one signed `.tamp` per FAIL outcome. Additive — existing
listeners (alerting, circuit breakers) keep firing too.

## TSA-derived temporal window

`detection_window_utc` is computed by `TamperWindowCalculator` :

1. Load all available `TsaAnchor` entries (from `--tsa-anchors-dir`,
   or in-memory via `TsaAnchorService.readAll()` in the Spring bean).
2. Find the most recent anchor strictly before `divergenceHlc` → `pre`
3. Find the oldest anchor strictly after `divergenceHlc` → `post`
4. Format :
   - both present : `"between <pre.utc> and <post.utc>"`
   - only pre : `"after <pre.utc>"`
   - only post : `"before <post.utc>"`
   - neither : `"unknown (no TSA anchors configured)"`

The cryptographic guarantee : the tamper occurred within the bracket
because the chain head was independently witnessed (RFC 3161 timestamps)
at both endpoints, so any chain mutation between them is provable to
have happened *during* that window.

## Verifying a TamperReport

### Programmatic

```java
byte[] bytes = Files.readAllBytes(Path.of("/tmp/incident.tamp"));
TamperReport report = TamperReport.parseFrom(bytes);
PublicKey producerKey = PemKeyLoader.loadPublic(producerPemPath);
TamperReportVerifier.Result res = TamperReportVerifier.verify(report, producerKey);
if (res.ok()) {
    // alert is authentic — escalate per policy
} else {
    // res.reason() ∈ {ATTESTATION_MISSING, FINGERPRINT_MISMATCH,
    //                 CANONICAL_HASH_MISMATCH, SIGNATURE_INVALID, ...}
}
```

### Verdict reasons

| Reason | Meaning |
|---|---|
| `VERIFIED` | All four checks passed |
| `SCHEMA_VERSION_UNKNOWN` | Newer schema than this verifier knows |
| `ATTESTATION_MISSING` | Report carries no attestation — refusing to trust an unsigned alert |
| `FINGERPRINT_MISMATCH` | Supplied public key doesn't match the attestation's declared producer fingerprint |
| `CANONICAL_HASH_MISMATCH` | Report was modified after signing |
| `SIGNATURE_INVALID` | ECDSA signature fails under the supplied public key |
| `SIGNATURE_FAILURE` | Cryptographic backend raised an exception |

## What it does NOT prove

A successfully-verified TamperReport proves authenticity (it came from
the named producer and has not been edited). It does NOT prove the
underlying detection was correct — the producer could be running a
buggy checker that flags false positives, or a malicious checker that
flags fabricated incidents. The threat model :

- **An external attacker** (no producer key) cannot forge TamperReports —
  `ATTESTATION_MISSING` or `SIGNATURE_INVALID`.
- **The producer key holder** can forge a TamperReport that points at
  any sequence with any reason — but the alert is signed under their
  own identity, so the regulator who receives it knows who attested
  to what. This is the same property as RFC 3161 timestamp tokens.

For cross-checks against producer-internal bugs / malicious checkers,
operators use external anchor publishing (cf. `what-carvetrace-proves.md`
scenario 5).

## See also

- `evidence-report-guide.md` — periodic + spotlight reports
- `what-carvetrace-proves.md` — threat-detection matrix
- `tsa-anchoring-guide.md` — `.tsaa` file format + scheduler
