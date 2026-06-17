# ISO/IEC 27001:2022 readiness checklist — CarveTrace / Aryamind SARL

**Authored 2026-06-17. Internal document — honest state of every Annex A control.
Used to scope the gap-closure work before a Stage-1 certification audit
(target Q4 2026 → Q1 2027 certificate).**

This is a working document. Each control is marked one of :

- **✅ In place** — implemented, evidenced, and would survive an audit.
- **🟡 Partial** — implemented in spirit but missing documentation or formal evidence.
- **🔴 Gap** — not in place at all ; explicit work needed before audit.
- **⚪️ N/A** — control does not apply to our scope and we will exclude it.

## Scope of the ISMS

Information Security Management System scope :

- All Aryamind SARL business operations relating to the design, development,
  marketing, sale, support, and licensing of CarveTrace.
- All Aryamind SARL personnel (currently : Othman as founder ; future hires
  inherit the ISMS on day 1).
- All Aryamind SARL information assets (source code, customer contact data,
  contractual records, financial records, internal docs).
- All Aryamind SARL technology assets (laptops, SaaS accounts, hosting
  providers, code repositories).
- **Explicit exclusion** : customer-side CarveTrace deployments. Those are
  the Customer's information assets ; the Customer is the controller.
  Aryamind acts as processor only during contracted support sessions per the
  DPA.

Headquarters : Aryamind SARL, France.

## Clauses 4–10 (mandatory management-system requirements)

### Clause 4 — Context of the organization

| | Status | Notes |
|---|---|---|
| 4.1 Understanding the organization and its context | 🟡 Partial | Documented informally in COMMERCIALIZATION_ROADMAP.md + market briefs. Needs a formal "context document" before audit. |
| 4.2 Interested parties + their requirements | 🟡 Partial | Customers, regulators, sub-processors, hosting provider. Documented in DPA / Privacy Policy. A formal stakeholder register adds 1 page of work. |
| 4.3 Scope of the ISMS | 🟡 Partial | Drafted at the top of this document. Needs formal sign-off and publication. |
| 4.4 ISMS itself | 🔴 Gap | The set of documents constituting the ISMS doesn't exist as a formal corpus yet. Most of the constituent docs exist (this file, the DPA, the Privacy Policy, the incident runbook) but they need a top-level index + governance statement. |

### Clause 5 — Leadership

| | Status | Notes |
|---|---|---|
| 5.1 Leadership + commitment | ✅ In place | Founder is the leadership ; commitment is documented across the public security posture + this checklist. |
| 5.2 Policy | 🟡 Partial | Information Security Policy exists in spirit across SECURITY.md / Privacy Policy / DPA. Needs a single 2-page "Information Security Policy" document. |
| 5.3 Roles, responsibilities, authorities | 🟡 Partial | Single-founder. Roles are implicitly "everything is Othman." Needs explicit documentation, especially for the "approved authority" sign-off on sub-processor changes (currently informal). |

### Clause 6 — Planning

| | Status | Notes |
|---|---|---|
| 6.1.1 Actions to address risks + opportunities | 🟡 Partial | Risks are reasoned about in operations/INCIDENT_RUNBOOK.md and the threat model in docs/threat-model.md. Needs a single risk register table. |
| 6.1.2 Information security risk assessment | 🔴 Gap | Methodology not documented. Need a 1-page risk-assessment methodology with criteria (CIA × likelihood × impact, 1-5 scale, owner). |
| 6.1.3 Information security risk treatment | 🔴 Gap | Tied to 6.1.2 ; not done. Treatment register + Statement of Applicability follow. |
| 6.2 Information security objectives | 🔴 Gap | Need 3-5 SMART objectives (e.g. "zero Sev-1 incidents per 12-month period", "100% of high-risk findings remediated within 30 days"). |
| 6.3 Planning of changes | 🟡 Partial | Implicit in the COMMERCIALIZATION_ROADMAP and the per-repo branch / release model. Could be made explicit. |

