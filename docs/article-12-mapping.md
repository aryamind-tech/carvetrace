# EU AI Act — Article 12 + Annex IV framework mapping

This document maps the CarveTrace evidence model to the EU AI Act's
Article 12 logging obligations and Annex IV documentation requirements.
It is the **framework-specific reference** for EU customers who need to
demonstrate Article 12 / Annex IV compliance — equivalent reference docs
for other frameworks live alongside :

- [NIST AI RMF mapping](nist-ai-rmf-mapping.md)
- [ISO/IEC 42001 mapping](iso-42001-mapping.md)

After the v0.4 rebrand, Article 12 / Annex IV are SUPPORTED frameworks
rather than the product's primary framing. The cryptographic primitives,
chain shape, and verification semantics are the same regardless of
which framework a customer is mapping their evidence to.

## Article 12 obligations covered

| Article 12 subsection | CarveTrace event type | Covered by |
|---|---|---|
| 12.1 — automatic recording of logs throughout lifetime | All `CarveEvent` types | Producer chain |
| 12.2(a) — period of each use | `AiSessionStarted` / `AiSessionEnded` | `OperatorSessionAudit` |
| 12.2(b) — reference database (biometric only) | `BiometricMatchEvent.reference_database_event_hash` | `BiometricMatchAudit` |
| 12.2(c) — input data leading to match (biometric only) | `BiometricMatchEvent.input_template_hash` + capture metadata | `BiometricMatchAudit` |
| 12.2(d) — natural persons involved in the verification | `HumanOversightEvent.reviewer_id` + signature | `AiDecisionAuditBuilder` |
| 12.3 — retention period appropriate to the AI system | `RetentionPolicyDeclaration` + `RetentionEnforcement` | Retention subsystem |
| 12.4 — biometric: 4 logging obligations | `BiometricMatchEvent` (all 23 fields) | `BiometricMatchAudit` |

## Annex IV §1 — System description

Covered by : `ModelRegistrationEvent` (model_id, framework, version,
registered_by, applicable_to_domain, registration_status). The
operator-authored narrative sections of Annex IV (system intended
purpose, risk-management methodology, etc.) are NOT produced by
CarveTrace ; CarveTrace produces the **audit-trail SECTION** of Annex IV
that complements operator-authored documentation.

## Annex IV §2 — Data governance

Covered by : `DatasetReferenceEvent` (dataset_id, dataset_hash,
dataset_role, contains_personal_data, anonymization_method, GDPR basis).

## Article 15 — Accuracy + robustness

Covered by : `BiasMonitoringEvent` (per-model fairness metrics +
action_taken). Note CarveTrace ATTESTS the values verbatim ;
CarveTrace does NOT compute fairness metrics — those are the operator's
statistical methodology, kept with the operator for liability isolation.

## FrameworkMapping proto field

At report-generation time, the Article 12 / Annex IV detail is surfaced
inside the report's `framework_mapping` field
(`FrameworkMapping.Article12Mapping`), which carries :

- `subsections_covered` — repeated list of subsection identifiers
  ({@code "12.1", "12.2(a)", ...})
- `events_per_subsection` — per-subsection event count from the
  reporting period

The same shape exists for {@link
com.carvetrace.protocol.proto.report.FrameworkMapping.NistAiRmfMapping}
and {@link
com.carvetrace.protocol.proto.report.FrameworkMapping.Iso42001Mapping}.

## How to consume this in audit deliverables

For an EU regulatory submission, the rendered coverage report's
`framework_mapping.eu_ai_act.subsections_covered` section is the
machine-readable summary of Article 12 coverage. The renderer (HTML / PDF)
also surfaces the same information in a human-readable "Framework Mapping"
section.

The Java audit helpers (`OperatorSessionAudit`, `BiometricMatchAudit`)
retain Article-anchor Javadoc explaining which subsection their checks
satisfy — see the JavaDoc on each class.
