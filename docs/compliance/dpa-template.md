# Data Processing Agreement — CarveTrace

> **Template.** This document is a starting-point DPA between
> Aryamind SARL (publisher of CarveTrace) and a Customer who has
> licensed CarveTrace. It is drafted to reflect the **single-tenant,
> customer-hosted** nature of the product (see
> `docs/compliance/compliance-pack.md` §1 for the architectural basis).
>
> **How to use it.** Either party fills the bracketed fields, the
> Annex 1 deployment-specific items, and the Annex 2 sub-processor
> list, signs, and counter-signs. Material modifications should be
> tracked as redlines and acknowledged by both parties.
>
> **Legal disclaimer.** This template is provided for convenience and
> is not legal advice. Have it reviewed by the Customer's counsel
> before signature.

---

## Parties

This Data Processing Agreement ("**DPA**") is entered into between:

**Processor / Vendor:**
- Name: **Aryamind SARL**
- Registered address: [Aryamind to fill]
- Contact: `compliance@aryamind.com`
- Security contact: `security@aryamind.com`

and

**Controller / Customer:**
- Name: [Customer legal entity]
- Registered address: [Customer to fill]
- Data Protection Officer: [Customer DPO contact]

each a "**Party**" and together the "**Parties**".

This DPA supplements the CarveTrace licence agreement entered into
between the Parties (the "**Main Agreement**"). Capitalised terms not
defined herein have the meaning given in the Main Agreement or in the
GDPR.

Effective date: [date].

---

## 1. Background and Scope of Processing

### 1.1 The product

CarveTrace is a JVM software artefact (`carvetrace-cli.jar` plus a
Spring Boot starter library) that the Customer installs and runs
inside the Customer's own infrastructure. CarveTrace records the
Customer's AI-inference events as a cryptographically signed,
hash-chained append-only event log on storage the Customer owns and
controls.

### 1.2 The default position: no processing by Aryamind

Under normal operation Aryamind **does not Process** any Personal Data
of the Customer or of Data Subjects. Specifically:

(a) Aryamind operates no CarveTrace runtime endpoint that ingests,
    receives, or stores Customer events.
(b) CarveTrace emits no telemetry, usage reports, error reports, or
    other outbound traffic to Aryamind.
(c) All event payloads, generated reports, and chain state remain on
    storage the Customer controls.
(d) The only outbound network traffic from a running CarveTrace JVM is
    initiated by Customer configuration to Customer-selected
    third-party services (RFC 3161 TSA, OpenTimestamps Bitcoin
    calendars, Blockstream / mempool.space public block-header APIs).
    Those services are not Aryamind sub-processors; the Customer
    selects, contracts with, and (where applicable) signs a DPA with
    them directly. See Annex 2.

This DPA therefore does not establish Aryamind as a Processor for the
ongoing CarveTrace operation. The Customer remains sole Controller of
the data the Customer chooses to commit to its CarveTrace chain.

### 1.3 The residual scope this DPA does cover

This DPA covers the limited circumstances in which Aryamind may
incidentally Process Personal Data, namely:

(a) **Support cases the Customer opens.** If, in connection with a
    support request the Customer initiates by email or via the issue
    tracker, the Customer chooses to attach logs, sample events,
    configuration files, screenshots, or other artefacts that contain
    Personal Data, Aryamind Processes those artefacts solely to
    provide the requested support.
(b) **Security-vulnerability reports** the Customer submits to
    `security@aryamind.com` that include reproduction artefacts
    containing Personal Data.

For these residual flows the Customer is the Controller and Aryamind
is the Processor, and the standard processor obligations below apply.

### 1.4 Categories of data and Data Subjects

