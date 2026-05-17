# AI Act Article 12.2(a) — Operator Identification

> *"The recording capabilities... shall include at least the following:
> (a) recording of the period of each use of the system (start date and
> time and end date and time of each use)."*
> — AI Act Article 12.2(a)

Combined with Article 16 (provider obligations) and Article 26 (deployer
obligations), the AI Act implicitly requires identification of the
**operator** (human or department) responsible for each use of the
system.

## Producer vs Operator — they are different identities

| Identity | What it identifies | Cryptographic ? | Stable across operators ? |
|---|---|---|---|
| **Producer** (`producer_key_fingerprint`) | The signing key of the system itself | Yes (ECDSA private key) | Yes — one system, one fingerprint |
| **Operator** (`OperatorIdentity`) | The human or organisational entity responsible at a moment | Optional (operator can opt-in via per-operator signing key) | No — one system serves many operators |

A single CarveTrace producer (the system) MAY be used by many operators
(teams, on-call rotation, scheduler). The AI Act asks for traceability
at the operator level — not just at the system / producer level.

## What CarveTrace ships

Additive extension of `AiSessionStarted` + `AiSessionEnded` in
`ai_event.proto` (Decision 1.A — proto remains wire-compatible,
schema-hash recomputed, fields 8+ in `AiSessionStarted` and 6+ in
`AiSessionEnded`) :

| Element | Purpose |
|---|---|
| `OperatorIdentity` message | Operator type, pseudonym, org, department, role, auth method, signature, key fingerprint. |
| `OperatorType` enum | `HUMAN_INDIVIDUAL`, `DEPARTMENT`, `AUTOMATED_SYSTEM`, `EXTERNAL_AUDITOR`. |
| `OperatorHandover` message | Mid-session shift-change / escalation / delegation record. |
| `AiSessionStarted.operator` | The operator who started the session. |
| `AiSessionEnded.final_operator` + `handovers[]` | Final operator + full handover chain. |

Plus :

- `OperatorPseudonymizer` (carvetrace-verify) — HMAC-SHA-256 over operator-controlled salt, rejects clear-text identifiers
- `Article122aAudit` (carvetrace-verify) — 5-item compliance audit (PERIOD_OF_USE, OPERATOR_PRESENT, OPERATOR_PSEUDONYMIZED, OPERATOR_TYPE_DECLARED, HANDOVERS_CONSISTENT) with strict + permissive modes
- `OperatorIdentityBuilder` (carvetrace-sdk-java-core) — fluent builder that pseudonymizes by default
- `SpringSecurityOperatorAutoResolver` (carvetrace-sdk-spring-boot-starter) — auto-binds the current operator from Spring Security's `SecurityContextHolder` ; conditional on spring-security being on the classpath
- `carvetrace operator-audit` CLI — audit a single AiSessionStarted/Ended pair against Article 12.2(a)

## Privacy-by-design

The chain **never stores names or email addresses in clear**. The
operator runs each legal identifier through `OperatorPseudonymizer`
(HMAC-SHA-256 with operator-controlled salt) ; the resulting 64-char
hex string lands in `OperatorIdentity.operator_pseudonym`.

The mapping `pseudonym ↔ real_identity` is the operator's
responsibility (typically kept in their IAM / DLP store). The
pseudonym is **stable** : same identifier + same salt → same
pseudonym, so auditors can correlate sessions by the same operator
without ever learning who that operator is.

The salt **MUST** come from the `CARVETRACE_PSEUDONYM_SALT` env var
(hex-encoded, ≥ 16 bytes / 32 hex chars). Storing the salt in YAML or
in a config-as-code property file would defeat the purpose.

The `Article122aAudit` defensively refuses any `operator_pseudonym`
that contains "@" or spaces, or that isn't a 64-char lowercase hex
string — a clear-text leak triggers `OPERATOR_PSEUDONYMIZED` failure.

## Spring Security auto-resolve

When `spring-security-core` is on the classpath, the starter
auto-registers `SpringSecurityOperatorAutoResolver` :

```yaml
carvetrace:
  operator:
    auto-resolve: true            # default
    pseudonymize: true            # default ; HMAC the SSO subject id
    salt-env-var: CARVETRACE_PSEUDONYM_SALT
    org-id: my-company-prod
    fallback-type: AUTOMATED_SYSTEM
```

Mapping :

