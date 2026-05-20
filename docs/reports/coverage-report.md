# `coverage-report` — AI Act Article 12 Evidence Coverage Report

`carvetrace coverage-report` generates a **signed AI Evidence Coverage
Report** (`AiEvidenceCoverageReport` proto) demonstrating which Article
12 subsections a producer's chain proves coverage of over a given
period.

## Quick example

```bash
carvetrace coverage-report \
  --carve-data /var/carve/acme-payments \
  --signing-key /etc/carvetrace/op.pem \
  --output /tmp/q1-coverage.pdf \
  --from "2026-04-01T00:00:00Z" \
  --to "2026-05-01T00:00:00Z" \
  --privacy-mode auditor \
  --sample-size 20 \
  --sampling-strategy stratified \
  --format pdf \
  --tsa-anchor-store-dir /var/carve/acme-payments/tsa
```

## What the report carries

The signed `AiEvidenceCoverageReport` proto carries :

| Field | Source | Content |
|---|---|---|
| `schema_version` | builder | `"carvetrace.ai-evidence-coverage.v1"` |
| `producer_id` / `producer_key_fingerprint` | `--signing-key` | identity binding |
| `period_from_hlc` / `period_to_hlc` | `--from` / `--to` | HLC bounds |
| `article_verdicts` (7) | chain walk | one verdict per Article 12 subsection (12.1 / 12.2a / 12.2b / 12.2c / 12.2d / 12.3 / 12.4) |
| `overall_status` | derived | `COVERED` / `PARTIAL` / `GAP` |
| `attestation` | signer | ECDSA P-256 over canonical proto bytes |
| `tsa_anchors` (legacy field) | `--tsa-anchor-store-dir` | RFC 3161 + OTS anchors covering the chain head |
| `framework_mapping` | (future) | NIST AI RMF / ISO 42001 cross-references |
| `operational_summary` | rich layer | counts by event type, model distribution, oversight rate, risk indicators |
| `representative_sample` | rich layer | N decoded decisions (consensus format) |
| `tsa_coverage` | rich layer | anchor count, cadence, coverage fraction, max gap |
| `privacy_mode` | `--privacy-mode` | recorded inside the report so the auditor sees the redaction posture |

## Flags

| Flag | Default | Notes |
|---|---|---|
| `--carve-data` | required | RocksDB data dir |
| `--signing-key` | required | PKCS#8 PEM EC private key |
| `--output` | required | output path |
| `--from` | none | ISO-8601 start of report period |
| `--to` | none | ISO-8601 end of report period |
| `--privacy-mode` | `internal` | `internal` \| `auditor` \| `regulator` \| `public` |
| `--sample-size` | `20` | representative sample size |
| `--sampling-strategy` | `most_recent` | `most_recent` \| `stratified` \| `seeded_random` |
| `--format` | `pdf` | `pdf` \| `html` \| `markdown` \| `json` \| `xml` \| `proto` |
| `--producer-id` | `default` | identifier embedded in the report |
| `--read-only` | secondary | RocksDB open mode |
| `--tsa-anchor-store-dir` | optional | RocksDB-backed TSA anchor store (TSA_CADENCE Phase 00) — REQUIRED for non-empty `tsa_coverage` section |

When `--tsa-anchor-store-dir` is NOT provided, the `tsa_coverage` section
is omitted from rendered output (honest skip ; the section never shows
misleading "0% coverage" on a chain that has scheduled anchors).

## Smart-error : reconcile flags

The `coverage-report` verb produces an AI Act Article 12 evidence
coverage report. If you pass a flag that's reconcile-specific (the
v0.3 reconcile audit moved to `reconcile-report` in v0.4), the
command exits with a helpful redirect :

```
ERROR: 'coverage-report' now generates AI Act Article 12 evidence
coverage reports (v0.4). You passed --source-name, which is a
reconcile-specific flag.

The reconcile audit moved to: carvetrace reconcile-report --source-name ...

If you meant the AI Act coverage report, omit --source-name and any
other reconcile flags.
```

Reconcile-discriminant flags : `--source-name`, `--tsa-anchors-dir`
(legacy v0.3 file-based, distinct from `--tsa-anchor-store-dir`),
`--tsa-provider-url`, `--opentimestamps`, `--opentimestamps-calendar`,
`--allow-no-tsa`, `--event-type-registry`.

## Article 12 attribution rules

Each event in the period contributes coverage to one or more articles
based on its `schema_hash` :

- **12.1** (recording capability) — any chain event
- **12.2(a)** (operator identification) — `AiSessionStarted`
- **12.2(b)** (dataset reference) — `DatasetReferenceEvent`
- **12.2(c)** (input data traceability) — `AiInferenceEvent` or `BiometricMatchEvent`
- **12.2(d)** (human oversight) — `HumanOversightEvent`
- **12.3** (retention) — `RetentionPolicyDeclaration` / `RetentionEnforcement` / `RetentionProof`
- **12.4** (biometric matching) — `BiometricMatchEvent`

A subsection's verdict is `COVERED` when ≥1 event matches the rule
during the period ; `GAP` otherwise. The mechanism string + sample
event hashes (up to 3 per article) document the evidence trail.

The attribution rules live in
[`Article12VerdictComputer`](../../carvetrace-cli/src/main/java/com/carvetrace/cli/article12/Article12VerdictComputer.java)
shared between this CLI verb and the HTTP `AiEvidenceAuditService`
(single source of truth ; both paths give identical verdicts on the
same chain).

## Verifying the output

The signed proto-binary verifies offline via :

```bash
carvetrace verify /tmp/q1-coverage.pdf --public-key /etc/carvetrace/op-pub.pem
```

The verifier extracts the embedded `AiEvidenceCoverageReport` bytes
(from the PDF embedded file, HTML `<script>` tag, Markdown delimited
block, JSON `_ai_evidence_coverage_attestation_envelope_b64` field, or
XML `<attestation-envelope-b64>` block), recomputes the canonical
SHA-256, and verifies the ECDSA P-256 signature.

## Related

- [`decision-audit-report.md`](decision-audit-report.md) — the audit-shape sibling
- [`privacy-modes.md`](privacy-modes.md) — the 4 privacy modes
- [`sampling-strategies.md`](sampling-strategies.md) — the 3 sampling strategies
- [`consensus-format.md`](consensus-format.md) — the decoded decision shape
