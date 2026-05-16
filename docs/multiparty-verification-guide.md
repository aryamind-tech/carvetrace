# Multi-party signature verification (v0.2.6 — CARVETRACE.MULTIPARTY.VERIFY.WIRE)

Closes RECON_TAMPER_PROTECTIONS scenario 10 : a strip / replace of a
co-signer's signature after the event was written.

## Background

`MultiPartyProducerInvoker` (in `carvetrace-sdk-java-pro`) enforces that
all declared co-signers are present at write time. Its companion
`MultiPartySignatureVerifier` (in `carvetrace-verify`) re-verifies each
signature against its claimed signer fingerprint. Until v0.2.6 the
verifier had no production caller — the v0.2.4 `ChainIntegrityChecker`
walked the chain via `ChainVerifier` (hash cascade only) but did not
re-derive multi-party signatures.

v0.2.6 closes the gap by wiring `MultiPartySignatureVerifier` into the
checker.

## How it works

The checker accepts an optional resolver :

```java
Function<byte[], PublicKey> resolver = fingerprint -> /* lookup */;
new ChainIntegrityChecker(eventsSupplier, meterRegistry, publisher, resolver);
```

The autoconfig wires the resolver from an application-supplied bean
qualified `carveTraceMultiPartyKeyResolver`. When the bean is absent,
multi-party verification is silently skipped — the v0.2.4 surface
behavior is preserved.

For each event whose `multiPartyMode != NONE`, the checker calls :

```java
MultiPartySignatureVerifier.verify(event, resolver)
```

Failures transition the overall `IntegrityCheckResult.outcome` to
`FAIL`, attach a `multiPartyFailureReason`, increment the
`carvetrace_chain_multiparty_check_total{outcome="invalid"}` counter,
and publish a `ChainIntegrityDivergenceEvent` carrying the same result.

## Configuration

```java
@Bean(name = "carveTraceMultiPartyKeyResolver")
public Function<byte[], PublicKey> multiPartyKeyResolver() {
    Map<String, PublicKey> byFingerprint = loadTrustedCoSignerKeys();
    return fp -> byFingerprint.get(HexFormat.of().formatHex(fp));
}
```

The resolver returns `null` for unknown fingerprints — the verifier
reports those as "no public key registered for signer fingerprint at
index N" failures.

## Limits

* **Resolver scope.** The resolver MUST cover every fingerprint that
  appears in `producerKeyFingerprint` or `additionalSigners` across the
  events being checked. Missing keys are reported as failures, NOT
  silent passes.
* **.ctp verifier wiring deferred.** v0.2.6 only wires the live-chain
  self-verify path. The .ctp witness-proof verifiers (Java, Python,
  WASM) do not currently re-walk per-event multi-party signatures — that
  is a v0.2.10+ port. For now, a .ctp export of a tampered multi-party
  event will not be caught at .ctp verification time ; the producer's
  self-verify pass IS the detection mechanism in v0.2.6.
* **Cross-impl fixtures deferred.** The 6-fixture cross-impl harness
  (Phase 7 of the work order) is not yet in the v0.2.6 ship.

## Metrics

- `carvetrace_chain_multiparty_check_total{outcome="valid"}` — Counter
- `carvetrace_chain_multiparty_check_total{outcome="invalid"}` — Counter

## Operator response

If `carvetrace_chain_multiparty_check_total{outcome="invalid"} > 0` :

1. Inspect the most recent `ChainIntegrityDivergenceEvent` — the
   `result.multiPartyFailureReason` carries the human-readable cause.
2. The seq of the offending event is in `result.firstDivergenceSeq`
   (when the chain cascade also fails) ; otherwise check the application
   log for the `CHAIN MULTI-PARTY DIVERGENCE` line which carries the seq.
3. Decide whether to revoke the affected co-signer's key. v0.2.6 does
   NOT auto-revoke ; it surfaces the signal.
