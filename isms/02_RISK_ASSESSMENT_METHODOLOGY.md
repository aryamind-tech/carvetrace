# Aryamind SARL — Information Security Risk Assessment Methodology

**Document ID:** ISMS-02
**Version:** 1.0
**Effective:** 2026-06-17
**Owner:** Information Security Officer (currently: Othman, founder)
**Approves:** ISO/IEC 27001:2022 Clause 6.1.2

## 1. Purpose

This document defines how Aryamind SARL identifies, analyses, evaluates,
and treats information-security risks. It is the methodology referenced
by the Risk Register (ISMS-05) and the Statement of Applicability
(ISMS-03).

## 2. Risk-assessment lifecycle

Risk assessment runs on a 12-month cycle, with intermediate reassessment
on any material change to the scope, threat landscape, or operational
posture. Each cycle :

1. **Asset review** — confirm the Asset Inventory (ISMS-04) is current.
2. **Threat identification** — enumerate plausible threats per asset.
3. **Vulnerability identification** — enumerate plausible vulnerabilities
   per asset.
4. **Risk scoring** — score each (threat × vulnerability × asset)
   combination per Section 4 below.
5. **Risk treatment** — decide per Section 5 below.
6. **Risk Register update** — record decisions + owners + deadlines in
   ISMS-05.
7. **Sign-off** — Information Security Officer reviews and approves the
   updated Register.

## 3. Risk identification

For each asset in the Asset Inventory (ISMS-04), we enumerate :

- **Threats** that could harm the asset's confidentiality, integrity,
  or availability. Threats come from :
  - Operational error (configuration mistakes, accidental data deletion).
  - Adversary action (cybercriminal, insider, state actor, hacktivist,
    competitor).
  - Supplier failure (Cloudflare outage, GitHub compromise, OVHcloud
    incident).
  - Force majeure (natural disaster, geopolitical disruption).
  - Regulatory change (new compliance requirement that invalidates a
    prior control).
- **Vulnerabilities** that would enable a threat to be realized.
  Vulnerabilities come from :
  - Code defects (own product code or dependency).
  - Configuration drift (mis-configured ACLs, expired credentials).
  - Process gaps (untested backup, missing documentation).
  - Single-points-of-failure (single founder, single hosting provider).
  - Knowledge gaps (untrained personnel, undocumented procedures).

## 4. Risk scoring

Each (asset × threat × vulnerability) combination is scored on three
dimensions, each on a 1–5 scale :

### 4.1 Likelihood (L)

| Score | Descriptor | Indicative frequency |
|---|---|---|
| 1 | Very rare | Less than once in 10 years |
| 2 | Rare | Once in 5–10 years |
| 3 | Possible | Once in 1–5 years |
| 4 | Likely | Once per year |
| 5 | Very likely | Multiple times per year |

### 4.2 Impact (I)

Impact is scored as the maximum of three sub-dimensions :

- **Confidentiality impact** — unauthorized disclosure.
- **Integrity impact** — unauthorized modification or destruction.
- **Availability impact** — denial of service to legitimate users.

| Score | Confidentiality | Integrity | Availability |
|---|---|---|---|
| 1 | Public information | Easily reverted | < 1 hour outage of non-critical surface |
| 2 | Internal information | Detectable + revertable | 1–4 hours non-critical OR < 1 hour critical |
| 3 | Confidential (customer pre-sales data, contracts) | Detectable + partially revertable | 4–24 hours non-critical OR 1–4 hours critical |
| 4 | Highly confidential (signing keys, customer-confidential support data) | Detectable but not revertable | > 24 hours non-critical OR 4–24 hours critical |
| 5 | Catastrophic (production signing-key compromise, customer-personal-data breach > Art. 33 threshold) | Undetectable OR catastrophic + not revertable | > 24 hours critical surface (verifier) |

"Critical surface" = the public verifier (verify.carvetrace.com), the
release pipeline, and any active customer's deployment that Aryamind
operates under contract.

