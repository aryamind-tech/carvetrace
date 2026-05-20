# Consensus AI evidence record format

CarveTrace's `RepresentativeSample.SampleDecision` proto follows the
**industry consensus format** for AI decision records, aligning with
the structure used by TrueScreen, CertifiedData, FireTail, and other
AI evidence / governance platforms.

## The 5-field consensus structure

```json
{
  "record_id": "<event_hash hex>",
  "timestamp": "<ISO-8601 UTC>",
  "actor":      { "type": "...", "id": "...", "version": "..." },
  "subject":    { "type": "...", "pseudonymized_id": "...", "correlation_id": "..." },
  "decision":   { "label": "...", "selected_option": "...", "confidence": 0.94,
                  "reason_codes": [...], "rationale_summary": "..." },
  "references": { "dataset_hash": "...", "model_artifact_hash": "...", "policy_version": "..." },
  "oversight":  { "reviewer_pseudonym": "...", "action": "...", "rationale": "...", "timestamp_iso": "..." }
}
```

## CarveTrace proto mapping

The consensus shape is mirrored as proto messages in
`carvetrace-protocol/src/main/proto/carve_report.proto` (added in
RICH_REPORTS Phase 2) :

| Consensus field | Proto message | Notes |
|---|---|---|
| `record_id` | `SampleDecision.event_hash` (bytes) | 32-byte canonical event hash |
| `timestamp` | `SampleDecision.timestamp_iso` (string) | ISO-8601 UTC mirror of the event HLC |
| `actor` | `Actor` | `type` ∈ {`ai_system`, `human`, `human_team`, `external_human`, `hybrid`, `unknown`} |
| `subject` | `Subject` | pseudonymized_id is ALWAYS the output of `Pseudonymizer.pseudonymize(...)` (no raw PII) |
| `decision` | `Decision` | `confidence` is 0.0..1.0 |
| `references` | `References` | hashes are lowercase hex (dataset, model artifact, payload) |
| `oversight` | `HumanOversight` (optional) | populated when the event is a HumanOversight or references one |

## Java records mirror

The Phase 1 decoder layer (in `carvetrace-sdk-java-core`) exposes the
consensus shape as Java records under
`com.carvetrace.sdk.report.decoder` :

- `Actor(String type, String id, String version)`
- `Subject(String type, String pseudonymizedId, String correlationId)`
- `Decision(String label, String selectedOption, double confidence, List<String> reasonCodes, String rationaleSummary)`
- `References(String datasetHash, String modelArtifactHash, String policyVersion, String payloadHash)`
- `HumanOversight(String reviewerPseudonym, String action, String rationale, String timestampIso)`
- `DecodedDecisionRecord` (composes the 5 above + `Integrity` + `PrivacyAnnotation`)

The records are the in-process API surface used by
`PayloadDecoderService` ; the proto messages above are the wire form
embedded in signed reports. Conversion happens at the
`RichReportComputer` builder boundary (operator decision Q3 in Phase 3
RECON — records ≠ proto-generated, mapped at the boundary).

## Why we converged on this shape

Competitive research (pre-Phase-1 RECON) surveyed the AI evidence
platform landscape — TrueScreen, CertifiedData, FireTail, and the AI
governance vendors. The 5-field structure (actor / subject / decision
/ references / oversight) emerged as a de facto standard because :

1. **`actor` separates AI from human** — auditors need this distinction
   for Article 14 (human oversight) and Article 5 (prohibited
   practices).
2. **`subject` is always pseudonymized** — GDPR + AI Act both require
   subject identifiers not be raw PII in audit logs.
3. **`decision` captures both the label AND the rationale** — Article
   12.2(d) explainability requirement.
4. **`references` bind to dataset + model hashes** — provenance trail
   for Article 12.2(b) and Article 12.2(c).
5. **`oversight` is optional** — present when a human reviewed ; absent
   when the AI decided autonomously. The `decisions_without_oversight`
   risk indicator surfaces high autonomy rates.

CarveTrace's contribution is the **cryptographic binding** : each
`SampleDecision` carries `event_hash` (32-byte canonical hash) that
lets an auditor cross-reference back to the chain ; the report itself
is signed with the producer's ECDSA P-256 key. The consensus format is
the projection ; the chain bytes are the ground truth.

## Per-platform deltas

CarveTrace adds 2 fields not in the strict consensus :

- `SampleDecision.chain_seq` (int64) — 0-based position in the
  producer's chain ; lets a verifier locate the event without scanning
  the full chain
- `SampleDecision.spotlight_proof_url` (string, empty by default) —
  reserved for v0.5 when a spotlight-server URL pattern emerges (a
  customer-hosted endpoint that returns the full inclusion proof for a
  given event hash)

Both fields are additive ; an auditor familiar with the consensus
shape ignores them without breakage.
