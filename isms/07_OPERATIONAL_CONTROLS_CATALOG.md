# Aryamind SARL — Operational Controls Catalog

**Document ID:** ISMS-07
**Version:** 1.0 (draft)
**Effective:** 2026-06-17
**Owner:** Information Security Officer (currently: Othman, founder)
**Approves:** ISO/IEC 27001:2022 Clause 8.1

This catalog cross-references every operational security control to the
document that implements it, the Annex A control it satisfies, and the
audit artifact that evidences it. The catalog exists so that during a
Stage-2 audit an auditor can navigate from any Annex A row in the SoA
to the actual operational implementation in one click.

## How to read this catalog

| Column | Meaning |
|---|---|
| Control | Short name. |
| Annex A | Mapped Annex A reference. |
| Implementation document | The canonical source. |
| Audit artifact(s) | What evidence an auditor samples. |
| Owner | The role accountable. |
| Cadence | How often the control runs / is reviewed. |

---

## 1. Access management

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Mandatory MFA on all SaaS accounts | A.5.16, A.5.17, A.8.5 | ISMS-04 §2 + IAM provider config | IAM provider audit log + screenshot of MFA-enforcement policy | ISO | Continuous, reviewed quarterly |
| Hardware-key (YubiKey) for high-value accounts | A.8.5 | ISMS-04 §1.2 (HIGHLY CONFIDENTIAL custody) | Inventory of hardware keys + accounts they protect | ISO | Continuous |
| Branch protection on `main` of every commercial repository | A.8.4 | GitHub branch-protection config | GitHub branch-protection rule export | ISO | Continuous |
| Required-review on protected branches | A.8.4 | Same | Same | ISO | Continuous |
| Production access via break-glass (no standing prod creds) | A.8.2 | Implicit ; document Q3 2026 | Break-glass log entries (when used) | ISO | Reviewed monthly |
| Periodic access-rights review | A.5.18 | TBD Q3 2026 | List of accounts × rights, dated | ISO | Quarterly |

## 2. Cryptography + key management

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| ECDSA P-256 + RFC 6979 deterministic signatures | A.8.24 | docs/security-overview.md + product code | Cross-impl conformance harness output | ISO | Every release |
| SHA-256 hashes on all chain construction | A.8.24 | Same | Same | ISO | Every release |
| Signing key custody on HSM | A.8.24 + A.5.17 | ISMS-04 §1.2 + ISMS-05 R-002 | HSM inventory + access log | ISO | Continuous |
| RFC 3161 TSA anchoring | A.8.24 + A.8.17 | docs/tsa-anchoring-guide.md + product code | Anchor coverage report | ISO + Customer | Per Customer deployment |
| Cross-implementation verifier parity | A.8.29 | CI workflow `WASM cross-impl conformance` | GitHub Actions run history | ISO | Every release |

## 3. Software supply chain

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Maven / Cargo / npm dependency pinning | A.5.21, A.8.9 | Each repo's `pom.xml` / `Cargo.lock` / `package-lock.json` | The lockfiles themselves | ISO | Every commit |
| Static composition analysis (SCA) | A.8.8 | TBD Q4 2026 (formalize SLA per severity) | SCA tool output | ISO | Monthly |
| Released artifacts built from tagged commits | A.8.32 | docs/sample-release-checklist + Git tags | Git tag → build artifact mapping | ISO | Every release |
| Quarterly dependency-graph audit (orphan / abandoned packages) | A.5.21 | TBD Q4 2026 | Audit notes per quarter | ISO | Quarterly |
| Cross-impl conformance canary blocks release on divergence | A.8.29, A.8.32 | GitHub Actions workflow | Canary-fail blocking history | ISO | Every release |

## 4. Logging + monitoring

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| GitHub audit log review | A.8.15 | TBD Q3 2026 (formalize review cadence) | Monthly review log | ISO | Monthly |
| Production-access break-glass log | A.8.2, A.8.15 | TBD Q3 2026 | Break-glass log entries | ISO | Reviewed monthly |
| Status page weekly smoke test | A.5.24, A.8.16 | operations/INCIDENT_RUNBOOK.md §"Detection" | Status-page change history + commit log | ISO | Weekly |
| Customer-side support inbox monitored | A.5.24, A.8.16 | INCIDENT_RUNBOOK.md §"Detection" | Inbox SLA records | ISO | Continuous (EU business hours) |

