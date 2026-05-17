# AI Act Event Lifecycle — Article 12 + Annex IV

CarveTrace ships **5 event types** that together cover the AI Act
high-risk system traceability requirements (Article 12) and Annex IV
audit-trail expectations. Each event is a CarveEvent payload —
cryptographically chained, producer-signed, anchored in time.

## The 5 events

| Event | Article 12 / Annex IV mapping | When emitted |
|---|---|---|
| `ModelRegistrationEvent` (evidence_ai.proto) | Annex IV §1 (System Description) + §3 (Performance) | Once per model version, at boot or rollout |
| `DatasetReferenceEvent` (ai_event.proto) | Annex IV §2 (Data and Data Governance) | At dataset acquisition or role change |
| `AiInferenceEvent` (ai_event.proto) | Article 12.2(a) (operating logs) | At every inference |
| `HumanOversightEvent` (ai_event.proto) | Article 12.2(d) (human oversight measures) | When a reviewer signs off (APPROVE / OVERRIDE / REJECT) |
| `BiasMonitoringEvent` (ai_event.proto) | Article 15 (Accuracy & Robustness) | Periodically (e.g. per quarter, per release) |

Causal chain (conceptual, not always physically chained) :

```
ModelRegistrationEvent ──┐
                         ├─→  AiInferenceEvent  ──→  HumanOversightEvent
DatasetReferenceEvent  ──┘
                         └─→  BiasMonitoringEvent
```

The Java SDK ships `com.carvetrace.sdk.aiact.AiActEvents` static helpers
that write each event with the right schema_hash and event_type label.
The CLI ships `carvetrace model-register`, `carvetrace dataset-reference`,
and `carvetrace bias-attest` for operator-driven emission.

## Fairness-metrics policy (read this)

**CarveTrace attests. CarveTrace does NOT compute.**

The `BiasMonitoringEvent` carries one or more `FairnessMetric` entries
that the customer computed using their own fairness tooling (fairlearn,
aif360, custom). CarveTrace records the values verbatim, hashes the
full report, signs the chain entry, and anchors it in time. The
statistical methodology and the choice of metric remain entirely the
customer's responsibility.

This split is essential for liability isolation :
- The customer's data scientists / compliance team own the methodology.
- CarveTrace's role is cryptographic seal of what the customer reported,
  with provenance (when, on which model version, computed by which team
  + tool), and a hash pointer to the full report for forensic review.

If a regulator asks *"who computed this metric and how"* — the answer
points at the customer's team via `BiasMonitoringEvent.computed_by_team`
+ `computed_by_tool` + the linked full report.

If a regulator asks *"can you prove this report wasn't altered after
the fact"* — the answer is yes, via the chain signature + the report
hash.

## Schema details

### `ModelRegistrationEvent` (extended for AI Act)

Original v0.1 fields (1-7) + AI Act extension fields (8-16, additive).
Backward-compat preserved : v0.1 registrations decode byte-identically.

| Field | Purpose |
|---|---|
| `model_id` (1) | Stable identifier |
| `model_hash` (2) | SHA-256 of model artefact |
| `framework` (3) | pytorch / tensorflow / onnx / huggingface |
| `version` (4) | Operator semantic version |
| `training_dataset_hash` (5) | SHA-256 of training data |
| `registered_at_hlc` (6) | When registered (also serves as `effective_from_hlc` semantically) |
| `registered_by` (7) | SHA-256 fingerprint of registering signer (also serves as `operator_contact`) |
| **`validation_data_hash` (8)** | SHA-256 of validation set |
| **`fairness_metrics_hash` (9)** | SHA-256 of the operator's fairness report |
| **`performance_metrics_hash` (10)** | SHA-256 of the performance report |
| **`applicable_to_domain` (11)** | AI Act Annex III domain |
| **`registration_status` (12)** | ACTIVE / DEPRECATED / WITHDRAWN |
| **`effective_from_hlc` (13)** | Period start |
| **`effective_until_hlc` (14)** | Period end (0 = still active) |
| **`operator_org_id` (15)** | Org-level deployer ID |
| **`registration_notes` (16)** | Free-text justification |

### `DatasetReferenceEvent` (new)

15 fields covering identity, role, description, privacy classification
(with GDPR Article 6 basis cross-reference), licensing, and lifecycle
bounds. See `ai_event.proto` for the full schema.

Roles : `TRAINING` / `VALIDATION` / `TEST` / `PRODUCTION_INPUT` /
`FINE_TUNING`.

### `BiasMonitoringEvent` + `FairnessMetric` (new)

`BiasMonitoringEvent` carries model identity + monitoring window +
repeated `FairnessMetric` entries + action taken + report hash + report
location. Action enum : `NONE` / `MODEL_RETRAIN` / `MODEL_WITHDRAW` /
`PARAMETER_ADJUST`.