### Clause 7 — Support

| | Status | Notes |
|---|---|---|
| 7.1 Resources | 🟡 Partial | Implicit. Document the budget + personnel allocation. |
| 7.2 Competence | ✅ In place | Founder competence demonstrable via the code. Needs documentation for the day a second person joins. |
| 7.3 Awareness | ⚪️ N/A | No personnel beyond the founder yet. Activate on first hire. |
| 7.4 Communication | ✅ In place | Internal : everything in writing in the umbrella repo. External : status page + customer-email cadence per the incident runbook. |
| 7.5 Documented information | 🟡 Partial | We have lots of documentation. We do not have a documented system for version control, retention, and disposal of ISMS records. Add 1 page. |

### Clause 8 — Operation

| | Status | Notes |
|---|---|---|
| 8.1 Operational planning + control | 🟡 Partial | Implicit across the incident runbook, release process, deploy workflows. Needs an "Operational Controls Catalog" cross-reference document. |
| 8.2 Information security risk assessment | 🔴 Gap | Tied to 6.1.2 ; gap by reference. |
| 8.3 Information security risk treatment | 🔴 Gap | Tied to 6.1.3 ; gap by reference. |

### Clause 9 — Performance evaluation

| | Status | Notes |
|---|---|---|
| 9.1 Monitoring + measurement | 🟡 Partial | Status page + weekly smoke + GitHub Actions canary. Needs a defined KPI set tied to the 6.2 objectives. |
| 9.2 Internal audit | 🔴 Gap | Not yet conducted. Need a 12-month plan + first internal audit before external Stage-1. |
| 9.3 Management review | 🔴 Gap | Need a documented quarterly management-review meeting + minutes, even if it's just the founder writing them down. |

### Clause 10 — Improvement

| | Status | Notes |
|---|---|---|
| 10.1 Continual improvement | 🟡 Partial | Implicit in the per-session roadmap updates. Make it formal. |
| 10.2 Nonconformity + corrective action | 🔴 Gap | No formal nonconformity register or corrective-action process. Add a 1-page procedure. |

## Annex A (2022, 93 controls in 4 themes)

### A.5 — Organizational controls (37)