## 5. Incident handling

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Severity ladder (Sev-1 / Sev-2 / Sev-3) | A.5.25 | operations/INCIDENT_RUNBOOK.md §"Severity ladder" | Per-incident severity classification | Incident Commander | Per incident |
| Customer email on Sev-1 within 60 min | A.5.26 | INCIDENT_RUNBOOK.md §"Response" | Email send records | Incident Commander | Per Sev-1 |
| Status page update on Sev-1 within 15 min | A.5.26 | INCIDENT_RUNBOOK.md §"Response" | Git commit on src/pages/status.astro | Incident Commander | Per Sev-1 |
| Post-mortem within 5 business days of Sev-1/Sev-2 closure | A.5.27 | INCIDENT_RUNBOOK.md §"Post-mortem" + template | Per-incident file under operations/incidents/ | Incident Commander | Per Sev-1/Sev-2 |
| Pre-decided disaster scenarios | A.5.29, A.5.30 | INCIDENT_RUNBOOK.md §"Disaster scenarios — pre-decided" | The runbook entries themselves | ISO | Reviewed annually |

## 6. Vulnerability + change management

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Vulnerability disclosure inbox (security@aryamind.com) | A.5.7, A.6.8 | carvetrace.com/security §"Vulnerability disclosure" | Inbox monitoring + acknowledgment records | ISO | Continuous |
| 2-business-day acknowledgment of reports | A.5.7 | Same | Acknowledgment timestamps | ISO | Per report |
| Triage within 5 business days | A.8.8 | Same | Triage notes | ISO | Per report |
| Default 90-day disclosure timeline | A.5.7 | Same | Per-report timeline records | ISO | Per report |
| Annual third-party pen-test | A.5.35 | operations/PEN_TEST_PREP.md | Pen-test report + remediation re-test | ISO | Annual, when funded |

## 7. Privacy + data handling

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Zero-analytics on marketing site + verifier | A.8.11, A.5.34 | carvetrace-site/src/layouts/Base.astro (CSP) + carvetrace-site/src/pages/legal/privacy.astro | CSP + site code | DPO | Continuous |
| Sub-processor list maintained in DPA Annex III | A.5.19 | carvetrace.com/legal/dpa | The DPA itself + 30-day notice records | DPO | Continuous, reviewed on change |
| Customer support session deletion after closure | A.5.34, A.8.10 | DPA §3.2 + INCIDENT_RUNBOOK §"Response" | Deletion confirmation emails | DPO | Per session |
| Data subject rights handling | A.5.34 | carvetrace.com/legal/privacy §9 | DSR ticket records | DPO | Per request |
| Retention schedule | A.5.33, A.8.10 | Privacy Policy §8 + ISMS-04 §1.2 | Retention enforcement records | DPO | Quarterly review |
| 48-hour breach notification to Customer | A.5.24 | DPA §9 | Breach notification records (when triggered) | DPO | Per breach |

## 8. Supplier + sub-processor management

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Signed DPA with each sub-processor | A.5.19, A.5.20 | DPA Annex III | DPAs themselves | DPO | Continuous |
| 30-day customer notice on sub-processor change | A.5.22 | Privacy Policy §6 + DPA §7 | Notice records | DPO | Per change |
| Annual supplier review | A.5.22 | TBD Q3 2026 (one calendar entry per supplier) | Review notes | ISO | Annual (June) |
| Sub-processor financial / operational health check | A.5.22 | TBD Q3 2026 | Health-check records | ISO | Quarterly |

## 9. Software development lifecycle

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Static analysis on every commit | A.8.28 | Each repo's CI workflow (spotless + checkstyle + linters) | CI pass/fail history | ISO | Every commit |
| Unit + integration test gating | A.8.29 | Each repo's CI workflow | Test-run history | ISO | Every commit |
| Threat-modeling documented | A.8.27 | docs/threat-model.md | The document itself | ISO | Reviewed annually |
| Architecture documentation maintained | A.8.27 | docs/architecture.md | Same | ISO | Reviewed annually |
| Schema-hash discrimination at proto layer | A.8.27, A.8.32 | proto definitions + verifier code | Schema-hash registry | ISO | Continuous |

