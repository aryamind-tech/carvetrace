# Aryamind SARL — Risk Register

**Document ID:** ISMS-05
**Version:** 1.0 (draft)
**Effective:** 2026-06-17
**Owner:** Information Security Officer (currently: Othman, founder)
**Approves:** ISO/IEC 27001:2022 Clause 6.1.2 + 6.1.3 + 8.2 + 8.3

This is the initial Risk Register. It was populated by applying the
methodology in ISMS-02 to the Asset Inventory (ISMS-04) and to the
threat model in `docs/threat-model.md`. The Register is reviewed at
each cycle (annual + on material change) ; treatments + owners + target
dates are revised at every review.

**Scoring is Likelihood × Impact × Detection per ISMS-02 §4.** Range 1
(best) to 125 (worst). Banding :

- **Low** (1-6) — accept, document.
- **Moderate** (7-24) — treat (control or transfer) ; review at next cycle.
- **High** (25-60) — treat (reduce to < 25 within 90 days) ; escalate to
  management review.
- **Critical** (61-125) — treat immediately ; suspend activity if treatment
  is not possible within 7 days ; emergency management review.

The ISO may override the banding with documented rationale (e.g. a
signing-key scenario scored 20 may still be treated as High for blast
radius).

## Top-level summary

| Risk ID | Title | L | I | D | Score | Band | Owner | Target |
|---|---|---|---|---|---|---|---|---|
| R-001 | Founder unavailability (illness, family) | 3 | 4 | 3 | 36 | High | Founder | Q4 2026 |
| R-002 | Producer signing-key compromise | 1 | 5 | 4 | 20 | Moderate (override: High for blast radius) | Founder | Q3 2026 |
| R-003 | Cloudflare account suspension | 1 | 4 | 2 | 8 | Moderate | Founder | Q3 2026 |
| R-004 | GitHub organization compromise | 2 | 4 | 3 | 24 | Moderate | Founder | Q3 2026 |
| R-005 | Verifier integrity compromise (released artifact tampered) | 2 | 5 | 4 | 40 | High | Founder | Immediately |
| R-006 | Customer alleges their bundle does not verify | 2 | 3 | 2 | 12 | Moderate | Founder | Q3 2026 |
| R-007 | Supply-chain compromise of build dependency | 3 | 4 | 4 | 48 | High | Founder | Q4 2026 |
| R-008 | Sub-processor breach (Cloudflare / OVH / GitHub) | 2 | 3 | 3 | 18 | Moderate | Founder | Continuous |
| R-009 | Personal data accidentally shared in support triage | 3 | 3 | 3 | 27 | High | Founder/DPO | Q3 2026 |
| R-010 | Workstation theft or loss | 2 | 3 | 2 | 12 | Moderate | Founder | Continuous |
| R-011 | Phishing of founder identity | 3 | 4 | 3 | 36 | High | Founder | Continuous |
| R-012 | OVHcloud email outage / compromise | 1 | 3 | 2 | 6 | Low | Founder | Annual review |
| R-013 | Regulator subpoena for customer data | 1 | 3 | 2 | 6 | Low | Founder/Legal | Documented response procedure |
| R-014 | DDoS or volumetric attack on public surface | 2 | 2 | 1 | 4 | Low | Founder | Continuous (Cloudflare WAF) |
| R-015 | Cross-impl verifier divergence in production | 1 | 5 | 2 | 10 | Moderate | Founder | Continuous (CI canary) |
| R-016 | Customer's signing key compromise (their fault) | 3 | 4 | 5 | 60 | High | Customer | Documented in onboarding |
| R-017 | TSA / OpenTimestamps provider outage | 3 | 2 | 2 | 12 | Moderate | Customer (chooses provider) | Documented in tsa-anchoring-guide |
| R-018 | Customer breach of confidentiality (intentional leak of CarveTrace docs / pricing) | 2 | 2 | 4 | 16 | Moderate | Founder | NDA enforcement |
| R-019 | Founder leaves Aryamind | 1 | 5 | 1 | 5 | Low (override: High at structural-SPOF level) | Founder | When co-founder / first hire engaged |
| R-020 | Material EU AI Act / PLD regulatory change | 4 | 3 | 2 | 24 | Moderate | Founder | Continuous monitoring |
| R-021 | Customer's auditor refuses CarveTrace evidence | 1 | 4 | 1 | 4 | Low | Founder | Documented in /trust |
| R-022 | Founder financial / runway risk | 3 | 5 | 1 | 15 | Moderate | Founder | Continuous |
| R-023 | Trademark / IP dispute with another vendor | 2 | 3 | 2 | 12 | Moderate | Founder/Legal | Q3 2026 trademark filing |
| R-024 | Insolvency of a sub-processor (one of Cloudflare/OVH/GitHub) | 1 | 4 | 4 | 16 | Moderate | Founder | Failover documented |
| R-025 | Customer-side CarveTrace deployment compromise that is attributed to Aryamind | 3 | 4 | 2 | 24 | Moderate | Founder/Legal | Documented in DPA + onboarding |

