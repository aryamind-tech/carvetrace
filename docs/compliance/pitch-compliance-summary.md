# CarveTrace — Compliance in One Page

> For founders, heads of engineering, and AI product leads selling
> CarveTrace upward. Hand this to the procurement / DPO / CISO blocker;
> the long-form documents do the rest.

## The architectural fact that makes everything easy

CarveTrace runs **inside your customer's infrastructure**. We never
receive their data. There is no SaaS endpoint, no telemetry, no phone
home. The customer controls the JVM, the disk, the keys, and the
network exposure.

This single fact collapses most of the usual compliance objections
before they start.

## What this means in practice

| Their question | Our answer |
|---|---|
| "Are you GDPR-compliant?" | We are a software vendor, not a processor — like PostgreSQL. Your customer is the controller. We never see the data. |
| "Where is the data stored?" | On your customer's disk, in a path they specify. We never see it. |
| "Do you need a DPA?" | Not strictly — but we have one drafted for the residual support-case scope, available immediately. |
| "What about Article 17 erasure?" | Crypto-shredding ships in v0.3: destroy the per-subject key, payload becomes unintelligible, chain integrity preserved, AI Act Article 12 record kept. |
| "What does the regulator see?" | A signed `.ctp` report that an open-source Java / Python / WASM verifier validates offline. Zero Aryamind involvement at audit time. |
| "Have you been SOC 2 audited?" | We do not need it — we do not handle customer data. Third-party penetration test is funded for v0.4. |
| "Can you sign an NDA / DPA / MSA?" | Yes. Templates exist; redlines welcome. |

## What this means for the AI Act

Every model decision becomes a signed, hash-chained event. Article
12.1 — 12.4 record-keeping is **cryptographic evidence, not metadata
logs**. Human-oversight reviews chain back to the inferences they
reviewed. Periodic reports are auditor-ready PDFs. Three independent
verifier implementations produce byte-identical verdicts — your
customer's regulator can confirm a report in a browser, offline,
without our help.

## The documents that exist today

| Document | When to send it |
|---|---|
| `compliance-pack.md` | DPO asks "send me your privacy and compliance documentation" |
| `dpa-template.md` | Procurement asks "we need a signed DPA before we can purchase" |
| `security-questionnaire-faq.md` | Security team sends a 300-question CAIQ / SIG / VSAQ |
| `pitch-compliance-summary.md` (this page) | Sales motion needs a one-pager for the deck or follow-up email |
| `SECURITY.md` | They ask about vulnerability disclosure |
| `docs/threat-model.md` + `docs/security-overview.md` | They ask "show me the threat model" |

## What is NOT shipped today (be honest about this)

- Turnkey KMS-backed pseudonym keystore (v0.4 — operator wires it today)
- Third-party SOC 2 / ISO 27001 attestation of Aryamind itself (we
  defend not-needed because we do not hold customer data)
- Third-party pentest report (v0.4)
- OIDC-native RBAC inside the embedded server (today: delegated to
  reverse proxy)

None of these are deal-breakers for v0.3. They are conversation
topics if the customer asks. The roadmap is honest in
`docs/compliance/compliance-pack.md` §9.

## The one-sentence summary

CarveTrace is the AI Act record-keeping primitive that is GDPR-easy
because **we never see the data** — and AI-Act-defensible because
**the cryptographic evidence is verifiable offline by anyone, without
us**.
