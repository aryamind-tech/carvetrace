# AI Act Article 12.2(c) + 12.4 — Biometric Match Events

> *"The logs shall include at least... (c) the reference database against
> which input data has been checked by the system."*
> — AI Act Article 12.2(c)

> *"For high-risk AI systems referred to in point 1(a) of Annex III, the
> logging capabilities shall provide, at least: (a) recording of the
> period of each use; (b) the reference database against which input
> data has been checked; (c) the input data for which the search has led
> to a match; (d) the identification of the natural persons involved in
> the verification of the results."*
> — AI Act Article 12.4

## What CarveTrace ships

One new high-risk lifecycle event type in `ai_event.proto` :

| Element | Purpose |
|---|---|
| `BiometricMatchEvent` | Cryptographic record of one biometric match operation against a reference database — covers Article 12.4 (a) through (d). |
| `MatchCandidate` (repeated) | Per-candidate match scores, ranks, and above-threshold flags. |
| `MatchOutcome` enum | `MATCH_FOUND`, `NO_MATCH`, `AMBIGUOUS`, `ERROR`. |
| `LifecycleSchemaHashes.BIOMETRIC_MATCH` | 32-byte schema hash for cross-impl byte-identity. |

Plus :
- `Article124Audit` (carvetrace-verify/biometric) — checks 6 obligations on each event, returns `Verdict(ok, findings, summary)` for compliance officer review.

## Privacy-by-design — what is NEVER stored

The proto schema **does not carry raw biometric data**. Every reference
to a person or a template is a hash or a pseudonym :

| Field | Type | Why |
|---|---|---|
| `input_template_hash` | 32-byte SHA-256 | The actual face/fingerprint template never enters the chain. |
| `input_subject_pseudonym` | opaque bytes | Pseudonym lookup table lives elsewhere (operator-side, GDPR-controlled). |
| `reference_database_snapshot_hash` | 32-byte SHA-256 | The database itself is referenced by hash, never copied. |
| `candidate_subject_pseudonym` | opaque bytes | Per-candidate pseudonym, never the underlying identity. |

`Article124Audit.PRIVACY_TEMPLATE_HASH_SHAPE` **fails** any event where
`input_template_hash` is not exactly 32 bytes — this is the defensive
gate against an integration accidentally writing a raw template.

## The 6 obligation checks (Article 12.4)

| Item | Checks | Article 12.4 sub-point |
|---|---|---|
| `PERIOD_OF_USE` | `match_session_id` + `match_hlc` populated | (a) period of each use |
| `REFERENCE_DATABASE` | `reference_database_id` + `reference_database_snapshot_hash` populated, hash is 32 bytes | (b) reference database |
| `INPUT_DATA` | `input_template_hash` + `input_modality` + `input_capture_device_id` populated | (c) input data leading to match |
| `HUMAN_OVERSIGHT` | When outcome is `AMBIGUOUS` or `final_decision == REQUIRES_OVERSIGHT`, `decision_referenced_oversight` (32-byte oversight ref) is populated | (d) identification of natural persons verifying results |
| `PRIVACY_TEMPLATE_HASH_SHAPE` | `input_template_hash.length == 32` (rejects raw templates) | privacy-by-design defensive gate |
| `REAL_TIME_PUBLIC_FLAG_DOCUMENTED` | When `real_time_in_public == true`, fails with explicit instruction that the operator must document Article 26 derogation **outside the proto** (the proto is not the place to store the legal authorization) | Article 26 derogation surfacing |

## Emitting a biometric match event

The producer-side SDK helper is a follow-up (see deferrals). Today the
event is built via the generated proto API :

```java
BiometricMatchEvent.newBuilder()
    .setMatchSessionId("airport-gate-A12-2026-05-15T14:23:00")
    .setMatchHlc(System.currentTimeMillis())
    .setMatchPurpose("verification")
    .setModelId("face-matcher-v2")
    .setModelVersion("2.0.0")
    .setModelVersionHash(modelVersionHash)
    .setReferenceDatabaseEventHash(referenceDbEventHash)
    .setReferenceDatabaseId("schengen-watchlist-2026-Q2")
    .setReferenceDatabaseSnapshotHash(snapshotHash)
    .setInputTemplateHash(sha256OfTemplate)   // 32 bytes, never the template itself
    .setInputModality("face")
    .setInputCaptureDeviceId("gate-cam-12")
    .setInputSubjectPseudonym(pseudonymBytes)
    .setOutcome(MatchOutcome.MATCH_OUTCOME_NO_MATCH)
    .setMatchThresholdUsed(0.85)
    .setFinalDecision("NO_MATCH")
    .setLegalBasis("Annex III §1(a)")
    .setOperatorPurpose("border control")
    .setHighRiskBiometric(true)
    .setRealTimeInPublic(false)
    .build();
```

## Auditing for compliance officer

```java
Article124Audit.Verdict v = Article124Audit.audit(event);
if (!v.ok()) {
    log.warn("Article 12.4 violation : {}", v.summary());
    v.findings().stream().filter(f -> !f.ok()).forEach(f ->
        log.warn("  [{}] {}", f.item(), f.message()));
}
```

The verdict is structured (typed `Item` enum, not free-form strings),
so the compliance officer's reporting tooling can group findings by
obligation type.

## What's shipped vs deferred (honest)

| Surface | Status |
|---|---|
| `BiometricMatchEvent` + `MatchCandidate` + `MatchOutcome` proto | ✅ shipped |
| `LifecycleSchemaHashes.BIOMETRIC_MATCH` constant | ✅ shipped |
| `Article124Audit` with 6 typed obligation items | ✅ shipped + 8 tests |
| Round-trip + audit-failure-mode tests | ✅ shipped |
| SDK helper `AiActEvents.writeBiometricMatch(...)` | 🗎 DEFERRED — proto + audit core ready, the producer-side write helper follows the pattern of the existing `AiActEvents` helpers (ModelRegistration / DatasetReference / BiasMonitoring) |
| `carvetrace biometric attest` CLI | 🗎 DEFERRED — emission CLI follow-up (mirrors `model-register` / `dataset-reference` / `bias-attest` pattern) |
| `carvetrace biometric audit <event.proto>` CLI | 🗎 DEFERRED — direct audit invocation CLI, follow-up |
| Annex IV supplement `BiometricMatchStatistics` integration | 🗎 DEFERRED — the supplement schema needs a new typed section for biometric statistics (count of matches / ambiguous / no-matches per reporting period) |
| UI Biometric page + audit dashboard | 🗎 DEFERRED — separate frontend context |

The cryptographic guarantee + the privacy-by-design constraint + the
Article 12.4 obligation audit are shipped — these are the compliance-
critical surfaces. The operator-ergonomics surfaces (emission CLI,
SDK helper, supplement integration) are follow-up wiring with no new
crypto or privacy invariants.

## See also

- `what-carvetrace-proves.md` — overall threat model
- `ai-act-events.md` — Article 12 lifecycle context
- `ai-act-annex-iv-supplement.md` — periodic compliance report (will reference biometric statistics post-supplement-extension)
- `article-12-3-retention.md` — retention applies to BiometricMatchEvent like any other lifecycle event