`FairnessMetric` is a single metric : `metric_name`,
`protected_attribute`, `subgroup_a`, `subgroup_b`, `value`, `threshold`,
`within_threshold`.

## Operator usage — CLI examples

### Register a model

```bash
carvetrace model-register \
  --carve-data /var/lib/carvetrace/payments \
  --signing-key /etc/carvetrace/keys/producer.pem \
  --model-id credit-scoring-v3 \
  --version 3.4.1 \
  --version-hash 4f8a... \
  --framework pytorch \
  --training-data-hash a1b2... \
  --validation-data-hash c3d4... \
  --fairness-metrics-hash e5f6... \
  --domain essential_services \
  --status ACTIVE \
  --operator-org-id acme-finance-eu \
  --notes "Risk-Cat-2 model per Annex III §5(b)"
```

### Reference a dataset

```bash
carvetrace dataset-reference \
  --carve-data /var/lib/carvetrace/payments \
  --signing-key /etc/carvetrace/keys/producer.pem \
  --dataset-id eu-credit-2024-q1 \
  --version 2024-03-31 \
  --hash a1b2c3... \
  --role TRAINING \
  --description "Anonymised EU credit applications, 2024 Q1" \
  --record-count 1250000 \
  --format parquet \
  --personal-data \
  --personal-data-categories "demographic, financial" \
  --anonymization-method k-anonymity-5 \
  --gdpr-basis 6\(1\)\(b\)-contract
```

### Attest fairness metrics

`--metrics-file` points at a JSON file the customer produced :

```json
[
  {
    "metric_name": "demographic_parity_difference",
    "protected_attribute": "gender",
    "subgroup_a": "female",
    "subgroup_b": "male",
    "value": 0.034,
    "threshold": 0.05,
    "within_threshold": true
  },
  {
    "metric_name": "equalized_odds_difference",
    "protected_attribute": "age_group",
    "subgroup_a": "18-30",
    "subgroup_b": "60+",
    "value": 0.08,
    "threshold": 0.05,
    "within_threshold": false
  }
]
```

```bash
carvetrace bias-attest \
  --carve-data /var/lib/carvetrace/payments \
  --signing-key /etc/carvetrace/keys/producer.pem \
  --model-id loan-approval-v2 \
  --model-version 2.0.0 \
  --model-version-hash c1d2... \
  --period-from 2024-04-01T00:00:00Z \
  --period-to 2024-04-30T23:59:59Z \
  --metrics-file ./bias-2024-04.json \
  --report-hash d3e4... \
  --report-location s3://acme-compliance/bias-2024-04.pdf \
  --action PARAMETER_ADJUST \
  --action-rationale "Age-group EOD above threshold ; reweight planned" \
  --computed-by-team compliance-eu \
  --computed-by-tool fairlearn-0.9
```

## SDK usage — programmatic

```java
import com.carvetrace.sdk.aiact.AiActEvents;
import com.carvetrace.protocol.evidence_ai.proto.ModelRegistrationEvent;

ProducerContext ctx = ...;  // your existing producer

ModelRegistrationEvent reg = ModelRegistrationEvent.newBuilder()
    .setModelId("credit-scoring-v3")
    .setVersion("3.4.1")
    .setModelHash(ByteString.copyFrom(modelHash))
    .setFramework("pytorch")
    .setApplicableToDomain("essential_services")
    .setRegistrationStatus("ACTIVE")
    .setOperatorOrgId("acme-finance-eu")
    .build();

WriteResult result = AiActEvents.writeModelRegistration(ctx, reg);
EventHash registrationHash = result.eventHash();
```

`writeDatasetReference` and `writeBiasMonitoring` follow the same shape.

## Domain values for `applicable_to_domain` (Annex III)

Free-form, but the conventional values map to AI Act Annex III categories:

- `biometric` — Annex III §1
- `infrastructure` — §2 (critical infrastructure)
- `education` — §3
- `employment` — §4 (HR / employment-related decisions)
- `essential_services` — §5 (creditworthiness, public services, emergency)
- `law_enforcement` — §6
- `migration` — §7 (border control)
- `justice` — §8 (administration of justice)
- `other` — out-of-scope or not yet classified

## Action values for `BiasMonitoringEvent.action_taken`

- `NONE` — metrics within thresholds, no action
- `MODEL_RETRAIN` — full retrain scheduled
- `MODEL_WITHDRAW` — model removed from production
- `PARAMETER_ADJUST` — runtime reweighting / calibration adjustment

## See also

- `evidence-report-guide.md` — periodic report (`carvetrace report`) surfaces these events in
  `event_manifest`
- `tamper-report-guide.md` — incident reports if chain integrity breaks
- `what-carvetrace-proves.md` — threat model
