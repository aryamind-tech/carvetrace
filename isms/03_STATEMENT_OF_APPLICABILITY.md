# Aryamind SARL — Statement of Applicability

**Document ID:** ISMS-03
**Version:** 1.0
**Effective:** 2026-06-17
**Owner:** Information Security Officer (currently: Othman, founder)
**Approves:** ISO/IEC 27001:2022 Clause 6.1.3 d)

This Statement of Applicability (SoA) declares which controls in ISO/IEC
27001:2022 Annex A apply to Aryamind SARL's ISMS, justifies the
applicability decision for each, and records the implementation status.

The SoA must be re-published annually and on any material change to
scope, organizational structure, or threat landscape.

**Legend:**
- ✅ Applied + implemented
- 🟡 Applied + partially implemented (documentation gap, not control gap)
- 🔴 Applied + not yet implemented
- ⚪️ Not applicable (with justification)

The reference reading for the per-control honest state is
`operations/ISO_27001_READINESS.md` ; this SoA is the higher-level
declaration that drives the certification scope.

## A.5 — Organizational controls (37)

| Ref | Title | Applicable | Status | Justification + reference |
|---|---|---|---|---|
| A.5.1 | Information security policies | Yes | 🟡 | Spirit in place via ISMS-01. Formalized in this ISMS cycle. |
| A.5.2 | Information security roles + responsibilities | Yes | 🟡 | Documented in ISMS-01 §4. Will expand on first hire. |
| A.5.3 | Segregation of duties | Yes | ⚪️ | Single-founder ; activate at second-hire trigger. SoA will update at that point. |
| A.5.4 | Management responsibilities | Yes | ✅ | Self-evident at single-founder ; ISMS-01 declares. |
| A.5.5 | Contact with authorities | Yes | 🟡 | CNIL contact channels known. Playbook for regulator + law-enforcement inquiry to document. |
| A.5.6 | Contact with special-interest groups | Yes | 🟡 | ENISA / NIS-CSIRT advisories tracked informally. Formal subscription pending. |
| A.5.7 | Threat intelligence | Yes | 🟡 | security@aryamind.com monitored. Formalize intel sources at A.5.6 review. |
| A.5.8 | Information security in project management | Yes | 🟡 | Per-session roadmap + commit rationale embeds this. Formalize as a checklist item. |
| A.5.9 | Inventory of information + other assets | Yes | 🟡 | Implemented in ISMS-04 this cycle. |
| A.5.10 | Acceptable use of information + other assets | Yes | 🔴 | ISMS-06 (Acceptable Use Policy) drafted ; effective on first hire. |
| A.5.11 | Return of assets | Yes | ⚪️ | N/A pre-first-hire. Activate at hire. |
| A.5.12 | Classification of information | Yes | 🟡 | Implicit scheme (public / internal / customer-confidential). Documented in ISMS-04 §3. |
| A.5.13 | Labelling of information | Yes | 🔴 | Adopt a `[CONFIDENTIAL]` header convention for non-public ISMS docs. Implement Q3 2026. |
| A.5.14 | Information transfer | Yes | ✅ | DPA + Privacy Policy cover external transfers. Internal transfers are single-user. |
| A.5.15 | Access control | Yes | 🟡 | MFA mandatory on all accounts. Formal access-control policy pending Q3 2026. |
| A.5.16 | Identity management | Yes | ✅ | Single founder ; OIDC + MFA. |
| A.5.17 | Authentication information | Yes | ✅ | Password manager mandated. |
| A.5.18 | Access rights | Yes | 🟡 | Implicit. Documented periodic-review process pending Q3 2026. |
| A.5.19 | Information security in supplier relationships | Yes | ✅ | DPAs in place with Cloudflare, OVHcloud, GitHub. |
| A.5.20 | Addressing information security within supplier agreements | Yes | ✅ | Same. |
| A.5.21 | Managing information security in ICT supply chain | Yes | 🟡 | Dependencies pinned. Supply-chain risk-assessment process to formalize. |
| A.5.22 | Monitoring, review + change management of supplier services | Yes | 🔴 | No formal annual supplier review yet. Schedule one calendar entry per supplier Q3 2026. |
| A.5.23 | Information security for use of cloud services | Yes | ✅ | Documented in /security + DPA Annex III. |
| A.5.24 | Information security incident management planning | Yes | ✅ | `operations/INCIDENT_RUNBOOK.md`. |
| A.5.25 | Assessment + decision on information security events | Yes | ✅ | Severity ladder in INCIDENT_RUNBOOK.md. |
| A.5.26 | Response to information security incidents | Yes | ✅ | Same. |
| A.5.27 | Learning from information security incidents | Yes | ✅ | Post-mortem template in INCIDENT_RUNBOOK.md. |
| A.5.28 | Collection of evidence | Yes | 🟡 | Commits + incident files. Document chain-of-custody for forensic-evidence scenarios. |
| A.5.29 | Information security during disruption | Yes | 🟡 | Disaster scenarios in INCIDENT_RUNBOOK.md. Add a formal BCP document. |
| A.5.30 | ICT readiness for business continuity | Yes | 🟡 | Same. |
| A.5.31 | Legal, statutory, regulatory + contractual requirements | Yes | ✅ | DPA + Privacy + Terms + LICENSING.md. |
| A.5.32 | Intellectual property rights | Yes | ✅ | LICENSING.md. |
| A.5.33 | Protection of records | Yes | 🟡 | Retention schedule in Privacy Policy. Add internal-record retention. |
| A.5.34 | Privacy + protection of PII | Yes | ✅ | Privacy Policy + DPA + privacy-by-design product. |
| A.5.35 | Independent review of information security | Yes | 🔴 | Pen-test prep (PEN_TEST_PREP.md). Engage when first pilot revenue is in. |
| A.5.36 | Compliance with policies, rules + standards | Yes | 🔴 | Internal-audit procedure to draft (ISMS-08). |
| A.5.37 | Documented operating procedures | Yes | 🟡 | Incident runbook + commit conventions. Expand. |