Aggregate :

- **Critical (61-125)**: 0
- **High (25-60)**: 7 (R-001, R-005, R-007, R-009, R-011, R-016 owned-by-customer, R-019 override)
- **Moderate (7-24)**: 13
- **Low (1-6)**: 5

The 7 High risks form the priority queue for Q3-Q4 2026 treatment.

---

## Per-risk detail

### R-001 — Founder unavailability

- **Asset(s) affected** : everything ISMS-04 §1-4. Founder is a single
  point of failure for incident response + customer support + sales +
  contract execution.
- **Threat** : illness, family emergency, accident, burnout.
- **Vulnerability** : single-founder operation ; no contractor on retainer.
- **L=3** : possible (once in 1-5 years for serious unavailability).
- **I=4** : detectable but not revertable within an SLA window.
- **D=3** : observable within 24 hours via inbox silence.
- **Score** : 36 → **High**.
- **Treatment** : modify (mitigate). Engage a part-time EU-time contractor
  on retainer for incident-only on-call (documented procedure, read-only
  access to operations/, capable of triaging support email + status-page
  updates but not signing contracts). Target Q4 2026 once first pilot
  revenue justifies the spend.
- **Residual score after treatment** : L=3 × I=2 × D=2 = 12 → Moderate.
- **Owner** : Founder.
- **Status** : Open.

### R-002 — Producer signing-key compromise

- **Asset(s) affected** : signing keys (ISMS-04 §1.2, HIGHLY CONFIDENTIAL).
- **Threat** : adversarial extraction during build / release ; HSM
  compromise ; supply-chain attack against the build host.
- **Vulnerability** : single founder = single key-custody point.
- **L=1** : very rare (HSM-backed + air-gapped at signing).
- **I=5** : catastrophic — every release signed by a compromised key is
  suspect ; verifier-of-record parity compromised.
- **D=4** : detectable only via anomaly review or external report.
- **Score** : 20 → Moderate.
- **ISO override** : **High** (blast radius).
- **Treatment** : multi-factor mitigations already in place (HSM, MFA,
  break-glass logging, branch-protection on release branches). Add :
  documented HSM-recovery procedure + backup HSM token in safe storage +
  CI canary that signs a test event with the production key path on every
  release and verifies. Target Q3 2026.
- **Residual** : L=1 × I=5 × D=2 = 10 → Moderate (with override standing
  because of blast radius).
- **Owner** : Founder.
- **Status** : Open.

### R-003 — Cloudflare account suspension

- **Asset(s) affected** : marketing site, verifier (carvetrace.com,
  verify.carvetrace.com).
- **Threat** : Cloudflare TOS dispute, billing failure, account compromise.
- **Vulnerability** : single hosting provider.
- **L=1** : very rare.
- **I=4** : > 24h non-critical surface outage + verifier offline.
- **D=2** : automated detection within hours.
- **Score** : 8 → Moderate.
- **Treatment** : modify. Pre-tested failover deploy targets in
  INCIDENT_RUNBOOK.md §"CF account suspension" (Netlify, Vercel,
  OVHcloud VPS). Add quarterly failover dry-run. Target Q3 2026.
- **Residual** : L=1 × I=2 × D=2 = 4 → Low.
- **Owner** : Founder.
- **Status** : Open.

### R-004 — GitHub organization compromise

- **Asset(s) affected** : source code (open-source + commercial), CI,
  release pipeline.
