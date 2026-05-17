# SHIP — CARVETRACE.ARTICLE_12_2A.OPERATOR_IDENTIFICATION

Verdict : **SHIP READY** — proto extension + verify-side privacy guardrail + audit + SDK builder + Spring Security auto-resolver + CLI audit + 35 new tests. UI / `@CarveOperatorScope` AOP / session emission CLIs deferred (documented).

Generated 2026-05-17.

## What shipped

| Component | Module | Tests |
|---|---|---|
| `OperatorIdentity` + `OperatorType` + `OperatorHandover` proto (additive on AiSessionStarted/Ended, Decision 1.A) | `carvetrace-protocol/src/main/proto/ai_event.proto` | +3 (roundtrip + enum stability) |
| `OperatorPseudonymizer` (HMAC-SHA-256, clear-text refusal, env-var-only salt) | `carvetrace-verify/operator/` | +8 |
| `Article122aAudit` (5-item, strict + permissive modes) | `carvetrace-verify/operator/` | +9 |
| `OperatorIdentityBuilder` (fluent, auto-pseudonymizes the identifier) | `carvetrace-sdk-java-core/operator/` | +7 |
| `OperatorAutoResolver` interface | `carvetrace-sdk-java-core/operator/` | covered above |
| `SpringSecurityOperatorAutoResolver` + `CarveOperatorAutoConfiguration` + `CarveOperatorProperties` | `carvetrace-sdk-spring-boot-starter/operator/` | +5 |
| `carvetrace operator-audit` CLI subcommand | `carvetrace-cli/aiact/OperatorAuditCommand` | +3 |
| Documentation `article-12-2a-operator-identification.md` | `carvetrace/docs/` | n/a |

## Test counts

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-protocol` | 202 | 205 | **+3** |
| `carvetrace-verify` | 333 | 350 | **+17** |
| `carvetrace-sdk-java-core` | (n/a baseline) | +7 | **+7** |
| `carvetrace-sdk-spring-boot-starter` | 101 | 106 | **+5** |
| `carvetrace-cli` | 309 | 312 | **+3** |
| **TOTAL** | | | **+35** |

## Done When verdict per Done-When list

- ✅ `OperatorIdentity` proto + extension of `AiSessionStarted` / `AiSessionEnded` (Decision 1.A)
- ✅ `OperatorType` enum with stable ordinals (UNSPECIFIED, HUMAN_INDIVIDUAL, DEPARTMENT, AUTOMATED_SYSTEM, EXTERNAL_AUDITOR)
- ✅ `OperatorHandover` message + repeated field on `AiSessionEnded`
- ✅ SDK auto-resolve from Spring Security (`SpringSecurityOperatorAutoResolver`)
- 🗎 Annotation `@CarveOperatorScope` — DEFERRED (Spring AOP wiring is follow-up)
- 🗎 CLI session emission commands (`session start`, `session end`, `session handover`) — DEFERRED
- ✅ CLI audit command (`carvetrace operator-audit`)
- ✅ Pseudonymization enforced by default (HMAC-SHA-256, env-var salt, clear-text refusal in audit)
- ✅ Documentation `article-12-2a-operator-identification.md`
- ✅ Tests green : +35 across 5 modules
- ✅ Ship report

## Honest deferrals (NOT silent)

The privacy-critical surface + the Article 12.2(a) obligation audit
are shipped. The deferred surfaces are operator ergonomics +
supplement integration :

1. **`@CarveOperatorScope` annotation** — Spring AOP advisor that
   auto-attaches the current operator (resolved via
   `OperatorAutoResolver`) to events emitted from annotated methods.
   The `OperatorAutoResolver` interface is shipped ; the AOP weaving
   is straightforward follow-up (mirrors the existing
   `CarveProducer` / `CarveOversight` annotation patterns in
   `carvetrace-sdk-java-core/annotations/`).

2. **CLI session emission commands** — `carvetrace session start`,
   `session end`, `session handover`. Same emission pattern as
   `model-register` / `bias-attest` / `dataset-reference`. The audit
   command + the SDK builder cover the compliance-critical surfaces
   today.

3. **CLI `operator query`** — chain walker that filters by
   `operator_pseudonym`. Requires a session-indexed event store ; the
   index work is a separate prompt.

4. **Annex IV supplement `OperatorActivityStatistics` typed section**
   — adds "sessions with identified operator : X / Y (Z%)" + "top
   operators by activity" + per-OperatorType breakdown to the
   supplement. The supplement infrastructure is shipped ; this is
   one proto extension + one accumulator + one renderer line.

5. **UI Sessions page + Settings → Operator Identity** — same
   context as previous prompts ; frontend work happens in a separate
   context.

The cryptographic guarantee (pseudonymization enforced, clear-text
refused) + the Article 12.2(a) obligation audit (the compliance
officer surface) + the Spring Security auto-resolver (the operator's
day-one wiring) are shipped today. The follow-up work is operator
ergonomics with no new privacy invariants.

## Coverage Article 12.2(a)

- ✅ Period of use captured — `started_hlc` + `ended_hlc` audit item `PERIOD_OF_USE`
- ✅ Operator identified (Article 12.2(a) implicit + Article 16 + 26) — `OperatorIdentity` on `AiSessionStarted`, audit item `OPERATOR_PRESENT`
- ✅ Privacy-by-design — pseudonymization enforced by default, clear-text refused by audit item `OPERATOR_PSEUDONYMIZED`
- ✅ Operator type discriminated (HUMAN / DEPARTMENT / AUTOMATED / EXTERNAL_AUDITOR) — audit item `OPERATOR_TYPE_DECLARED`
- ✅ Operator handover chain (shift change / escalation / delegation) — `OperatorHandover` repeated on `AiSessionEnded`, audit item `HANDOVERS_CONSISTENT`
- ✅ Spring Security auto-resolution wiring — `SpringSecurityOperatorAutoResolver` + auto-config
- 🟡 Annex IV supplement `OperatorActivityStatistics` — follow-up
- 🟡 UI Sessions page — follow-up

## Repository state

- `carvetrace-protocol` — main, ahead with operator proto + 3 tests
- `carvetrace-verify` — main, ahead with operator/ package + 17 tests
- `carvetrace-sdk-java-core` — main, ahead with operator/ package + 7 tests
- `carvetrace-sdk-spring-boot-starter` — main, ahead with operator/ autoconfig + 5 tests + spring-security-core optional dep
- `carvetrace-cli` — main, ahead with operator-audit subcommand + 3 tests
- `carvetrace` (docs) — main, ahead with article-12-2a-operator-identification.md + this ship report

Generated with Claude Code