## 10. Endpoint + workstation security

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Full-disk encryption on every workstation | A.8.1 | Workstation policy (TBD Q3 2026) | OS-level FDE status | ISO | Continuous |
| Endpoint protection (EDR-equivalent) | A.8.7 | Same | EDR-platform reports | ISO | Continuous |
| Automated OS patching | A.8.1, A.8.8 | Same | Patching status | ISO | Continuous (weekly window) |
| Password manager mandated | A.5.17 | Workstation policy | 1Password vault inventory | ISO | Continuous |
| Pre-travel checklist | A.6.7, A.7.9 | TBD Q3 2026 | Per-travel checklist completion | ISO | Per trip |
| Quarterly phishing-simulation self-test | A.6.3, A.5.7 | TBD Q4 2026 | Self-test records | ISO | Quarterly |

## 11. Customer-facing communication + commitments

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Privacy Policy published + maintained | A.5.34 | carvetrace.com/legal/privacy | Site URL + Git history | DPO | Reviewed annually |
| Terms of Service published + maintained | A.5.31 | carvetrace.com/legal/terms | Same | ISO | Reviewed annually |
| DPA published + maintained | A.5.31, A.5.34 | carvetrace.com/legal/dpa | Same | DPO | Reviewed annually |
| Security page published + maintained | A.5.31 | carvetrace.com/security | Same | ISO | Reviewed annually |
| Status page published + maintained | A.5.24, A.8.16 | carvetrace.com/status | Same | ISO | Continuous (operator-curated) |
| Trust center published + maintained | A.5.31 | carvetrace.com/trust | Same | ISO | Reviewed annually |
| Vendor questionnaire response SLA (5 business days) | A.5.7 | carvetrace.com/trust §"Vendor questionnaires" | Per-questionnaire response records | ISO | Per request |

## 12. Business continuity

| Control | Annex A | Implementation document | Audit artifact(s) | Owner | Cadence |
|---|---|---|---|---|---|
| Failover deploy targets pre-tested | A.5.29, A.5.30, A.8.14 | INCIDENT_RUNBOOK.md §"Disaster scenarios" | Quarterly failover dry-run records | ISO | Quarterly (target Q3 2026 onward) |
| Source-code backup off-site | A.8.13 | TBD Q3 2026 | Backup verification reports | ISO | Weekly |
| HSM-recovery procedure documented + tested | A.8.13, A.8.24 | TBD Q3 2026 | Recovery test records | ISO | Annual |

---

## Cross-reference index

For an auditor with a specific Annex A control in hand, the index below
takes you directly to the row :

- **A.5.1** : §11 (Privacy/Terms/DPA/Security/Status/Trust)
- **A.5.2** : §1 (Mandatory MFA)
- **A.5.7** : §11 (Vendor questionnaire), §6 (Vuln disclosure)
- **A.5.15-A.5.18** : §1 (Access management)
- **A.5.19-A.5.22** : §8 (Supplier management)
- **A.5.24-A.5.27** : §5 (Incident handling)
- **A.5.29-A.5.30** : §12 (Business continuity)
- **A.5.34** : §7 (Privacy + data handling)
- **A.5.35** : §6 (Annual pen-test)
- **A.6.3, A.6.7-A.6.8** : §10 (Endpoint), §5 (Incident reporting)
- **A.7.9** : §10 (Pre-travel checklist)
- **A.8.1-A.8.5** : §10 (Endpoint), §1 (Access)
- **A.8.7-A.8.8** : §6 (Vuln management), §10 (EDR)
- **A.8.9-A.8.16** : §4 (Logging), §3 (Supply chain), §7 (Data handling), §12 (BCP)
- **A.8.17** : §2 (Cryptography)
- **A.8.24** : §2 (Cryptography)
- **A.8.25-A.8.32** : §9 (SDLC), §3 (Supply chain), §5 (Incident)

## Change log

- **2026-06-17 — v1.0 drafted.** Initial catalog covering 12 functional
  groupings + cross-reference to SoA + Annex A. ~50 controls listed.
  Several rows marked TBD Q3 / Q4 2026 — these are the items in
  ISO_27001_READINESS.md §"Recommended sequence" Week 3-5 that have to
  land before Stage-1.

## Next review

Scheduled : 2027-Q1 surveillance audit per ISMS-08, or sooner on any
material change to operational controls.
