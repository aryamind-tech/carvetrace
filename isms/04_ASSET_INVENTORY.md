# Aryamind SARL — Asset Inventory

**Document ID:** ISMS-04
**Version:** 1.0
**Effective:** 2026-06-17
**Owner:** Information Security Officer (currently: Othman, founder)
**Approves:** ISO/IEC 27001:2022 A.5.9, A.5.12

This inventory lists every information, technology, and process asset
within the ISMS scope. The inventory is the input to the Risk Assessment
(per ISMS-02) and the Statement of Applicability (ISMS-03).

Re-published annually and on any material change.

## 1. Information assets

### 1.1 Classification scheme

We classify information into four bands :

- **PUBLIC** — published on carvetrace.com or in the open-source GitHub
  repos. No protection required ; integrity matters more than
  confidentiality.
- **INTERNAL** — used inside Aryamind ; not for general external
  distribution. Examples : draft policy documents, work-in-progress
  pitches, financial records before publication.
- **CUSTOMER-CONFIDENTIAL** — disclosed by a customer to Aryamind under
  the DPA, MSA, NDA, or implicit pre-sales confidentiality. Examples :
  customer's AI workflow descriptions, support-session logs, contract
  terms.
- **HIGHLY CONFIDENTIAL** — disclosure would cause severe harm.
  Examples : signing keys, customer-personal-data accidentally shared,
  unfiled trademark applications.

### 1.2 Inventory

| Asset | Class | Owner | Where stored | Retention | Notes |
|---|---|---|---|---|---|
| CarveTrace product source code (open-source modules) | PUBLIC | ISO | github.com/aryamind-tech (carvetrace-verify, -verify-wasm, -protocol, -trust-roots) | Indefinite | Apache 2.0. |
| CarveTrace product source code (commercial modules) | INTERNAL | ISO | github.com/aryamind-tech (carvetrace-cli, -ui-web, -sdk-java, -sdk-adapter-*) | Indefinite | Private repos. |
| Marketing site content + brand assets | PUBLIC + INTERNAL | ISO | github.com/aryamind-tech/carvetrace-site | Indefinite | Content CC-BY-4.0 ; branding all rights reserved. |
| Sales playbooks (pitch deck, outbound, CRM) | INTERNAL | ISO | github.com/aryamind-tech/carvetrace under sales/ | Indefinite | Internal only ; some derivatives publishable. |
| Operations runbooks (incident, ISO readiness, pen-test prep, marketplace research) | INTERNAL | ISO | github.com/aryamind-tech/carvetrace under operations/ | Indefinite | Internal only. |
| ISMS documents (this folder) | INTERNAL | ISO | github.com/aryamind-tech/carvetrace under isms/ | Indefinite | Internal ; auditor access on request. |
| Customer pre-sales correspondence | CUSTOMER-CONFIDENTIAL | DPO | OVHcloud business email | 18 months from last contact | Per Privacy Policy §8. |
| Executed contracts (Order Forms, MSAs, DPAs) | CUSTOMER-CONFIDENTIAL | ISO | Encrypted local storage + contract-management tool (TBD) | 10 years per French Commercial Code Art. L123-22 | Customer counterparty data minimal. |
| Customer support-session artifacts (logs, screen-shares) | CUSTOMER-CONFIDENTIAL | ISO | Ephemeral ; deleted after issue closure | Default 0 days ; up to 90 days if customer requests retention for follow-up | Per DPA §3.2. |
| Producer signing keys (build / release) | HIGHLY CONFIDENTIAL | ISO | YubiHSM / OS keychain | Indefinite ; rotated on personnel change | Customer-side signing keys never leave Customer custody. |
| Aryamind operational secrets (API tokens, account credentials) | HIGHLY CONFIDENTIAL | ISO | Password manager + 1Password vault | Per the secret's intended lifetime | Rotated on personnel change. |
| Aryamind financial records (invoices, bank statements, tax returns) | INTERNAL | ISO | Accounting platform + encrypted local backup | 10 years per French Tax Code Art. L102 B | Personal-tax data for founder = personal, not in ISMS scope. |
| Personal data of Aryamind personnel | CUSTOMER-CONFIDENTIAL (treat as if it were customer data) | DPO | Encrypted storage | Per French employment law on first-hire | Currently : just the founder's data. |
| Vendor questionnaire responses (signed by Aryamind for prospects) | INTERNAL | ISO | Sent ad-hoc ; archive copy in shared storage | 36 months from last contact | Privacy Policy §8. |

## 2. Technology assets

