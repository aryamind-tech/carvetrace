# Aryamind SARL — Internal Audit Plan

**Document ID:** ISMS-08
**Version:** 1.0 (draft)
**Effective:** 2026-06-17
**Owner:** Information Security Officer (currently: Othman, founder)
**Approves:** ISO/IEC 27001:2022 Clause 9.2

This document defines how Aryamind SARL conducts internal audits of the
Information Security Management System (ISMS). Internal audit is a
mandatory clause-9.2 control + a prerequisite for the Stage-1 external
certification audit.

## 1. Purpose

Internal audit provides independent verification that the ISMS :

- Conforms to Aryamind's planned arrangements (ISMS-01 through ISMS-09).
- Conforms to ISO/IEC 27001:2022 requirements.
- Is effectively implemented and maintained.

Findings feed corrective action (Clause 10.2) and management review
(Clause 9.3).

## 2. Audit principles

Aryamind's internal audit programme follows :

- **Independence** — auditors are independent of the activity audited.
  At single-founder scale this is approximated by a 90-day-delay
  between authoring a control and auditing it ; from the first hire onward,
  the function rotates outside the founder.
- **Evidence-based** — every finding is supported by a documented artifact
  (Git commit, file content, screen capture, written interview note).
- **Objectivity** — auditors check observed reality against the documented
  ISMS, not against personal preference.
- **Confidentiality** — audit artifacts are INTERNAL per ISMS-04's
  classification scheme.

## 3. Scope

Each annual cycle covers the full ISMS scope as declared in ISMS-01 §2.
Surveillance audits (between cycles) may cover a subset.

The audit explicitly covers :

- All ISMS documents (ISMS-00 through ISMS-09 + any future additions).
- Every clause-4-to-10 requirement of ISO 27001:2022.
- Every Annex A control marked Applicable in the SoA (ISMS-03), per the
  rotation table below.
- All operational processes named in ISMS-04 §3.

The audit explicitly does NOT cover :

- Customer-side CarveTrace deployments (out of ISMS scope ; Customer's
  own ISMS).
- Personal-tax data of personnel (out of corporate ISMS scope).

## 4. Audit cycle + cadence

### 4.1 Annual full audit

Conducted once per calendar year, in Q2 (April–June). Targets :

- Stage-1 audit-readiness in 2026 (first cycle is the Stage-0 / preparation
  pass).
- Steady state from 2027 onward.

### 4.2 Surveillance audits

Conducted twice per calendar year between annual full audits, in
February and October. Each surveillance audit covers a subset of
controls per the rotation table in Section 5.

### 4.3 Triggered audits

Conducted ad-hoc on any of :

- A Sev-1 or Sev-2 incident per INCIDENT_RUNBOOK.md.
- A material change to scope (e.g. first hire, new sub-processor).
- A management-review request.
- An external auditor finding from a Stage-1 / Stage-2 / surveillance
  external audit.

## 5. Controls rotation

To avoid auditing all 93 Annex A controls every cycle, controls are
rotated. Every applicable control is audited at least once per 3-year
window. Controls flagged High-risk in the Risk Register (ISMS-05) are
audited every cycle.

| Cycle quarter | Annex A controls in scope |
|---|---|
| 2026 Q2 (first full) | All Applicable controls (initial baseline). |
| 2026 Q4 (surveillance) | A.5.1, A.5.2, A.5.15-A.5.18, A.8.1-A.8.5 (identity + access). |
| 2027 Q1 (surveillance) | A.5.24-A.5.30 (incident handling + BCP), A.8.13-A.8.16 (backup + monitoring). |
| 2027 Q2 (full) | All Applicable. |
| 2027 Q4 (surveillance) | A.5.19-A.5.23 (supplier relationships), A.8.7-A.8.12 (vuln management). |
| 2028 Q1 (surveillance) | A.5.34, A.8.10-A.8.12 (privacy + data deletion), A.7.x (physical). |
| 2028 Q2 (full) | All Applicable. |