- **Threat** : credential theft via phishing, OAuth-app compromise, GitHub
  insider compromise.
- **Vulnerability** : single org, single founder MFA.
- **L=2** : rare (MFA + hardware key in place).
- **I=4** : releases could be tampered ; customers depend on integrity.
- **D=3** : standard monitoring detects within 24h.
- **Score** : 24 → Moderate.
- **Treatment** : modify. Add : signed-tags policy (already partially
  done), required-review for protected branches, monthly GitHub audit-log
  review, quarterly off-site backup of every repo to encrypted storage.
  Target Q3 2026.
- **Residual** : L=1 × I=4 × D=2 = 8 → Moderate.
- **Owner** : Founder.
- **Status** : Open.

### R-005 — Verifier integrity compromise

- **Asset(s) affected** : verify.carvetrace.com (PUBLIC, Sev-1 in
  INCIDENT_RUNBOOK).
- **Threat** : adversary substitutes a tampered WASM verifier binary that
  reports VERIFIED on tampered bundles.
- **Vulnerability** : single deploy target ; CSP-protected but the asset
  bundle is downloaded by the visitor.
- **L=2** : rare (CDN + SRI + cross-impl canary as defense).
- **I=5** : catastrophic — Customer's auditor would be misled.
- **D=4** : detectable via external report ; not detectable by us in real
  time.
- **Score** : 40 → **High**.
- **Treatment** : modify (continuous). Already in place :
  cross-implementation conformance canary on every release. Add : publish
  SHA-256 of the deployed WASM binary in every release-notes commit ;
  document recovery procedure in INCIDENT_RUNBOOK §"verify compromise" ;
  monitor for upstream supply-chain advisories on every Cargo dependency.
  Long-term : sign the WASM with the producer key + add an in-page
  integrity-check button.
- **Residual after long-term mitigations** : L=1 × I=5 × D=2 = 10 → Moderate.
- **Owner** : Founder.
- **Status** : Open. **Immediate priority.**

### R-006 — Customer alleges their bundle does not verify

- **Asset(s) affected** : customer trust, commercial relationship,
  reputation.
- **Threat** : Customer's auditor reports a discrepancy ; could be (a)
  legitimate bug in our verifier, (b) auditor-side environment issue,
  (c) Customer's own chain corruption.
- **Vulnerability** : our reputation depends on byte-identical verdicts
  across implementations.
- **L=2** : rare (cross-impl harness catches verdict-divergence in CI).
- **I=3** : confidential customer impact ; commercial damage if not
  resolved well.
- **D=2** : reported by Customer within 24-48h of discovery.
- **Score** : 12 → Moderate.
- **Treatment** : modify. Documented response in INCIDENT_RUNBOOK §"bundle
  dispute" : run CLI + WASM locally against the bundle, walk the chain
  integrity, document and post-mortem regardless of root cause. Target
  Q3 2026 for formalizing the procedure.
- **Residual** : L=1 × I=2 × D=2 = 4 → Low.
- **Owner** : Founder.
- **Status** : Open.

### R-007 — Supply-chain compromise of build dependency

- **Asset(s) affected** : commercial software releases (CLI, SDK,
  adapters), Verifier WASM binary.
- **Threat** : malicious code added to a transitive Maven / Cargo / npm
  dependency.
- **Vulnerability** : modern dependency graphs are deep ; manual review
  doesn't catch everything.
- **L=3** : possible (xz-utils 2024, log4shell 2021, event-stream 2018 —
  precedent exists).
- **I=4** : highly confidential — could leak signing keys or modify
  signed events.
- **D=4** : detectable only via active SCA + ex-post advisory.
- **Score** : 48 → **High**.
- **Treatment** : modify. Continuous SCA (already in place) ; pin all
  dependencies in lockfiles (already in place) ; monthly review of CVE
  advisories on every dependency (formalize in Q4 2026) ; quarterly
  audit of the dependency graph for orphaned / abandoned packages ;
  document the supply-chain risk-assessment procedure (SoA A.5.21).
- **Residual** : L=2 × I=4 × D=2 = 16 → Moderate.
- **Owner** : Founder.
- **Status** : Open.

### R-008 — Sub-processor breach