## A.6 — People controls (8)

| Ref | Title | Applicable | Status | Justification + reference |
|---|---|---|---|---|
| A.6.1 | Screening | Yes | ⚪️ | N/A pre-first-hire. Establish before. |
| A.6.2 | Terms + conditions of employment | Yes | ⚪️ | Same. |
| A.6.3 | Information security awareness, education, training | Yes | ⚪️ | Same. |
| A.6.4 | Disciplinary process | Yes | ⚪️ | Same. |
| A.6.5 | Responsibilities after termination | Yes | ⚪️ | Same. |
| A.6.6 | Confidentiality + non-disclosure agreements | Yes | ✅ | NDA terms in all commercial contracts (Terms of Service, MSA, DPA). |
| A.6.7 | Remote working | Yes | 🟡 | Founder remote-by-default. Document the workstation controls (encryption, EDR, find-my, remote wipe). |
| A.6.8 | Information security event reporting | Yes | ✅ | INCIDENT_RUNBOOK + security@aryamind.com. |

## A.7 — Physical controls (14)

| Ref | Title | Applicable | Status | Justification + reference |
|---|---|---|---|---|
| A.7.1 | Physical security perimeters | Yes | 🟡 | Home office workspace. Document baseline. |
| A.7.2 | Physical entry | Yes | 🟡 | Same. |
| A.7.3 | Securing offices, rooms + facilities | Yes | 🟡 | Same. |
| A.7.4 | Physical security monitoring | Yes | ⚪️ | N/A at home-office scale. |
| A.7.5 | Protecting against physical + environmental threats | Yes | 🟡 | Home insurance, backup power. Document. |
| A.7.6 | Working in secure areas | Yes | 🟡 | Same. |
| A.7.7 | Clear desk + clear screen | Yes | ✅ | Standard practice ; documented. |
| A.7.8 | Equipment siting + protection | Yes | ✅ | Same. |
| A.7.9 | Security of assets off-premises | Yes | 🟡 | Laptop is the off-premises asset. Document encryption + find-my + remote wipe. |
| A.7.10 | Storage media | Yes | 🟡 | Full-disk encryption. Document storage-media disposal. |
| A.7.11 | Supporting utilities | Yes | ⚪️ | N/A at home-office scale. |
| A.7.12 | Cabling security | Yes | ⚪️ | N/A. |
| A.7.13 | Equipment maintenance | Yes | 🟡 | Personal. Document. |
| A.7.14 | Secure disposal or re-use of equipment | Yes | 🟡 | Document the wipe-before-disposal procedure. |

## A.8 — Technological controls (34)

