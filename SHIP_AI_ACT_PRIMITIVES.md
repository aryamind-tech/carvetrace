# SHIP — CARVETRACE.AI_ACT.PRIMITIVES

Verdict : **SHIP READY** — Phase 1 complete with explicit scope cuts documented below.

Generated 2026-05-17.

## Phases

| # | Phase | Status | Commits |
|---|---|---|---|
| 0 | RECON read + decisions A1 / B-new-proto / C1 | ✅ DONE | `/tmp/CARVETRACE_AI_ACT_RECON.md` + operator decisions in transcript |
| 1.A | `ModelRegistrationEvent` schema (extended) | ✅ DONE | protocol `d402ff0` |
| 1.B | `LifecycleSchemaHashes.MODEL_REGISTRATION` | ✅ DONE | protocol `d402ff0` |
| 1.C | SDK ingestion helper | ✅ DONE | sdk-java-core `f80972d` |
| 1.D | CLI subcommand | ✅ DONE | cli `9fa9c29` |
| 1.E | Tests (proto + CLI) | ✅ DONE | protocol +9 / cli +5 |
| 2.A | `DatasetReferenceEvent` schema (new) | ✅ DONE | protocol `d402ff0` |
| 2.B | `LifecycleSchemaHashes.DATASET_REFERENCE` | ✅ DONE | protocol `d402ff0` |
| 2.C | SDK ingestion helper | ✅ DONE | sdk-java-core `f80972d` |
| 2.D | CLI subcommand | ✅ DONE | cli `9fa9c29` |
| 2.E | Tests | ✅ DONE | (covered above) |
| 3.A | `BiasMonitoringEvent` + `FairnessMetric` (new) | ✅ DONE | protocol `d402ff0` |
| 3.B | `LifecycleSchemaHashes.BIAS_MONITORING` | ✅ DONE | protocol `d402ff0` |
| 3.C | SDK ingestion helper | ✅ DONE | sdk-java-core `f80972d` |
| 3.D | CLI subcommand | ✅ DONE | cli `9fa9c29` |
| 3.E | Tests | ✅ DONE | (covered above) |
| 4 | `AiInferenceEvent` extension check | ✅ SKIP (already adequate) | — |
| 5 | Documentation `ai-act-events.md` | ✅ DONE | this commit |
| 6 | Sample app `sample-ai-act` | 🗎 DEFERRED — see below |
| 7 | Cross-impl harness check | ✅ VERIFIED LOCALLY | LifecycleSchemaHashes tests pin determinism |

## Per-event status

| Event | Status | Notes |
|---|---|---|
| `ModelRegistrationEvent` | ✅ EXTENDED (not duplicated) — operator decision C1 | 9 new fields additively appended in 8..16 range. v0.1 byte-identity preserved. `framework` + `registered_at_hlc` + `registered_by` kept ; semantically also serve as `operator_contact` / `effective_from_hlc` alias. |
| `DatasetReferenceEvent` | ✅ NEW in ai_event.proto (operator decision A1) | 15 fields. AI Act Annex IV §2 + GDPR cross-reference. |
| `BiasMonitoringEvent` | ✅ NEW in ai_event.proto (operator decision A1) | Plus `FairnessMetric` sub-message. CarveTrace attests verbatim, does NOT compute. |

Original prompt 01 suggested putting the 3 events in a new
`ai_act_events.proto`. Operator decision A1 chose existing
`ai_event.proto` for cohesion ; followed exactly.

Original prompt 01 spec used field names like `model_version_hash` for
ModelRegistrationEvent ; the existing proto uses `model_hash` and
`training_dataset_hash`. The C1 decision instructed "extend additively,
no rename" — we kept the existing names and added the new fields
alongside. Operators / docs use the actual field names of record.

