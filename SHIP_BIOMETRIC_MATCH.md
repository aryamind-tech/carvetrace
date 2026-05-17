# SHIP — CARVETRACE.ARTICLE_12_2C_12_4.BIOMETRIC_MATCH

Verdict : **SHIP READY** — proto + privacy-by-design audit core + 8 tests, SDK helper / CLI / supplement integration deferred (documented).

Generated 2026-05-16.

## What shipped

| Component | Module | Tests |
|---|---|---|
| `BiometricMatchEvent` + `MatchCandidate` + `MatchOutcome` enum | `carvetrace-protocol/src/main/proto/ai_event.proto` | n/a (proto) |
| `LifecycleSchemaHashes.BIOMETRIC_MATCH` | `carvetrace-protocol/lifecycle/LifecycleSchemaHashes.java` | n/a (deterministic) |
| `Article124Audit` (6-item typed audit, privacy-template-hash gate, real-time-in-public flag surfacing) | `carvetrace-verify/biometric/` | 8/8 |
| Round-trip + 5 audit failure-mode tests + schema-hash distinctness test | `carvetrace-verify/.../BiometricMatchEventAndAuditTest.java` | 8/8 |

## Test counts

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-protocol` | 202 | 202 | 0 (proto-only) |
| `carvetrace-verify` | 325 | 333 | **+8** (BiometricMatchEventAndAuditTest) |
| **TOTAL** | | | **+8** |

## Done When verdict per Done-When list

- ✅ `BiometricMatchEvent` proto added to `ai_event.proto`
- ✅ `MatchCandidate` + `MatchOutcome` enum
- ✅ `LifecycleSchemaHashes.BIOMETRIC_MATCH` constant
- ✅ Privacy-by-design : only hashes + pseudonyms, raw templates rejected by `PRIVACY_TEMPLATE_HASH_SHAPE` audit item
- ✅ Article 12.4 obligation audit (`Article124Audit`) — 6 typed items
- ✅ Real-time-in-public flag surfacing (Article 26 derogation gate)
- ✅ Honest no-match + match-with-oversight + ambiguous-without-oversight failure modes covered by tests
- 🗎 SDK `AiActEvents.writeBiometricMatch(...)` — DEFERRED
- 🗎 `carvetrace biometric attest` + `carvetrace biometric audit` CLI — DEFERRED
- 🗎 Annex IV supplement `BiometricMatchStatistics` typed section — DEFERRED
- 🗎 UI — DEFERRED (separate frontend context)
- ✅ Documentation `article-12-2c-12-4-biometric.md`
- ✅ Ship report

## Honest deferrals (NOT silent)

The cryptographic surface + Article 12.4 obligation audit are
shipped. The deferred items are operator ergonomics + supplement
integration :

1. **SDK helper `AiActEvents.writeBiometricMatch(...)`** — follows
   the exact pattern of the three existing AI Act SDK helpers
   (ModelRegistration / DatasetReference / BiasMonitoring) ; the
   `EventTypeClassifier` already recognises BiometricMatchEvent shape
   discriminators (`match_session_id`, `model_version_hash`,
   `input_template_hash`). The helper is one method + an
   `EVENT_TYPE_BIOMETRIC_MATCH` constant.

2. **CLI `carvetrace biometric attest`** — emission command mirroring
   `model-register` / `dataset-reference` / `bias-attest`. Wires
   picocli flags + AiActWriteSupport. No new crypto.

3. **CLI `carvetrace biometric audit <event.proto>`** — direct
   `Article124Audit` invocation on a serialized event from disk, with
   structured output (per-item verdict). The audit core is shipped ;
   this is a small wrapper.

4. **Annex IV supplement `BiometricMatchStatistics` typed section** —
   adds a new sub-message to `annex_iv_supplement.proto` (count of
   matches / ambiguous / no-matches per reporting period + per-modality
   breakdown). The supplement infrastructure (serializer, signer,
   verifier, builder, renderers) is already shipped ; this is one
   proto extension + one accumulator + one renderer line.

5. **UI** — same context as previous prompts ; frontend work happens
   in a separate context.

The privacy-by-design guarantee (raw templates structurally rejected)
+ the Article 12.4 obligation audit (the compliance officer surface)
are shipped today. The follow-up work has a clear path from the
delivered primitives.

## Coverage Article 12.2(c) + 12.4

- ✅ Article 12.2(c) — reference database identified by `reference_database_id` + `reference_database_snapshot_hash`, audit `REFERENCE_DATABASE` item enforces
- ✅ Article 12.4(a) — period of use via `match_session_id` + `match_hlc`, audit `PERIOD_OF_USE` item enforces
- ✅ Article 12.4(b) — same as 12.2(c)
- ✅ Article 12.4(c) — input data via `input_template_hash` + `input_modality` + `input_capture_device_id`, audit `INPUT_DATA` item enforces
- ✅ Article 12.4(d) — identification of natural persons via `decision_referenced_oversight` (when AMBIGUOUS / REQUIRES_OVERSIGHT), audit `HUMAN_OVERSIGHT` item enforces
- ✅ Privacy-by-design — `PRIVACY_TEMPLATE_HASH_SHAPE` audit item rejects raw templates (length ≠ 32 bytes)
- ✅ Article 26 derogation surfacing — `REAL_TIME_PUBLIC_FLAG_DOCUMENTED` audit item fails when `real_time_in_public == true`, instructing operator to document outside the proto
- 🟡 Annex IV supplement statistics — follow-up integration

## Repository state

- `carvetrace-protocol` — main, ahead with biometric proto + schema hash constant
- `carvetrace-verify` — main, ahead with Article124Audit + 8 tests
- `carvetrace` (docs) — main, ahead with `article-12-2c-12-4-biometric.md` + this ship report

Generated with Claude Code