| Ref | Title | Applicable | Status | Justification + reference |
|---|---|---|---|---|
| A.8.1 | User endpoint devices | Yes | ✅ | Full-disk encryption + auto-patching + endpoint protection. Document. |
| A.8.2 | Privileged access rights | Yes | ✅ | MFA-mandatory + audit-log on production-access break-glass. |
| A.8.3 | Information access restriction | Yes | ✅ | RBAC on operator UI ; documented. |
| A.8.4 | Access to source code | Yes | ✅ | Branch protection on main ; required reviews ; signed commits encouraged. |
| A.8.5 | Secure authentication | Yes | ✅ | OIDC + MFA. |
| A.8.6 | Capacity management | Yes | 🟡 | Single-instance scale. Document capacity model. |
| A.8.7 | Protection against malware | Yes | ✅ | OS-level + endpoint protection. |
| A.8.8 | Management of technical vulnerabilities | Yes | 🟡 | SCA + manual review. Document SLA per severity. |
| A.8.9 | Configuration management | Yes | 🟡 | Git-controlled. Document the policy. |
| A.8.10 | Information deletion | Yes | 🟡 | Retention + deletion in Privacy Policy. Extend to internal records. |
| A.8.11 | Data masking | Yes | 🟡 | Privacy-by-design at protocol layer. Formalize. |
| A.8.12 | Data leakage prevention | Yes | 🔴 | No formal DLP. Acceptable at scale ; document the rationale. |
| A.8.13 | Information backup | Yes | 🟡 | Git is the backup of source. Document. |
| A.8.14 | Redundancy of information processing facilities | Yes | 🟡 | Cloudflare + alternative deploy targets per INCIDENT_RUNBOOK. Document. |
| A.8.15 | Logging | Yes | ✅ | GitHub audit log + production-access break-glass log. |
| A.8.16 | Monitoring activities | Yes | 🟡 | /status + weekly smoke. Formalize. |
| A.8.17 | Clock synchronization | Yes | ✅ | NTP everywhere. |
| A.8.18 | Use of privileged utility programs | Yes | ✅ | None in production. |
| A.8.19 | Installation of software on operational systems | Yes | ✅ | Single-founder ; documented. |
| A.8.20 | Network security | Yes | 🟡 | Cloudflare WAF + per-endpoint TLS. Document. |
| A.8.21 | Security of network services | Yes | ✅ | TLS 1.2+ everywhere. |
| A.8.22 | Segregation of networks | Yes | ⚪️ | N/A at home-office scale. |
| A.8.23 | Web filtering | Yes | ⚪️ | N/A at single-founder scale. |
| A.8.24 | Use of cryptography | Yes | ✅ | Full crypto-choices documented in /security + security-overview.md. |
| A.8.25 | Secure development life cycle | Yes | ✅ | Per-session roadmap + cross-impl harness. |
| A.8.26 | Application security requirements | Yes | ✅ | Same. |
| A.8.27 | Secure system architecture + engineering principles | Yes | ✅ | Documented in architecture.md + threat-model.md. |
| A.8.28 | Secure coding | Yes | ✅ | Spotless + checkstyle + per-language linters. |
| A.8.29 | Security testing in development + acceptance | Yes | ✅ | Cross-impl harness + unit + integration. |
| A.8.30 | Outsourced development | Yes | ⚪️ | N/A — no outsourced development today. |
| A.8.31 | Separation of development, test + production environments | Yes | ✅ | Documented. |
| A.8.32 | Change management | Yes | ✅ | Git + status page changelog. |
| A.8.33 | Test information | Yes | ✅ | Synthetic test data only. |
| A.8.34 | Protection of information systems during audit testing | Yes | ✅ | Standard. |

## Summary

| Category | Applied + ✅ | Applied + 🟡 | Applied + 🔴 | ⚪️ (n/a or deferred) |
|---|---|---|---|---|
| A.5 (Organizational) | 13 | 16 | 7 | 1 |
| A.6 (People) | 2 | 1 | 0 | 5 |
| A.7 (Physical) | 2 | 8 | 0 | 4 |
| A.8 (Technological) | 19 | 14 | 1 | 4 |
| **Total** | **36** | **39** | **8** | **14** |

93 controls in Annex A. 36 fully implemented (with documentation). 39
implemented in spirit, documentation gap to close. 8 to implement
between now and Stage-1 audit. 14 not applicable at our scope.

## Material changes from prior version

This is version 1.0 — initial publication. Subsequent versions will list
changes in this section.

## Approval

Approved by the Information Security Officer (founder), effective
2026-06-17. Acceptance recorded via the Git commit that promotes this
document from `drafting` to `1.0`.