| Ref | Title | Status | Notes |
|---|---|---|---|
| A.5.1  | Information security policies                                  | 🟡 | Spirit yes ; formal policy doc no. |
| A.5.2  | Information security roles + responsibilities                  | 🟡 | Single-founder ; documented in 5.3 above. |
| A.5.3  | Segregation of duties                                          | ⚪️ | N/A at single-founder ; activate at second hire. |
| A.5.4  | Management responsibilities                                    | ✅ | Self-evident. |
| A.5.5  | Contact with authorities                                       | 🟡 | We know CNIL contact channels. Document the playbook for "regulator inquires" + "law-enforcement request". |
| A.5.6  | Contact with special-interest groups                           | 🟡 | We follow ENISA / NIS-CSIRT advisories informally. Subscribe formally. |
| A.5.7  | Threat intelligence                                            | 🟡 | Same as A.5.6 + we monitor security@aryamind.com. Could be formalized. |
| A.5.8  | Information security in project management                     | 🟡 | Per-session roadmap + commits-with-rationale. Formalize the "security review at each phase" step. |
| A.5.9  | Inventory of information + other assets                        | 🔴 | Need an asset inventory. Currently implicit. |
| A.5.10 | Acceptable use of information + other assets                   | 🔴 | Need a 1-page AUP for any future hires. |
| A.5.11 | Return of assets                                               | ⚪️ | N/A pre-first-hire. |
| A.5.12 | Classification of information                                  | 🟡 | Implicit (public / internal / customer-confidential). Document the scheme. |
| A.5.13 | Labelling of information                                       | 🔴 | Not done. Add a `[CONFIDENTIAL]` header convention or similar. |
| A.5.14 | Information transfer                                           | ✅ | DPA + Privacy Policy cover external transfers ; internal transfers are inherently single-user. |
| A.5.15 | Access control                                                 | 🟡 | MFA on all accounts ; documented per-system. Formalize the access-control policy. |
| A.5.16 | Identity management                                            | ✅ | Single founder ; OIDC + MFA on all SaaS. |
| A.5.17 | Authentication information                                     | ✅ | Password manager mandated ; documented. |
| A.5.18 | Access rights                                                  | 🟡 | Implicit. Document the periodic review process. |
| A.5.19 | Information security in supplier relationships                 | ✅ | DPAs with Cloudflare, OVHcloud, GitHub. Documented. |
| A.5.20 | Addressing information security within supplier agreements     | ✅ | Same. |
| A.5.21 | Managing information security in ICT supply chain              | 🟡 | We pin dependencies. Document the supply-chain risk-assessment process. |
| A.5.22 | Monitoring, review + change management of supplier services    | 🔴 | No formal annual supplier review. Add 1 calendar entry per supplier. |
| A.5.23 | Information security for use of cloud services                 | ✅ | Documented in SECURITY page + DPA Annex III. |
| A.5.24 | Information security incident management planning              | ✅ | INCIDENT_RUNBOOK.md. |
| A.5.25 | Assessment + decision on information security events           | ✅ | Severity ladder in INCIDENT_RUNBOOK.md. |
| A.5.26 | Response to information security incidents                     | ✅ | Same. |
| A.5.27 | Learning from information security incidents                   | ✅ | Post-mortem template in INCIDENT_RUNBOOK.md. |
| A.5.28 | Collection of evidence                                         | 🟡 | Implicit (commits + incident files). Document the chain of custody. |
| A.5.29 | Information security during disruption                         | 🟡 | Disaster scenarios in INCIDENT_RUNBOOK.md. Add a BCP doc. |
| A.5.30 | ICT readiness for business continuity                          | 🟡 | Same. |
| A.5.31 | Legal, statutory, regulatory + contractual requirements        | ✅ | DPA + Privacy + Terms + LICENSING. |
| A.5.32 | Intellectual property rights                                   | ✅ | LICENSING.md. |
| A.5.33 | Protection of records                                          | 🟡 | Retention schedule in Privacy Policy ; needs internal-record retention schedule too. |
| A.5.34 | Privacy + protection of PII                                    | ✅ | Privacy Policy + DPA + privacy-by-design product. |
| A.5.35 | Independent review of information security                     | 🔴 | Need an external independent review. Pen-test prep (PEN_TEST_PREP.md) is the path. |
| A.5.36 | Compliance with policies, rules + standards                    | 🔴 | Need a self-audit procedure. |
| A.5.37 | Documented operating procedures                                | 🟡 | INCIDENT_RUNBOOK.md + commit conventions. Document more. |

### A.6 — People controls (8)

| Ref | Title | Status | Notes |
|---|---|---|---|
| A.6.1 | Screening                                       | ⚪️ | N/A pre-first-hire. Establish before. |
| A.6.2 | Terms + conditions of employment                | ⚪️ | Same. |
| A.6.3 | Information security awareness, education, training | ⚪️ | Same. |
| A.6.4 | Disciplinary process                            | ⚪️ | Same. |
| A.6.5 | Responsibilities after termination or change of employment | ⚪️ | Same. |
| A.6.6 | Confidentiality + non-disclosure agreements     | ✅ | All commercial contracts include NDA terms. Documented. |
| A.6.7 | Remote working                                  | 🟡 | Founder remote-by-default. Document the controls (VPN if needed, secure-network requirements). |
| A.6.8 | Information security event reporting            | ✅ | INCIDENT_RUNBOOK + security@aryamind.com. |

### A.7 — Physical controls (14)

Most of these don't apply at our scale (no office, no data center). Document the
"home office" controls applicable to the founder's workspace.