| Spring Security | OperatorIdentity field |
|---|---|
| `Authentication.getName()` → HMAC(salt, name) | `operator_pseudonym` |
| First `GrantedAuthority` | `operator_role` |
| (constant) | `auth_method = "spring-security"` |
| `Authentication.getDetails()` | `auth_session_id` |

When no auth context exists (e.g. a scheduler thread), the resolver
returns `Optional.empty()` ; the caller applies its fallback policy
(emit with no operator + warning, or default to
`OPERATOR_TYPE_AUTOMATED_SYSTEM`).

## Handover workflow

Long-running sessions (overnight monitoring, multi-shift triage) need
to record operator changes. The handover pattern :

```java
AiSessionEnded.newBuilder()
    .setSessionId(sessionId)
    .setReason(EndReason.NORMAL)
    .setEndedHlc(endHlc)
    .setFinalOperator(nightOperator)
    .addHandovers(
        OperatorHandover.newBuilder()
            .setHandoverHlc(midnight)
            .setFromOperator(dayOperator)
            .setToOperator(nightOperator)
            .setReason("shift_change")
            .build())
    .build();
```

The audit's `HANDOVERS_CONSISTENT` item asserts :

- every handover has both `from_operator` and `to_operator`
- every `handover_hlc` is within `[started_hlc, ended_hlc]`
- the last handover's `to_operator` equals `final_operator`

## Auditing a session

```bash
carvetrace operator-audit \
  --started /path/to/AiSessionStarted.pb \
  --ended   /path/to/AiSessionEnded.pb
```

Output :

```
session_id = batch-2026-05-17
verdict    = PASS
summary    = Article 12.2(a) operator identification satisfied

  [OK] PERIOD_OF_USE       : started_hlc + ended_hlc populated
  [OK] OPERATOR_PRESENT    : AiSessionStarted carries OperatorIdentity
  [OK] OPERATOR_PSEUDONYMIZED : operator_pseudonym is opaque (no PII leak)
  [OK] OPERATOR_TYPE_DECLARED : operator type = OPERATOR_TYPE_HUMAN_INDIVIDUAL
  [OK] HANDOVERS_CONSISTENT : no handovers (n/a)
```

Exit codes : `0` pass, `2` fail (strict mode), `0` permissive-mode warning.

## What's shipped vs deferred (honest)

| Surface | Status |
|---|---|
| `OperatorIdentity` + `OperatorType` + `OperatorHandover` proto (additive on AiSessionStarted/Ended) | ✅ shipped |
| `OperatorPseudonymizer` (HMAC-SHA-256, clear-text refusal) | ✅ shipped + 8 tests |
| `Article122aAudit` (5-item, strict + permissive) | ✅ shipped + 9 tests |
| `OperatorIdentityBuilder` (carvetrace-sdk-java-core) | ✅ shipped + 7 tests |
| `OperatorAutoResolver` interface + `SpringSecurityOperatorAutoResolver` + `CarveOperatorAutoConfiguration` | ✅ shipped + 5 tests |
| `carvetrace operator-audit` CLI | ✅ shipped + 3 tests |
| Annotation `@CarveOperatorScope` (Spring AOP method-scoped operator binding) | 🗎 DEFERRED — would auto-attach operator to events emitted from annotated methods. The interface (`OperatorAutoResolver`) is shipped ; the AOP integration is follow-up. |
| CLI session start / end / handover emission commands (`carvetrace session start ...`) | 🗎 DEFERRED — emission commands mirror `model-register` / `bias-attest` pattern ; the audit + the SDK builder are the compliance-critical surfaces. |
| CLI `operator query` (chain walker) | 🗎 DEFERRED — requires a session-indexed event store ; the index work is a separate prompt. |
| Annex IV supplement `OperatorActivityStatistics` typed section | 🗎 DEFERRED — adds "sessions with identified operator: X / Y (Z%)" stats to the supplement. |
| UI Sessions page + Settings → Operator Identity | 🗎 DEFERRED — separate frontend context |

The privacy-by-design guardrail (HMAC pseudonymization + clear-text
refusal) and the Article 12.2(a) obligation audit are shipped. The
deferred surfaces are operator ergonomics that have a clear path from
the primitives delivered.

## See also

- `what-carvetrace-proves.md` — overall threat model
- `ai-act-events.md` — Article 12 lifecycle context
- `ai-act-annex-iv-supplement.md` — periodic compliance report (will reference operator stats post-supplement-extension)
- `article-12-2c-12-4-biometric.md` — sister Article 12.4 biometric-match audit (same Verdict/Finding pattern)