| Field | Value |
|---|---|
| Data Subjects | Whoever appears in the Customer-provided support artefacts (typically: Customer's employees who triggered the issue, or whoever appears in the sample-event payloads the Customer attaches) |
| Categories of Personal Data | As determined by the Customer's choice of attachments. Aryamind does not solicit specific categories. |
| Sensitive (Art. 9) data | The Customer is expected NOT to attach Art. 9 data to support cases. If a support case requires Art. 9 data, the Parties will agree a redaction protocol in writing first. |
| Purpose of Processing | Diagnose and resolve the support case the Customer opened. |
| Duration | 90 days from case closure, then deletion per §6. |
| Geographical location of Processing | EU (Aryamind workstations in the EU). No transfer to a third country occurs by default. |

---

## 2. Processor's Obligations

Aryamind shall:

(a) Process Personal Data only on documented instructions from the
    Customer (the Customer's support-case content and any redaction
    requirements stated in the case).
(b) Ensure that personnel authorised to Process Personal Data are
    bound by an obligation of confidentiality.
(c) Implement appropriate technical and organisational measures (see
    §3 and Annex 1).
(d) Not engage another processor without prior specific written
    authorisation from the Customer (no current sub-processors for the
    residual scope; see §4 + Annex 2).
(e) Taking into account the nature of the Processing, assist the
    Customer with appropriate technical and organisational measures
    for the fulfilment of the Customer's obligation to respond to Data
    Subject requests (Art. 15-22 GDPR). For requests concerning data
    in the support-case scope, Aryamind will, on written request from
    the Customer, identify whether the Data Subject's data appears in
    open support-case artefacts and either redact or delete it.
(f) Assist the Customer in ensuring compliance with Art. 32-36 GDPR
    where relevant to the residual support-case scope.
(g) At the choice of the Customer, delete or return all Personal Data
    to the Customer after the end of the Processing (see §6).
(h) Make available to the Customer all information necessary to
    demonstrate compliance with this DPA and allow for and contribute
    to audits, including inspections, conducted by the Customer or an
    auditor mandated by the Customer (see §5).

---

## 3. Technical and Organisational Measures

Aryamind's technical and organisational measures for Processing
Personal Data received in support cases:

| Measure | Implementation |
|---|---|
| Confidentiality of personnel | Employment contracts contain confidentiality clauses surviving termination. |
| Access control | Support-case attachments accessible only to the assigned support engineer and the security lead. |
| Storage | EU-resident workstations, full-disk encryption, password-managed credentials. |
| Transmission | Customers are encouraged to use PGP for sensitive attachments (PGP fingerprint published at https://aryamind.com/security). |
| Pseudonymisation / minimisation | We request the Customer to redact identifiers before attachment whenever possible. |
| Retention | Support-case artefacts purged 90 days after case closure (see §6). |
| Breach handling | The Customer's primary contact notified without undue delay (see §7). |

Aryamind's internal security posture for the wider business
(workstation hardening, code-signing practices for releases, source
control, build pipeline) is documented in `SECURITY.md` and is
periodically reviewed against the threat model in
`docs/threat-model.md`.

---

## 4. Sub-Processors

Aryamind currently engages **no sub-processors** for the residual
support-case scope covered by this DPA.

The Customer's CarveTrace runtime instance may, depending on the
Customer's configuration, communicate with third-party services
(RFC 3161 TSA, OpenTimestamps calendars, public block-header
endpoints). The Customer selects and contracts with those services
directly. They are **not Aryamind sub-processors** because they receive
data from the Customer's runtime, not from Aryamind. They are listed
in Annex 2 for the Customer's own Art. 30 register.

If Aryamind intends in future to engage a sub-processor for the
residual scope (for example, an EU-resident managed-helpdesk tool),
Aryamind will notify the Customer at least 30 days in advance and the
Customer may object in writing.

---

## 5. Audit Rights

(a) Aryamind shall make available to the Customer, upon written
    request, the information necessary to demonstrate compliance with
    this DPA. This includes the `SECURITY.md` disclosure record, the
    list of any open security advisories, and the current Annex 1 +
    Annex 2 content.
(b) The Customer may, once per calendar year, request an audit of
    Aryamind's compliance with the residual-scope processing. The
    audit may be a documentary review based on questionnaires; an
    on-site audit may be conducted by mutual written agreement with at
    least 60 days' notice. Audits are at the Customer's expense unless
    they reveal material non-compliance, in which case Aryamind bears
    reasonable costs.
(c) The Customer may request an attestation by an independent
    third-party auditor in lieu of a Customer-led audit, provided the
    auditor is bound by professional confidentiality.

---

## 6. Return and Deletion

(a) Aryamind retains support-case artefacts that contain Personal
    Data for 90 days after case closure, to allow for case reopening
    and quality review. After 90 days, the artefacts are deleted.
(b) Upon written request from the Customer, Aryamind will delete or
    return the support-case artefacts earlier.
(c) Backup-tape and disaster-recovery copies (where they exist) are
    subject to the underlying backup retention schedule and are not
    individually purged; they are rendered inaccessible by the
    expiration of backup-encryption keys.

---

## 7. Breach Notification

(a) Aryamind shall notify the Customer's primary contact (see §1
    Parties section) without undue delay, and in any event within
    72 hours, after becoming aware of a Personal Data Breach
    affecting Personal Data within the residual scope of this DPA.
(b) The notification shall, to the extent possible, describe the
    nature of the breach (categories and approximate number of Data
    Subjects + records concerned), likely consequences, and the
    measures taken or proposed.
(c) Because Aryamind does not Process the Customer's CarveTrace
    runtime data, Aryamind has no obligation under this DPA to notify
    of breaches affecting the Customer's CarveTrace runtime; those
    are Customer-environment incidents. Aryamind will, however,
    cooperate with the Customer in any forensic activity the Customer
    requests on a best-effort basis (separately scoped engagement).
(d) Vulnerabilities discovered in CarveTrace code follow the
    disclosure process in `SECURITY.md` (48-hour acknowledgement,
    7-day triage, 30-day public disclosure post-fix), independent of
    whether the vulnerability has been exploited at any Customer site.

---

## 8. Liability and Indemnification

The Parties' liability for breach of this DPA is governed by the Main
Agreement. Nothing in this DPA limits either Party's liability under
the GDPR to Data Subjects or to a supervisory authority.

---

## 9. International Data Transfers

(a) By default, no transfer of Personal Data outside the EU occurs:
    Aryamind Processes support-case data on EU-resident workstations
    only.
(b) If a future sub-processor engagement (see §4) would entail a
    transfer to a third country, Aryamind will use the EU Commission's
    Standard Contractual Clauses (2021 SCCs), perform the required
    transfer-impact assessment, and notify the Customer.
(c) The Customer's choice of TSA / OpenTimestamps calendar /
    block-header endpoint may entail a transfer the Customer's
    runtime makes; the Customer is responsible for the legal basis
    for that transfer (Art. 44-49 GDPR).

---

## 10. Term and Termination

This DPA enters into force on the Effective Date (cover page) and
remains in force for as long as the Main Agreement is in force, plus
the 90-day support-artefact retention period (§6) after termination
of the Main Agreement.

---

## 11. Governing Law and Jurisdiction

This DPA is governed by the law specified in the Main Agreement. In
the absence of such specification, French law applies, and the
competent courts are those of [jurisdiction], without prejudice to
mandatory consumer-protection rules or Data Subject rights under
GDPR Art. 79.

---

## 12. Signatures

| For the Customer (Controller) | For Aryamind SARL (Processor) |
|---|---|
| Name: ________________________ | Name: Othman Chahboune |
| Title: _______________________ | Title: Founder & Managing Director |
| Date: ________________________ | Date: ________________________ |
| Signature: ___________________ | Signature: ___________________ |

---

## Annex 1 — Deployment-Specific Technical Measures

(For the Customer to complete, describing the Customer's CarveTrace
deployment. This Annex documents what the Customer relies on; it is
not an Aryamind commitment.)

| Item | Customer's choice |
|---|---|
| Hosting environment | [AWS / Azure / GCP / on-prem / Kubernetes / other] |
| RocksDB encryption at rest | [LUKS / EBS encryption / Azure Disk Encryption / GCP CMEK / other] |
| TLS termination | [reverse-proxy product + version] |
| Authentication | [OIDC IdP / SAML IdP / reverse-proxy auth / other] |
| RBAC roles in use | [ADMIN / OPERATOR / VIEWER configuration] |
| Producer signing key storage | [filesystem PEM / PKCS#11 HSM / PKCS#11 KMS / Vault PKCS#11] |
| Pseudonym keystore backend | [filesystem / KMS / HSM / other] |
| TSA endpoint | [URL of customer-chosen RFC 3161 service] |
| OpenTimestamps enabled? | [yes / no] — if yes, calendar URLs: [list] |
| Blockstream / mempool.space cross-check enabled? | [yes / no] |
| Retention strategy per event type | [ARCHIVE / CRYPTO_SHRED / DELETE] — per event type |
| Audit-log destination | [SIEM product + ingest path] |

---

## Annex 2 — Third-Party Services (NOT Aryamind sub-processors)

These are services the **Customer's** CarveTrace runtime may
communicate with, depending on Annex 1 choices. They are listed for
the Customer's Art. 30 register, not as Aryamind sub-processors.

| Service | Purpose | Data sent | Customer's relationship |
|---|---|---|---|
| Customer-chosen RFC 3161 TSA | Time-anchoring | 32-byte SHA-256 digest | Direct contract / terms |
| `alice.btc.calendar.opentimestamps.org` + sibling OTS calendars | Bitcoin time-anchoring (optional) | 32-byte SHA-256 digest | Public / community-run; terms at https://opentimestamps.org/ |
| `blockstream.info` block-header API | Bitcoin block-header lookup for OTS verification (optional) | Block-height GET requests | Direct, public API |
| `mempool.space` block-header API | Block-header lookup, redundant cross-check (optional) | Block-height GET requests | Direct, public API |
| Customer-supplied `content_ref` URIs | Content reference resolution by the verifier | GETs the Customer-supplied URL | Customer-controlled — depends on what URI the Customer puts in the event |

No service in this list receives event payloads or personal data:
only fixed-size digests + public-block-height queries.

---

*Document version: 1.0 — aligned to CarveTrace v0.3. Material updates
to this template will be tracked in the CarveTrace CHANGELOG.*