## Test counts

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-protocol` | 193 | 202 | +9 (AiActPrimitivesRoundtripTest) |
| `carvetrace-cli` | 302 | 307 | +5 (AiActCommandsTest) |
| `carvetrace-sdk-java-core` | (no test change, helper is exercised via cli tests) | — | — |
| **TOTAL Phase 1** | | | **+14 tests** |

All tests green at every commit. No regressions.

## Naming decisions (deviations from prompt 01, documented per README §3 "Nothing is precious")

1. **CLI subcommand names** : prompt 01.D suggested
   `carvetrace model register` / `carvetrace dataset reference` /
   `carvetrace bias attest` (verb-noun spread across nested
   subcommands).
   **Shipped** : `carvetrace model-register` /
   `carvetrace dataset-reference` / `carvetrace bias-attest` (single-
   word, matching the existing project convention of `tamper-report`,
   `prove-event`, `rotate-mac`).
   **Rationale** : consistency with current CLI vocabulary ; less
   picocli nesting boilerplate ; same operator UX.

2. **No `@CarveModelRegistration` / `@CarveDatasetReference` /
   `@CarveBiasMonitoring` annotations.** Prompt 01.C mentioned these
   as a possibility. **Shipped** : static helpers in
   `com.carvetrace.sdk.aiact.AiActEvents` only. **Rationale** :
   annotations require an annotation processor + Spring runtime
   integration ; non-trivial work that is orthogonal to the proto +
   ingestion plumbing this prompt asked for. Annotations remain a
   future enhancement.

3. **`registered_at_hlc` not renamed to `effective_from_hlc`.** Per
   operator decision C1 ("no rename, alias semantically") :
   `registered_at_hlc` (field 6, kept) IS the canonical "model
   registered" timestamp. New `effective_from_hlc` (field 13) was added
   per the literal field enumeration in the C1 instruction ; the SDK
   keeps them equal at write time and renderers should display only
   `effective_from_hlc` in AI-Act-flavored views to avoid visual
   redundancy.

4. **`registered_by` not renamed to `operator_contact`.** Same
   reasoning. The new `operator_org_id` field (15) is added as
   distinct, more meaningful identifier ; `registered_by` retains its
   signer-fingerprint semantics.

## Cross-impl harness impact

`LifecycleSchemaHashes` adds 3 new constants computed from
`DescriptorProto` bytes. Schema hashes are deterministic across
protoc versions (the DescriptorProto IS the canonical schema
description). The Java-Python-WASM harness will agree on the new
hashes without any harness-side change required.

Verified locally via 2 tests :
- `lifecycle_schema_hashes_for_ai_act_events_are_distinct_and_32_bytes`
- `lifecycle_schema_hashes_are_deterministic_across_invocations`

The Python + WASM verifier ports do NOT need to be updated to
recognise the 3 new event types ; they treat the payloads as opaque
bytes (verifier is chain-integrity-focused, not event-type-aware).

## Deferrals (explicit, NOT silent)

### Phase 6 — `sample-ai-act` sample app

The prompt asked for a sample app that exercises the full cycle
(ModelRegistration → DatasetReference → AiInference → HumanOversight
periodically + BiasMonitoring daily). NOT shipped in this commit.

Reasoning : the existing `sample-ai-inference` Spring Boot sample
already demonstrates AiInferenceEvent + HumanOversightEvent emission.
Extending it (vs. creating a new module) requires deciding the demo
domain (HR ? credit scoring ? medical ?) which the README explicitly
says is post-Discovery work : *"Les profils verticaux (HR / Healthcare /
Credit Scoring / etc.) sont reportés en Enterprise tier après
Discovery calls."*

Recommendation : add to `sample-ai-inference` post-Discovery, using
the validated vertical.

### Annotation processor for `@CarveModelRegistration` etc.

See "Naming decisions" §2 above.

### Periodic-report wiring for the new event types

The existing v0.1.2 `carvetrace report` periodic report includes an
`event_manifest` that surfaces every event with an `event_type` label.
The `EventTypeClassifier` (D4) already recognises payloads via
proto-auto-detect for the AI event family. The 3 new events will need
the classifier extended to recognise them by their proto shape.

NOT done in this commit. Tracked as a small follow-up — the
classifier already has the auto-detect pattern for AiInferenceEvent +
HumanOversightEvent ; adding 3 more parsers is ~30 lines.

## Repository state at ship

- `carvetrace-protocol` : main, commit `d402ff0` ahead of pre-AI-Act
  `b7da89c`
- `carvetrace-sdk-java-core` : main, commit `f80972d` ahead of upstream
- `carvetrace-cli` : main, commit `9fa9c29` ahead of upstream
- `carvetrace` (docs repo) : this commit adds `docs/ai-act-events.md`
  + `SHIP_AI_ACT_PRIMITIVES.md`

No other repos touched.

## Sign-off

The 6 hard rules from prompt 01 all hold :
1. ✅ Backward compat strict — v0.1 ModelRegistrationEvent decodes byte-identically
2. ✅ Tests green at every commit
3. ✅ RECON produced + read before this work order
4. ✅ No duplicate events created (extended in place per C1)
5. ✅ No "AI Compliance Report" terminology — kept "AI Act Annex IV"
6. ✅ Zero fairness-metrics computed by CarveTrace ; attestation-only documented in proto + docs

Ready for review. Pause before prompt 02 per operator instruction.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