- **Asset(s) affected** : whatever data is in the breached sub-processor.
- **Threat** : Cloudflare / OVHcloud / GitHub data breach.
- **Vulnerability** : we rely on their SOC 2 / ISO 27001.
- **L=2** : rare (precedent: multiple ; e.g. GitHub 2021 OAuth incident).
- **I=3** : confidential. Privacy Policy minimizes Aryamind data in any
  one provider.
- **D=3** : 24h-ish via provider disclosure.
- **Score** : 18 → Moderate.
- **Treatment** : monitor (already done via provider status pages).
  Update DPA Annex III if a provider's certification status materially
  changes. Pre-decided customer notification per Privacy Policy §6
  (30 days for sub-processor changes).
- **Owner** : Founder.
- **Status** : Open.

### R-009 — Personal data accidentally shared in support triage

- **Asset(s) affected** : customer-personal-data (CUSTOMER-CONFIDENTIAL).
- **Threat** : customer support session inadvertently includes personal
  data in shared logs or screen-shares.
- **Vulnerability** : ad-hoc support sessions ; no formal scrubbing
  process.
- **L=3** : possible (every support session has this potential).
- **I=3** : confidential ; potentially triggers Art. 33 GDPR.
- **D=3** : may go undetected if not actively scrubbed.
- **Score** : 27 → **High**.
- **Treatment** : modify. Documented support-session protocol in
  DPA §3.2 ; deletion after session closure ; pre-session reminder to
  customer to redact. Add : a written checklist for support sessions
  + post-session purge confirmation email to customer. Target Q3 2026.
- **Residual** : L=2 × I=3 × D=2 = 12 → Moderate.
- **Owner** : DPO.
- **Status** : Open.

### R-010 — Workstation theft or loss

- **Asset(s) affected** : everything on founder workstation.
- **Threat** : physical theft, accidental loss, customs / airport
  seizure during travel.
- **Vulnerability** : single workstation primary ; backup workstation
  is secondary.
- **L=2** : rare (encrypted, find-my, remote wipe).
- **I=3** : confidential. Full-disk encryption is the mitigation ;
  short remote-wipe window.
- **D=2** : detected immediately via inbox / workspace silence.
- **Score** : 12 → Moderate.
- **Treatment** : modify. Already in place : encryption + remote wipe +
  find-my. Add : pre-travel checklist (clear sensitive data not needed
  for the trip ; carry secondary device ; disable USB-debug).
- **Owner** : Founder.
- **Status** : Open.

### R-011 — Phishing of founder identity

- **Asset(s) affected** : every SaaS account, including GitHub
  organization, Cloudflare, OVH, signing-key custody.
- **Threat** : targeted spear-phishing against the founder.
- **Vulnerability** : single human + visible public role.
- **L=3** : possible (founders of small EU SaaS are routinely targeted).
- **I=4** : detectable but slow ; recovery may take days.
- **D=3** : detectable within 24h via account-activity review.
- **Score** : 36 → **High**.
- **Treatment** : modify. Hardware MFA key (mandatory ; already in place
  per ISMS-04). Add : monthly phishing-pattern review ; YubiKey for
  every account that supports it ; password-rotation cadence
  documented ; quarterly phishing-simulation self-test.
- **Residual** : L=2 × I=4 × D=2 = 16 → Moderate.
- **Owner** : Founder.
- **Status** : Open.

### R-012 — OVHcloud email outage

- **L=1, I=3, D=2 = 6** → Low.
- **Treatment** : accept (OVHcloud business email is a managed service
  with their own SLA). Backup : forward all aliases to a personal
  domain MX as a tertiary fallback. Target : Q4 2026.
- **Status** : Open.

### R-013 — Regulator subpoena for customer data

- **L=1, I=3, D=2 = 6** → Low.
- **Treatment** : accept + documented response procedure. We don't
  host customer data ; the legal answer is to refer the regulator to
  the customer per the DPA. Add : 1-page written response template
  + named legal contact. Target Q4 2026.
- **Status** : Open.

### R-014 — DDoS on public surface

- **L=2, I=2, D=1 = 4** → Low.
- **Treatment** : accept (Cloudflare WAF + DDoS mitigation included
  in plan). Continuous.
- **Status** : Open.

