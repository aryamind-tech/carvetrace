# Aryamind SARL — Information Security Policy

**Document ID:** ISMS-01
**Version:** 1.0
**Effective:** 2026-06-17
**Owner:** Information Security Officer (currently: Othman, founder)
**Approves:** ISO/IEC 27001:2022 Clause 5.2

## 1. Purpose

Aryamind SARL designs, develops, markets, sells, supports, and licenses
**CarveTrace**, a cryptographic evidence layer for AI systems regulated
under the EU AI Act. The integrity, confidentiality, and availability of
CarveTrace's source code, customer information, and operational
infrastructure are load-bearing for every customer's compliance with
EU AI Act Article 12 + 14 and the Product Liability Directive 2024/2853.

This policy declares Aryamind's commitments to information security and
sets the framework within which all subordinate policies, procedures,
and controls operate.

## 2. Scope

This policy applies to :

- All Aryamind SARL business operations relating to CarveTrace.
- All Aryamind SARL personnel — currently one founder, with this policy
  taking effect for any future hire on their first day.
- All Aryamind SARL information assets — source code, customer contact
  data, contractual records, financial records, internal documentation.
- All Aryamind SARL technology assets — workstations, SaaS accounts,
  hosting providers, code repositories, signing keys.

**Explicit exclusion :** customer-side CarveTrace deployments. Customers
host CarveTrace on their own infrastructure ; their data is governed by
their own ISMS. Aryamind acts only as a processor during contracted
support sessions, governed by the Data Processing Agreement.

## 3. Policy commitments

Aryamind SARL commits to :

### 3.1 Confidentiality

- Customer information shared with Aryamind for pre-sales, contracting,
  or support is treated as confidential. We disclose it only as required
  by law or with the customer's explicit written consent.
- Source code under proprietary commercial license is kept in private
  repositories with branch protection and required commits.
- Signing keys used in build + release processes are stored in hardware-
  backed secret stores. They are never copied to personal devices.

### 3.2 Integrity

- All source code changes go through a documented release process. Every
  release is built from a tagged commit on a protected branch.
- The CarveTrace product itself guarantees integrity for its customers'
  AI Act evidence via cryptographic chains, RFC 3161 timestamping, and
  cross-implementation verifier parity. Aryamind's commitment is to
  preserve this guarantee through every release.
- Aryamind's own information assets — accounting records, contracts,
  customer correspondence — are protected against unauthorized
  modification via documented version-controlled or audit-logged
  storage.

### 3.3 Availability

- The public surface (carvetrace.com, verify.carvetrace.com) is operated
  with documented incident response (Incident Runbook) and severity-
  driven response targets.
- Customer-facing communication channels (commercial email, support
  email) are monitored during EU business hours.
- Internal operational data is backed up with documented recovery
  procedures.

### 3.4 Compliance with legal + regulatory requirements

Aryamind SARL commits to comply with :

- GDPR (Regulation (EU) 2016/679) — both as a controller for our own
  personnel and corporate data, and as a processor for customer personal
  data per the DPA.
- French national data protection law (Loi Informatique et Libertés as
  amended).
- French commercial + tax law on record retention (Code de commerce
  Art. L123-22, Code général des impôts Art. L102 B).
- Any sector-specific regulation that applies to customer contracts we
  enter into.

### 3.5 Continual improvement

- The ISMS is reviewed annually by the Information Security Officer.
- Incident post-mortems feed improvement actions back into the ISMS.
- Internal audit findings feed corrective action.
- Annex A controls are re-evaluated at each ISO 27001 surveillance
  audit.

## 4. Roles + responsibilities

| Role | Responsibility | Currently held by |
|---|---|---|
| Information Security Officer | Owns the ISMS ; approves policies ; chairs management review ; signs off corrective actions | Founder |
| Data Protection Officer | Owns GDPR compliance ; responds to data subject requests ; maintains the sub-processor list | Founder (dual-hat) |
| Incident Commander (per incident) | Drives response per Incident Runbook ; communicates with customers | Founder |
| Internal Auditor | Conducts the annual internal audit ; reports findings to ISO | Founder (rotating to a contractor once one is engaged) |

At single-founder scale, these roles are dual-hatted. As the company
grows, roles separate per the documented sequence in the ISO 27001
Readiness Checklist (`operations/ISO_27001_READINESS.md`).

## 5. Information security objectives

Concrete, measurable, time-bound objectives, reviewed at each management
review :

1. **Zero customer-data breaches per 12-month period.** Measured by the
   absence of any qualifying event under Art. 33-34 GDPR. Target : 100%
   for the indefinite future.
2. **Zero Sev-1 incidents on the public surface per 12-month period.**
   Measured per the Incident Runbook severity ladder. Target : 100%.
3. **100% of high-severity vulnerability findings remediated within 30
   days of triage.** Measured by SECURITY.md commit history per repo.
   Target : 100%.
4. **Annual third-party pen-test completed.** Once first pilot revenue
   is in. Target : 1 per year, starting Q4 2026 or after first pilot
   conversion.
5. **Internal audit completed annually.** Target : 1 per year, starting
   2026. First internal audit scheduled per ISMS-08 (Internal Audit
   Plan).

## 6. Resourcing

Aryamind SARL commits the resources necessary to operate this ISMS :

- Founder time : the equivalent of one focused day per week on ISMS
  activities (more during audit windows).
- Budget for external services as the company scales : pen-test
  engagement, certification audit fees, contractor retention.
- Hosting + tooling : Cloudflare, OVHcloud, GitHub, password manager,
  endpoint protection — all paid services maintained in good standing.

## 7. Compliance + enforcement

This policy is mandatory. Non-compliance by any future personnel is a
disciplinary matter governed by employment terms (to be drafted as
ISMS-NN before the first hire).

Non-compliance by suppliers is grounds for engagement termination per
the DPA's sub-processor terms.

## 8. Review

This policy is reviewed annually by the Information Security Officer,
or sooner on any material change to scope, organizational structure,
applicable law, or operational threat model.

## 9. Approval

Approved by the Information Security Officer (founder), effective
2026-06-17. Acceptance recorded via the Git commit that promotes
this document from `drafting` to `1.0`.
