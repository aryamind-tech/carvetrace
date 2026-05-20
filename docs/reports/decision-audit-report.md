# `decision-audit-report` — AI Decision Audit Report

`carvetrace decision-audit-report` generates a **signed AI Decision
Audit Report** (`AiDecisionAuditReport` proto, formerly named
`AnnexIvAuditTrailSupplement` pre-rebrand) over a period of the
producer's chain. This is the audit-trail SECTION of an
operator-authored AI Act Annex IV file — CarveTrace does NOT produce
the full Annex IV documentation.

## Quick example

```bash
carvetrace decision-audit-report \
  --carve-data /var/carve/acme-payments \
  --signing-key /etc/carvetrace/op.pem \
  --output /tmp/q1-decision-audit.pdf \
  --since "2026-04-01T00:00:00Z" \
  --until "2026-05-01T00:00:00Z" \
  --producer-id acme-payments \
  --producer-display-name "Acme Payments" \
  --operator-org-id acme-finance-eu \
  --source-name postgres-prod \
  --supplement-id supp-2026-q2 \
  --privacy-mode auditor \
  --sample-size 20 \
  --sampling-strategy stratified \
  --format pdf \
  --tsa-anchor-store-dir /var/carve/acme-payments/tsa
```

## What the report carries

The signed `AiDecisionAuditReport` proto carries the standard Annex IV
sections + the v0.4 rich layers :

### Standard sections (8)
- Cover + producer context
- Section 1 — System overview (model registrations in period)
- Section 2 — Datasets referenced
- Section 3 — Risk management (bias observations + tampering observations)
- Section 4 — Human oversight statistics
- Section 5 — Audit trail integrity (Merkle root, chain range, integrity verdict)
- Section 6 — Inference statistics
- Section 7 — Biometric matching statistics (Article 12.4)
- Section 8 — Operator activity statistics (Article 12.2(a))

### Rich layers (Phase 2/3/5)
- `operational_summary` — counts by event type, model distribution, decision outcome distribution, oversight coverage rate, risk indicators
- `representative_sample` — N decoded decisions (consensus format)
- `tsa_coverage` — anchor count, cadence, coverage fraction, max gap (only when `--tsa-anchor-store-dir` provided)
- `privacy_mode` — recorded inside the report
- `framework_mapping` — Article 12 / NIST AI RMF / ISO 42001 cross-references

## Flags

| Flag | Default | Notes |
|---|---|---|
| `--carve-data` | required | RocksDB data dir |
| `--signing-key` | required | PKCS#8 PEM EC private key |
| `--output` | required | output path |
| `--since` / `--until` | none | ISO-8601 period bounds |
| `--producer-id` / `--producer-display-name` / `--operator-org-id` | various | identity / display |
| `--shard-id` | `0` | producer shard |
| `--source-name` | empty (falls back to data dir basename) | source identifier |
| `--supplement-id` | random UUID | report ID |
| `--parent-canonical-hash` | none | hex of parent CanonicalReport's canonical_hash (binds the audit to a periodic report) |
| `--privacy-mode` | `internal` | `internal` \| `auditor` \| `regulator` \| `public` |
| `--sample-size` | `20` | representative sample size |
| `--sampling-strategy` | `most_recent` | `most_recent` \| `stratified` \| `seeded_random` |
| `--format` | `pdf` | `pdf` \| `html` \| `markdown` \| `json` \| `xml` \| `proto` |
| `--read-only` | secondary | RocksDB open mode |
| `--tsa-anchors-dir` | optional | legacy v0.3 file-based `.tsaa` proto directory |
| `--tsa-anchor-store-dir` | optional | RocksDB-backed TSA anchor store (TSA_CADENCE Phase 00) |
| `--low-confidence-threshold` | `0.5` | AI inference confidence threshold |
| `--track-emission` | off | append a `ReportEmittedEvent` to the chain after writing |

Both `--tsa-anchors-dir` (legacy file-based) and `--tsa-anchor-store-dir`
(RocksDB scheduler store) feed the `tsa_anchors` field AND the
`tsa_coverage` rich-layer section. The `tsa_coverage` section is omitted
from rendered output when neither flag is provided (honest skip).

## Deprecated aliases

Two deprecated aliases on this verb emit a WARN and continue :

- `ai-act-report` — deprecated v0.4-intermediate (removed v0.5)
- `annex-iv-supplement` — deprecated original v0.3 name (removed v0.5)

Sunset : 2027-01-01.

## Verifying the output

The signed proto-binary verifies offline via :

```bash
carvetrace verify /tmp/q1-decision-audit.pdf --public-key /etc/carvetrace/op-pub.pem
```

## Honest scope

CarveTrace produces the **audit-trail section** of an Annex IV file —
the cryptographically signed evidence that complements the operator's
documentation. CarveTrace does NOT produce :

- the system description (operator-authored)
- the intended purpose (operator-authored)
- the risk-management methodology (operator-authored)
- the full Annex IV deliverable

A complete Annex IV file embeds this signed audit-trail report as one
section ; the narrative sections are authored separately by the
operator's compliance / legal team.

## Related

- [`coverage-report.md`](coverage-report.md) — the coverage-shape sibling
- [`privacy-modes.md`](privacy-modes.md) — the 4 privacy modes
- [`sampling-strategies.md`](sampling-strategies.md) — the 3 sampling strategies