### R-015 — Cross-impl verifier divergence in production

- **L=1, I=5, D=2 = 10** → Moderate (ISO override : implicitly High
  given verifier blast radius — but mitigation is mature).
- **Treatment** : modify (continuous). Cross-impl conformance canary
  runs on every release ; CI release-gating blocks deploy on divergence.
  No additional action required.
- **Status** : Open / Continuous control.

### R-016 — Customer signing-key compromise

- **L=3, I=4, D=5 = 60** → **High**.
- **Owner** : Customer (their key custody).
- **Treatment** : transfer (DPA + Onboarding document Customer's
  responsibility) + modify (publish a key-rotation runbook in
  /docs/security-overview.md). Already partially documented ; expand
  Q3 2026.
- **Residual after Customer-side mitigations** : depends on Customer
  ; we surface the risk in DPA + Onboarding.
- **Status** : Open.

### R-017 — TSA / OTS provider outage

- **L=3, I=2, D=2 = 12** → Moderate.
- **Owner** : Customer (chooses provider).
- **Treatment** : transfer (documented in tsa-anchoring-guide.md).
- **Status** : Open / Continuous.

### R-018 — Customer breach of confidentiality

- **L=2, I=2, D=4 = 16** → Moderate.
- **Treatment** : modify (NDA enforcement via Terms + DPA) + accept
  residual.
- **Status** : Open.

### R-019 — Founder leaves Aryamind

- **L=1, I=5, D=1 = 5** → Low scored ; ISO override : **High**
  (structural SPOF).
- **Treatment** : avoid (the only effective answer is to bring on a
  co-founder or first hire who can take over ; until then this is an
  accepted structural risk).
- **Status** : Open.

### R-020 — Material EU AI Act / PLD regulatory change

- **L=4, I=3, D=2 = 24** → Moderate.
- **Treatment** : modify (continuous monitoring via legal-press feeds +
  IAPP membership + ENISA advisories) + the product is engineered to
  accommodate forward-compatible changes (proto reserved tag ranges,
  schema_hash discriminators).
- **Status** : Open / Continuous.

### R-021 — Customer auditor refuses CarveTrace evidence

- **L=1, I=4, D=1 = 4** → Low.
- **Treatment** : accept + documented response. The /trust page +
  /security page + open-source verifier are the defense ; an auditor
  refusing on principle is a process issue resolvable by escalation.
- **Status** : Open.

### R-022 — Founder financial / runway risk

- **L=3, I=5, D=1 = 15** → Moderate.
- **Treatment** : modify (runway monitoring + COMMERCIALIZATION_ROADMAP
  pipeline tracking). At single-founder pre-revenue stage, this is the
  primary commercial risk ; mitigated by the structured ABM motion in
  sales/COLD_OUTBOUND.md.
- **Owner** : Founder.
- **Status** : Open.

### R-023 — Trademark / IP dispute

- **L=2, I=3, D=2 = 12** → Moderate.
- **Treatment** : modify (file trademark for "CarveTrace" + "Aryamind" in
  EUIPO classes 9/35/42 ; estimated cost ~€800 + filing fees ;
  target Q3 2026).
- **Status** : Open. **Founder TODO surfaced.**

### R-024 — Sub-processor insolvency

- **L=1, I=4, D=4 = 16** → Moderate.
- **Treatment** : modify (pre-decided failover targets in
  INCIDENT_RUNBOOK.md + DPA notification cadence).
- **Status** : Open.

### R-025 — Customer-side deployment compromise attributed to Aryamind

- **L=3, I=4, D=2 = 24** → Moderate.
- **Treatment** : modify (DPA Section 5 confidentiality + clear
  controller/processor split + Customer signs the deployment story per
  Order Form). Plus : surface the "self-hosted means you own the
  deployment risk" framing in /onboarding + /security.
- **Owner** : Founder + Legal.
- **Status** : Open.

---

## Change log

- **2026-06-17 — v1.0 drafted.** Initial Register from ISMS-04 + threat
  model. 25 risks identified. 7 in the High band (priority queue for Q3-Q4
  2026 treatment). All Critical-band risks 0.

## Next review

Scheduled : 2027-06-17 (annual) or sooner on any High-band treatment
completing.