Each cycle's specific scope is finalized in the audit-plan kickoff
meeting (a calendar entry on the ISO Officer's schedule).

## 6. Audit method

For each scoped control :

1. **Read the documentation** — the relevant SoA row, the underlying
   policy or runbook, the supporting documents.
2. **Sample evidence** — pick 1-3 artifacts produced by the control over
   the cycle (Git commits, status-page changes, support emails,
   incident files, configuration snapshots).
3. **Verify implementation** — does the artifact match the documented
   process ?
4. **Verify outcomes** — did the control achieve its objective (per the
   objective in ISMS-01 §5) ?
5. **Document finding**.

## 7. Finding classification

Findings are classified as :

- **Major nonconformity (NC1)** — a failure to comply with a requirement
  that puts the certification at risk. Must be remediated and re-verified
  before the next external audit.
- **Minor nonconformity (NC2)** — a failure to comply with a requirement
  that doesn't immediately threaten certification but must be remediated
  within an agreed timeline (typically 90 days).
- **Observation (OBS)** — an opportunity for improvement that is not a
  nonconformity. Logged for management review.
- **Conformity** — the control is implemented as documented and the
  evidence supports the conclusion. Logged ; no action required.

## 8. Reporting

Each audit produces an Internal Audit Report committed to
`isms/audit-reports/YYYY-QN-internal-audit.md`. The report contains :

- Scope of the audit (which controls + which artifacts sampled).
- Findings (one block per finding, classified per §7).
- Remediation plan (per finding, with owner + due date).
- Auditor's recommendation to management.

Findings are also added to the Risk Register if they reveal a previously
un-tracked risk.

## 9. Corrective action

For each NC1 / NC2 :

1. Root-cause analysis documented within 15 business days.
2. Corrective-action plan agreed with the control owner.
3. Implementation tracked in the audit report.
4. Re-verification at the next surveillance audit OR before the next
   external audit, whichever is sooner.

## 10. Management review input

Audit reports are input to the Management Review (ISMS-09). The Management
Review meeting reviews :

- All findings by classification.
- Remediation status across all open findings.
- Trends across cycles.
- Recommendations for ISMS improvement.

## 11. First audit (Q2 2026 — preparation pass)

The first internal audit serves as the Stage-0 preparation pass for
external Stage-1 certification. Its specific objectives :

1. Validate that every Applicable Annex A control is documented or has
   a documented gap with a remediation plan (per the Statement of
   Applicability ISMS-03 honest state of 36 ✅ / 39 🟡 / 8 🔴 / 14 ⚪️).
2. Validate that every clause-4-to-10 requirement is satisfied.
3. Identify the deltas between current state and Stage-1 audit-ready
   state.
4. Drive a remediation sprint in Q3 2026 to close the deltas.

### 11.1 First-audit timetable

| Week | Activity |
|---|---|
| Week 1 | Kickoff. Confirm scope. Schedule artifact sampling. |
| Week 2 | Sample artifacts for every control. Read SoA + supporting docs. |
| Week 3 | Verify implementation per control. Draft findings. |
| Week 4 | Author audit report. Schedule management review. |

### 11.2 First-audit deliverables

- `isms/audit-reports/2026-Q2-internal-audit.md` (deliverable, ~10-15
  pages).
- Updated Risk Register with any newly-identified risks from findings.
- Updated SoA reflecting any control status changes discovered during
  audit.
- Management Review meeting (ISMS-09) within 30 days of audit completion.

## 12. Auditor role assignment

| Cycle | Auditor | Notes |
|---|---|---|
| 2026 Q2 (first full) | Founder (self-audit) | Single-founder constraint ; audit is conducted with the 90-day-delay principle (controls authored more than 90 days ago are auditable by the founder). |
| 2026 Q4 (surveillance) | Founder (self-audit) | Same. |
| 2027 Q1 (surveillance) | External contractor (one-day engagement) | First external touch ; affordable scope. |
| 2027 Q2 (full) | External contractor or co-founder | Depends on org structure by then. |

For the first external-contractor engagement, candidate firms include :

- **CertX** (also our preferred ISO 42001 cert body).
- **PECB-certified independent auditors** (PECB.com vendor list).
- A local Lyon / Paris boutique auditor on retainer.

## 13. Record retention

Internal audit reports are retained for the life of the certification +
10 years per ISO 27001 + French commercial-record obligations.

## 14. Review

This plan is reviewed annually at Management Review (ISMS-09) or sooner
on any material change to scope, structure, or external audit cycle.

## 15. Approval

Approved by the Information Security Officer (founder), effective
2026-06-17. Acceptance recorded via the Git commit that promotes this
document from `drafting` to `1.0`.
