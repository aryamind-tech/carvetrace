# Aryamind SARL — ISMS Index

**Document ID:** ISMS-00
**Version:** 1.0
**Effective:** 2026-06-17
**Owner:** Information Security Officer (currently: Othman, founder)
**Review cadence:** Annual or on material change.

This document is the top-level index for the Aryamind SARL Information
Security Management System (ISMS), built to align with ISO/IEC 27001:2022
clauses 4–10 and Annex A. The ISMS scope is in the
[Information Security Policy](01_INFORMATION_SECURITY_POLICY.md).

## Constituent documents

| ID | Title | Purpose | Status |
|---|---|---|---|
| ISMS-00 | This index | Top-level pointer + version-control entry | 1.0 |
| ISMS-01 | [Information Security Policy](01_INFORMATION_SECURITY_POLICY.md) | The single mandatory policy ; scope + commitments + delegation | 1.0 |
| ISMS-02 | [Risk Assessment Methodology](02_RISK_ASSESSMENT_METHODOLOGY.md) | How we identify, score, and treat information-security risk | 1.0 |
| ISMS-03 | [Statement of Applicability](03_STATEMENT_OF_APPLICABILITY.md) | Per-Annex-A-control declaration of applicability + justification + control status | 1.0 |
| ISMS-04 | [Asset Inventory](04_ASSET_INVENTORY.md) | Information + technology asset register | 1.0 |
| ISMS-05 | [Risk Register](05_RISK_REGISTER.md) | Open risks + treatment status (lives next to this index) | drafting |
| ISMS-06 | [Acceptable Use Policy](06_ACCEPTABLE_USE_POLICY.md) | Mandatory for any future hire | drafting |
| ISMS-07 | Operational Controls Catalog | Cross-reference of every operational control to the document that implements it | not started |
| ISMS-08 | [Internal Audit Plan](08_INTERNAL_AUDIT_PLAN.md) | Annual self-audit schedule + scope per quarter | not started |
| ISMS-09 | Management Review Minutes | Quarterly review log | not started |

## Supporting documents (outside ISMS folder)

These documents exist in their canonical home and are referenced by the
ISMS controls listed above ; they do not re-live inside this folder.

| Document | Location |
|---|---|
| Privacy Policy (public) | [carvetrace-site/src/pages/legal/privacy.astro](https://carvetrace.com/legal/privacy/) |
| Terms of Service (public) | [carvetrace-site/src/pages/legal/terms.astro](https://carvetrace.com/legal/terms/) |
| Data Processing Agreement (public) | [carvetrace-site/src/pages/legal/dpa.astro](https://carvetrace.com/legal/dpa/) |
| Security Page (public) | [carvetrace-site/src/pages/security.astro](https://carvetrace.com/security/) |
| Status Page (public) | [carvetrace-site/src/pages/status.astro](https://carvetrace.com/status/) |
| Trust Center (public) | [carvetrace-site/src/pages/trust.astro](https://carvetrace.com/trust/) |
| Incident Runbook | `operations/INCIDENT_RUNBOOK.md` |
| ISO 27001 Readiness | `operations/ISO_27001_READINESS.md` |
| Pen-test Prep | `operations/PEN_TEST_PREP.md` |
| Licensing Matrix | `LICENSING.md` |
| Threat Model | `docs/threat-model.md` |
| Security Overview | `docs/security-overview.md` |
| Security Known Limitations | `docs/security-known-limitations.md` |
| Architecture | `docs/architecture.md` |

## Document lifecycle

Each ISMS document follows the same lifecycle :

1. **Draft** — initial authoring, marked `drafting` in the table above.
2. **In effect** — promoted by a commit on `main` that updates this index
   and bumps the document's `Version`. Effective on the date in the
   document's header.
3. **Reviewed** — annually or on material change, by the document's owner.
   A review is a commit that touches the document's `Last reviewed` line
   even if no substantive change is made.
4. **Retired** — replaced by a successor document. Retired documents are
   not deleted ; they are marked `RETIRED YYYY-MM-DD → ISMS-NN-vM` in the
   header and kept in the repo for audit traceability.

## Version control

All ISMS documents live in the carvetrace umbrella repository under
`isms/`. Material changes are made via Git commits on `service-mode`,
reviewed by the founder (no formal PR process exists at single-founder
scale — the commit log IS the review log).

The `Version` field follows semver-lite :

- **Major** — a substantive change to the policy or methodology.
- **Minor** — a clarification or expanded example.
- **Patch** — typo / cross-reference / formatting only.

Bumping a major version requires a re-review by the document owner ;
minor and patch versions do not.

## Audit traceability

For ISO 27001 certification audits :

- **Stage-1 Documentation Review** will examine this index + ISMS-01
  through ISMS-09. Each document has a stable file path under
  `aryamind-tech/carvetrace/isms/` ; auditors can navigate via this index.
- **Stage-2 Operational Audit** will sample evidence per the
  Statement of Applicability (ISMS-03). The Asset Inventory (ISMS-04)
  and Operational Controls Catalog (ISMS-07) are the primary samples.
- **Surveillance audits** (annual) follow the Internal Audit Plan
  (ISMS-08) cycle. Documents are versioned ; reviewers can compare
  against the prior surveillance state via Git diff.

## Acceptance + sign-off

This index is accepted as the top-level ISMS document by :

- **Information Security Officer (currently founder).** Acceptance is
  recorded by the merge commit that promotes the document from `drafting`
  to `1.0`.

Future formal acceptance signatures (CEO + Board) are added if and when
Aryamind SARL adopts a formal governance structure separate from the
founder.