| Ref | Title | Status | Notes |
|---|---|---|---|
| A.7.1 | Physical security perimeters                    | 🟡 | Home office. Document the workspace security baseline. |
| A.7.2 | Physical entry                                  | 🟡 | Same. |
| A.7.3 | Securing offices, rooms + facilities            | 🟡 | Same. |
| A.7.4 | Physical security monitoring                    | ⚪️ | N/A at home-office scale. |
| A.7.5 | Protecting against physical + environmental threats | 🟡 | Home insurance, backup power. Document. |
| A.7.6 | Working in secure areas                         | 🟡 | Same. |
| A.7.7 | Clear desk + clear screen                       | ✅ | Standard practice. Documented. |
| A.7.8 | Equipment siting + protection                   | ✅ | Same. |
| A.7.9 | Security of assets off-premises                 | 🟡 | Laptop is the off-premises asset. Document the controls (encryption, find-my, remote wipe). |
| A.7.10 | Storage media                                  | 🟡 | All disk encrypted. Document storage-media disposal. |
| A.7.11 | Supporting utilities                           | ⚪️ | N/A at home-office scale. |
| A.7.12 | Cabling security                               | ⚪️ | N/A. |
| A.7.13 | Equipment maintenance                          | 🟡 | Personal. Document. |
| A.7.14 | Secure disposal or re-use of equipment         | 🟡 | Document the process. |

### A.8 — Technological controls (34)

The dense bit. Most of these are partially in place because we build a security
product ; documentation is the gap.

| Ref | Title | Status | Notes |
|---|---|---|---|
| A.8.1  | User endpoint devices                           | ✅ | Full-disk encryption + auto-patching + EDR-equivalent. Document. |
| A.8.2  | Privileged access rights                        | ✅ | MFA-mandatory + audit log on production-access break-glass. Document. |
| A.8.3  | Information access restriction                  | ✅ | RBAC on operator UI ; documented in auth-deployment-guide.md. |
| A.8.4  | Access to source code                           | ✅ | Branch protection on main ; required reviews ; signed commits encouraged. |
| A.8.5  | Secure authentication                           | ✅ | OIDC + MFA everywhere. |
| A.8.6  | Capacity management                             | 🟡 | Single-instance scale ; document the capacity model. |
| A.8.7  | Protection against malware                      | ✅ | OS-level + endpoint protection. Document. |
| A.8.8  | Management of technical vulnerabilities         | 🟡 | SCA + manual review. Document the SLA per severity. |
| A.8.9  | Configuration management                        | 🟡 | Git-controlled. Document the policy. |
| A.8.10 | Information deletion                            | 🟡 | Retention + deletion in Privacy Policy. Extend to internal records. |
| A.8.11 | Data masking                                    | 🟡 | Privacy-by-design at protocol layer. Document the policy formally. |
| A.8.12 | Data leakage prevention                         | 🔴 | No formal DLP. Acceptable at scale ; document the rationale. |
| A.8.13 | Information backup                              | 🟡 | Git is the backup of source ; docs are backed up via repo. Document. |
| A.8.14 | Redundancy of information processing facilities | 🟡 | Cloudflare + alternative deploy targets (per INCIDENT_RUNBOOK). Document. |
| A.8.15 | Logging                                         | ✅ | GitHub audit log + production-access break-glass log. Document. |
| A.8.16 | Monitoring activities                           | 🟡 | Status page + weekly smoke. Formalize. |
| A.8.17 | Clock synchronization                           | ✅ | NTP everywhere. |
| A.8.18 | Use of privileged utility programs              | ✅ | None in production. Document. |
| A.8.19 | Installation of software on operational systems | ✅ | Single founder ; documented. |
| A.8.20 | Network security                                | 🟡 | Cloudflare WAF + per-endpoint TLS. Document. |
| A.8.21 | Security of network services                    | ✅ | TLS 1.2+ everywhere ; documented. |
| A.8.22 | Segregation of networks                         | ⚪️ | N/A at home-office scale. |
| A.8.23 | Web filtering                                   | ⚪️ | N/A at single-founder scale. |
| A.8.24 | Use of cryptography                             | ✅ | Full crypto-choices documented in /security and security-overview.md. |
| A.8.25 | Secure development life cycle                   | ✅ | Per-session roadmap + commit rationale + cross-impl harness. |
| A.8.26 | Application security requirements               | ✅ | Same. |
| A.8.27 | Secure system architecture + engineering principles | ✅ | Documented in architecture.md + threat-model.md. |
| A.8.28 | Secure coding                                   | ✅ | Spotless + checkstyle + per-language linters. |
| A.8.29 | Security testing in development + acceptance    | ✅ | Cross-impl harness + unit + integration. |
| A.8.30 | Outsourced development                          | ⚪️ | N/A. |
| A.8.31 | Separation of development, test + production environments | ✅ | Documented. |
| A.8.32 | Change management                               | ✅ | Git + status page changelog. |
| A.8.33 | Test information                                | ✅ | Synthetic test data only. |
| A.8.34 | Protection of information systems during audit testing | ✅ | Standard. |

