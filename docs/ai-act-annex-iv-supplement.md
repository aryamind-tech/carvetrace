# AI Act Annex IV Audit Trail Supplement

## What this artefact is

The **AI Act Annex IV Audit Trail Supplement** is a cryptographically
signed PDF / HTML / Markdown / JSON / proto-binary file that CarveTrace
produces from a producer's chain. It carries the **audit trail section**
of an operator-authored AI Act Annex IV file.

## What this artefact is NOT (read this)

**This is not "the AI Act Annex IV report".** A complete Annex IV file
includes narrative sections that CarveTrace cannot produce :

- System description
- Intended purpose
- Risk management methodology
- Design choices and assumptions
- Validation strategy
- Post-market monitoring plan

These narrative sections must be authored by the operator (or their
compliance / engineering teams) and combined with this supplement to
form the complete Annex IV submission.

CarveTrace's contribution is the cryptographically signed audit-trail
evidence that complements your Annex IV documentation : *the
machine-readable, signed, time-anchored portion that proves the system
description, model lifecycle, dataset lineage, and human-oversight
record are not retrospective fabrications.*

## Section-by-section coverage

| Annex IV section | Supplement coverage | Note |
|---|---|---|
| §1 — General description | Producer context + Section 1 (System Overview / `ModelRegistrationEvent`s in period) | Operator authors the narrative ; CarveTrace pins the model versions + hashes + applicable domain |
| §2 — Data and Data Governance | Section 2 (`DatasetReferenceEvent`s in period) | Operator authors data-acquisition narrative ; CarveTrace pins the dataset hashes + roles + GDPR basis |
| §3 — Performance / accuracy | Section 6 (Inference Statistics — model breakdown, decision distribution, confidence stats) | Operator authors performance methodology ; CarveTrace pins the operational observations |
| §4 — Risk management | Section 3 (`BiasMonitoringEvent`s + `TamperingObservation`s) | Operator authors risk-management methodology ; CarveTrace pins the fairness-metric attestations + integrity incidents |
| §5 — Human oversight | Section 4 (Human Oversight Statistics — total/oversight ratio + APPROVE/OVERRIDE/REJECT counts + distinct reviewers) | Operator authors oversight policy ; CarveTrace pins the observed reviewer activity |
| §6 — Logging / record-keeping | Section 5 (Audit Trail Integrity — range Merkle root + chain-link bounds + verdict) | CarveTrace's core guarantee : the chain is internally consistent + the supplement is bound to a specific chain segment |
| §7 — Post-market monitoring | not in the supplement | Operator-only ; future work |

## How to generate

```bash
carvetrace ai-act-report \
  --carve-data /var/lib/carvetrace/payments \
  --read-only \
  --signing-key /etc/carvetrace/keys/producer.pem \
  --output /reports/2026-Q1-annex-iv.pdf \
  --format pdf \
  --producer-id acme-payments \
  --producer-display-name "Acme Payments" \
  --operator-org-id acme-finance-eu \
  --shard-id 0 \
  --source-name postgres-prod \
  --since 2026-01-01T00:00:00Z \
  --until 2026-03-31T23:59:59Z \
  --supplement-id supp-2026-q1 \
  [--tsa-anchors-dir /var/lib/carvetrace/tsa-anchors] \
  [--parent-canonical-hash <hex>]
```

`--format` accepts: `html` | `pdf` | `markdown` | `json` | `proto`.
The `proto` format is the canonical machine-readable form ; the
verifier reads it natively without parsing rendered output.

## How to verify

```bash
carvetrace verify /reports/2026-Q1-annex-iv.pdf
```

`carvetrace verify` auto-detects the format (rendered or proto-binary)
and runs the supplement-specific verifier. Exit codes :

- `0` — VERIFIED (signature valid + audit verdict VERIFIED)
- `1` — VERIFIED with WARNINGS (signature valid + audit verdict TAMPER_DETECTED)
- `2` — FAILED (signature or canonical-hash check failed)
- `3` — file error

The public key is auto-discovered from conventional locations beside the
producer's chain ; pass `--public-key <path>` to override.

## Cryptographic guarantees

| Guarantee | Mechanism |
|---|---|
| Supplement authenticity | ECDSA P-256 signature over `SHA-256(deterministic_proto(supplement \ attestation)) ‖ parent_canonical_hash ‖ generated_at_hlc` |
| Supplement integrity | Recomputed canonical hash matches the attestation's declared hash |
| Producer identity | SHA-256 fingerprint of the producer's SPKI DER, matches the attestation field |
| Chain segment integrity | `AuditTrailIntegrity.range_merkle_root` commits to the events in the period ; full membership proof requires the parent periodic `CanonicalReport` |
| Time anchoring | `tsa_anchors` carry RFC 3161 tokens (when the operator configured `--tsa-anchors-dir`) |
| Parent binding (optional) | When `--parent-canonical-hash` is passed, the signed payload binds this supplement to a specific periodic CanonicalReport — a verifier can confirm the two were generated together |

## What this does NOT prove

A successful verification proves the supplement came from the named
producer and has not been edited since signing. It does NOT prove :

- The operator's fairness metrics are statistically correct (CarveTrace
  attests verbatim ; the customer's compliance team owns methodology)
- The model registrations cover every model the operator deployed
  (operators are responsible for actually emitting `ModelRegistrationEvent`s)
- Section 5's audit verdict is "VERIFIED" definitively means no
  tampering occurred (covers only the chain segments CarveTrace walks ;
  external attack on the chain head + private key is a separate threat
  model — see `what-carvetrace-proves.md` scenario 5)

## Known limitations

- The supplement is a SUMMARY, not a full event manifest. The complete
  manifest with per-event Merkle commitments lives in the parent
  periodic CanonicalReport (`carvetrace report`). Bind them via
  `--parent-canonical-hash` for end-to-end cryptographic linkage.
- UI section for in-app generation is deferred (separate frontend
  work) ; CLI path is fully operational today.
- The supplement's `low_confidence_count` uses the operator-supplied
  `--low-confidence-threshold` (default 0.5). Operators with calibrated
  per-model thresholds should pass the right value at generation time.

## See also

- `ai-act-events.md` — the 5-event lifecycle that feeds the supplement
- `evidence-report-guide.md` — the periodic `CanonicalReport` this supplement can bind to
- `tamper-report-guide.md` — signed incident reports referenced via `TamperingObservation.resolution_event_hash`
- `what-carvetrace-proves.md` — threat-model context
