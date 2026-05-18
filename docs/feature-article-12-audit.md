# Feature — Article 12 audit on-demand (F3)

> Page : `/ai-compliance/audit`
>
> Backend : `POST /api/v1/audits/article-12` →
> `Article12AuditService.run` →
> `GET /api/v1/audits/article-12/{canonicalHash}/download`

## What it shows

Three-step workflow :

1. **Configure** : period (date range picker, default last 30 days),
   articles (checkboxes for each + "All"), output format
   (PDF / HTML / MD / JSON), `--tsa-anchor-now` checkbox
2. **Running** : the page enters loading state during the audit
3. **Results** :
   - Overall verdict badge + "X/7 articles covered" headline
   - Canonical hash of the signed `Article12CoverageReport`
   - **Per-article cards** (`<ArticleVerdictCard />` shared) :
     - Article reference + mechanism + status badge
     - Events-count over the period
     - **Recommendation** when PARTIAL / GAP
     - Expandable sample evidence event hashes (each links to `/events/<hash>`)
   - **Download signed report** + **Run another audit** buttons

## Backend implementation — `Article12AuditService`

For each requested article, the service walks the chain over the
period and attributes events :

| Article | Heuristic |
|---|---|
| 12.1 | Every emitted event proves recording capability |
| 12.2(a) | `AiSessionStarted` events |
| 12.2(b) | `DatasetReferenceEvent` events |
| 12.2(c) | `AiInferenceEvent` + `BiometricMatchEvent` |
| 12.2(d) | `HumanOversightEvent` |
| 12.3 | `RetentionPolicyDeclaration` / `RetentionEnforcement` / `RetentionProof` |
| 12.4 | `BiometricMatchEvent` (subset of 12.2(c)) |

Builds an `Article12CoverageReport` (proto in `carve_report.proto`,
schema_version `carvetrace.article-12-coverage.v1`) via
`Article12CoverageBuilder` → signs with
`Article12CoverageReportSigner` (ECDSA-P256, VCP Axis 7
algorithm-agile) → persists proto-binary in-memory + optionally on
disk (`carvetrace.reports-dir` property).

## Verification

The signed `Article12CoverageReport` is independently verifiable :

```bash
carvetrace verify article-12-coverage.pb
```

Triggers `Article12CoverageReportVerifier.verify(report, publicKey)`
which checks schema version + canonical hash + ECDSA signature against
the producer's public key. No CarveTrace backend trust required.

## Workflow this serves

Moment 1 of the compliance officer's calendar — *"Monthly compliance
routine"*. See `compliance-officer-workflow.md`.

## Architectural-rule conformance

Every claim on the results page is backed by :

- The signed `Article12CoverageReport` (the page IS its rendering)
- Each evidence event hash is a real chain event clickable through to
  Event Detail (F1)
- The overall verdict is a derived field of the signed report, not a
  UI computation