### 4.3 Detection capability (D)

| Score | Descriptor |
|---|---|
| 1 | Immediate automated detection ; alarm + auto-mitigation. |
| 2 | Automated detection ; manual mitigation. |
| 3 | Detectable via standard monitoring within 24 hours. |
| 4 | Detectable only via dedicated investigation or external report. |
| 5 | May go undetected ; only forensic analysis after compromise reveals it. |

## 5. Risk evaluation

The composite **Risk Score** is :

```
Risk Score = Likelihood × Impact × Detection
```

Range : 1 (best) to 125 (worst).

Risks are then classified by Risk Score band :

| Score | Classification | Default treatment |
|---|---|---|
| 1–6 | Low | Accept, document |
| 7–24 | Moderate | Treat (control or transfer) ; review at next cycle |
| 25–60 | High | Treat (mitigation must reduce score below 25 within 90 days) ; escalate to management review |
| 61–125 | Critical | Treat immediately ; suspend the affected activity if treatment is not possible within 7 days ; emergency management review |

The Information Security Officer reviews every Risk Score and may
override the classification with documented rationale (e.g. a Score of
20 in the Moderate band that involves signing-key custody may be
treated as if it were High due to the catastrophic blast radius).

## 6. Risk treatment

For each identified risk, the Information Security Officer selects one
of four treatments :

### 6.1 Accept

Acceptable when :

- Risk is Low (Score 1–6).
- Cost of treatment exceeds the residual loss + Aryamind tolerance.
- The risk is structural to our scale (single-founder risks, for
  instance) and the alternative is unrealistic at this stage.

Acceptance is recorded in the Risk Register (ISMS-05) with explicit
rationale + an owner + a review date.

### 6.2 Treat (modify / mitigate)

Apply controls — technical, administrative, or physical — to reduce
likelihood, reduce impact, or improve detection. The treated risk is
re-scored ; the goal is to bring the score into the Low or low-Moderate
band.

Controls selected from Annex A of ISO 27001:2022 are mapped via the
Statement of Applicability (ISMS-03). Custom controls outside Annex A
are permitted and recorded in the same SoA.

### 6.3 Transfer

Move the risk to a third party — typically via insurance or
contractual indemnity. We document the transfer in the Risk Register.

At Aryamind's scale, transfer options are limited :
- Cyber-insurance is available but expensive ; defer until first
  customer revenue.
- Supplier contractual indemnities are available via DPA terms
  (Cloudflare, GitHub, OVHcloud).

### 6.4 Avoid

Eliminate the activity that creates the risk. For Aryamind, this is the
default treatment for risks where the activity is not core to our
mission. Example : we avoid the risk of customer-data exfiltration by
not hosting customer data (self-hosted product) ; we avoid the risk of
data-broker enrichment leakage by not enriching prospect data from
third-party brokers.

## 7. Risk owners

Every risk in the Register has a named owner. At single-founder scale,
the owner is the founder for every risk. As the company grows, ownership
moves to the role best positioned to manage the risk.

Risk owners are accountable for :

- Monitoring the risk's status.
- Executing the treatment per the recorded plan.
- Reporting changes to the Information Security Officer.
- Re-assessing at the next cycle review.

## 8. Documentation

The output of each cycle is :

1. An updated Asset Inventory (ISMS-04).
2. An updated Risk Register (ISMS-05) with one row per assessed risk,
   carrying : asset, threat, vulnerability, likelihood, impact,
   detection, score, classification, treatment, controls applied,
   owner, target completion date.
3. An updated Statement of Applicability (ISMS-03) reflecting any
   change in control applicability or implementation status.
4. A management-review entry (ISMS-09) summarizing changes.

## 9. Review

This methodology is reviewed annually by the Information Security
Officer, or sooner on any material change to the threat landscape or
the regulatory environment.

## 10. Approval

Approved by the Information Security Officer (founder), effective
2026-06-17. Acceptance recorded via the Git commit that promotes
this document from `drafting` to `1.0`.