| Asset | Class | Owner | Location | Notes |
|---|---|---|---|---|
| Founder's primary workstation | Critical | ISO | Personal device, encrypted, EDR-equivalent | The single critical operational endpoint. |
| Founder's backup workstation | Important | ISO | Personal device, encrypted | Tier-2 ; used if primary is being repaired. |
| Founder's mobile phone (operational MFA) | Critical | ISO | Personal device | OIDC + MFA challenge endpoint. |
| YubiHSM / HSM token for signing | Critical | ISO | Personal device + safe storage of backup | Mandatory for release-signing. |
| Cloudflare account (Pages + DNS + WAF) | Critical | ISO | cloudflare.com | EU residency where supported. |
| OVHcloud account (business email) | Critical | DPO | OVHcloud (France) | French data residency. |
| GitHub organization (aryamind-tech) | Critical | ISO | github.com | US-resident ; SCCs in DPA. |
| Domain registrar (carvetrace.com, aryamind.com) | Important | ISO | Registrar (TBD) | Auto-renew. |
| Password manager | Critical | ISO | 1Password subscription | Master credential under separate physical control. |
| Accounting + invoicing platform | Important | ISO | TBD | French commercial-law compliant. |
| Source-code hosting (open-source) | PUBLIC | ISO | github.com/aryamind-tech | Apache 2.0 components. |
| Source-code hosting (commercial) | INTERNAL | ISO | Same, private repositories | Commercial components. |

## 3. Process assets

| Process | Owner | Documented in | Notes |
|---|---|---|---|
| Software release process | ISO | Per-repo `RELEASE_PROCESS.md` or implicit Git workflow | Standardize as a single doc Q3 2026. |
| Incident response | ISO | `operations/INCIDENT_RUNBOOK.md` | Live document. |
| Customer onboarding | ISO | `carvetrace.com/onboarding/` + `sales/` playbooks | Live. |
| Sales outbound | ISO | `sales/COLD_OUTBOUND.md` | Live. |
| Pen-test engagement | ISO | `operations/PEN_TEST_PREP.md` | Activate when first pilot revenue lands. |
| Vendor questionnaire response | ISO | `/trust` page + email-direct | 5-business-day SLA. |
| Data subject rights handling | DPO | `/legal/privacy/` + DPA | Activate on first DSR. |
| Risk assessment cycle | ISO | This ISMS-02 + ISMS-05 | Annual cycle. |
| Internal audit cycle | ISO | ISMS-08 | Annual cycle. |
| Management review | ISO | ISMS-09 | Quarterly. |
| Supplier review | ISO | ISMS-03 A.5.22 + this asset list | Annual per-supplier. |

## 4. People assets

| Role | Currently held by | Backup | Notes |
|---|---|---|---|
| Information Security Officer | Founder | — | Single-founder risk : on the open Risk Register. |
| Data Protection Officer | Founder (dual-hat) | — | Same. |
| Incident Commander | Founder | — | Same. |
| Internal Auditor | Founder (rotating to contractor) | Contractor TBD | Annual cycle. |
| Sales / Founder-as-Seller | Founder | — | ABM motion. |
| Engineering | Founder | — | All product code. |

## 5. Supplier assets

| Supplier | Service | Risk class | DPA | Annual review cadence |
|---|---|---|---|---|
| Cloudflare, Inc. | Hosting (Pages + DNS + WAF) | Moderate | Signed | Annual review (June) |
| OVHcloud SAS | Business email | Moderate | Standard EU terms | Annual review (June) |
| GitHub, Inc. (Microsoft) | Code hosting + CI | Moderate | Standard MS DPA + SCCs | Annual review (June) |
| 1Password | Password management | Moderate | Standard DPA | Annual review (June) |
| Domain registrar (TBD) | Domain ownership | Low | Standard | Annual review (June) |
| Accounting + invoicing (TBD) | Financial records | Moderate | Per provider | Annual review (June) |

Suppliers not listed here are not material to the ISMS scope. The
canonical sub-processor list for customer-side processing is in the
DPA Annex III (subset of this list).

## 6. Single points of failure

Explicitly identified for Risk Register feeding :

- **Founder.** Single-person SPOF. Mitigation : disaster scenarios in
  INCIDENT_RUNBOOK.md ; standing on-call contractor TODO when funded.
- **Cloudflare account.** Single hosting provider. Mitigation : alternative
  deploy targets pre-identified in INCIDENT_RUNBOOK.md (Netlify, Vercel,
  OVHcloud VPS).
- **GitHub organization.** Single code-hosting provider. Mitigation : every
  repository has a local clone on the founder's workstation ; quarterly
  off-site backup of all clones.
- **YubiHSM token.** Single signing-key custody device. Mitigation : a
  documented HSM-recovery procedure + a backup-token in safe storage.

## 7. Material changes from prior version

This is version 1.0 — initial publication.

## 8. Approval

Approved by the Information Security Officer (founder), effective
2026-06-17. Acceptance recorded via the Git commit that promotes this
document from `drafting` to `1.0`.