## Summary

| Category | ✅ | 🟡 | 🔴 | ⚪️ |
|---|---|---|---|---|
| Clauses 4-10 | 4 | 13 | 9 | 1 |
| A.5 (Org)    | 13 | 16 | 7 | 1 |
| A.6 (People) | 2 | 1 | 0 | 5 |
| A.7 (Phys)   | 2 | 8 | 0 | 4 |
| A.8 (Tech)   | 19 | 14 | 1 | 4 |
| **TOTAL**    | **40** | **52** | **17** | **15** |

40 of 124 items fully in place. 52 partial (= documentation needed). 17 gaps to
close. 15 N/A at our scale.

The path to Stage-1 audit-ready : convert the 52 partials to ✅ + close the 17
gaps. Realistic effort : 6-8 weeks at one focused day per week.

## Recommended sequence

1. **Week 1** — Write the 5 missing top-level docs : Information Security
   Policy, Risk Assessment Methodology, Statement of Applicability, ISMS
   Index, Asset Inventory. These unlock the rest.
2. **Week 2** — Risk register + risk-treatment plan + objectives + KPIs.
3. **Week 3** — A.5 gaps (asset labelling, AUP, supplier review cadence,
   internal-audit plan).
4. **Week 4** — A.7 + A.6 documentation (home-office workspace baseline,
   future-hire onboarding policy).
5. **Week 5** — A.8 documentation (formalize each "partial" into a
   1-paragraph control statement).
6. **Week 6** — Conduct the first internal audit. Document findings.
   Remediate.
7. **Week 7** — Management review meeting. Minutes published.
8. **Week 8** — Engage external auditor for Stage-1.

## Auditor selection — shortlist

EU-resident certification bodies competent for ISO 27001:2022 (and able to
add 42001 once ready) :

| Body | EU office | Reputation | Approx. cost (Stage 1+2, 124-control scope, single site) |
|---|---|---|---|
| **CertX** | Switzerland (EU/EEA gateway) | First AIGP to certify ISO 42001 for a product (Modulos, May 2026). Strong AI-product focus. | €12K–€20K |
| **BSI** | UK + EU offices | Premium brand ; safe for procurement. | €18K–€30K |
| **TÜV Süd** | Germany | German-procurement-favorite ; very thorough. | €15K–€25K |
| **DNV** | Norway / EU | Industrial-grade reputation ; less common for software. | €15K–€25K |
| **AENOR** | Spain | Strong in Iberia + LatAm. | €10K–€18K |
| **Bureau Veritas** | France | French-procurement-favorite ; SARL-friendly. | €12K–€20K |

Default recommendation : Bureau Veritas (French legal-entity match, French-
language audit) for ISO 27001, then evaluate CertX for the ISO 42001 add-on
based on Modulos's experience.
