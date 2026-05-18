# CarveTrace Compliance Pack

> **Audience.** Data Protection Officers, Chief Information Security
> Officers, Heads of Compliance, and General Counsel evaluating
> CarveTrace as the AI-Act / GDPR evidence layer for their high-risk
> AI deployments.
>
> **Purpose.** Give you, in one place, the architectural facts you need
> to (a) determine whether CarveTrace is in scope of GDPR processor
> obligations for your organisation, (b) complete a Data Protection
> Impact Assessment (DPIA), and (c) answer the typical
> security-questionnaire items raised by enterprise procurement.
>
> **Scope.** This pack is grounded in the CarveTrace v0.3 codebase
> (commit-pinned). Every architectural claim below references a
> verifiable artefact in the open-source repositories. We do not make
> certifications we cannot defend.

---

## 1. Executive Summary

CarveTrace is a JVM artefact — a shaded uber-jar (`carvetrace-cli.jar`)
plus the `@CarveProducer` / `@CarveConsumer` Spring Boot starter
annotations — that the **customer runs inside their own infrastructure**.
The customer controls the process lifecycle, the on-disk state (a
RocksDB directory passed via `--carve-data`), the network exposure (a
reverse-proxy of the customer's choice terminates TLS in front of the
embedded Spring server), and the cryptographic key material (PEM /
PKCS#11 paths the customer provides).

Aryamind SARL, the publisher of CarveTrace, **does not operate any
CarveTrace runtime endpoint** for the customer. We do not receive,
process, or store customer events. We do not phone home, emit
telemetry, or call back. The only routine outbound traffic from a
running CarveTrace JVM is initiated by the customer's configuration:
to the customer's chosen RFC 3161 timestamping authority, optionally
to the OpenTimestamps Bitcoin calendar network, and optionally to the
Blockstream / mempool.space public block-header APIs when the operator
asks `carvetrace verify` to confirm an OpenTimestamps proof against
the live Bitcoin chain.

**Consequence for GDPR Article 28.** Aryamind is *not* a processor for
the customer's CarveTrace events: we do not "process personal data on
behalf of the controller" because we never receive that personal data.
We are a **software vendor** in the GDPR sense — comparable to PostgreSQL
or Apache Kafka — and the Data Processing Agreement template in
`docs/compliance/dpa-template.md` reflects that reality. When a
customer needs a signed processor DPA from us (because their security
team requires one for any vendor whose code touches personal data),
the template covers the residual processing scope: support cases the
customer initiates, where they choose to share log excerpts or sample
events.

**Consequence for the AI Act.** CarveTrace gives the customer's AI
provider role concrete cryptographic evidence for Article 12.1 — 12.4
record-keeping, Annex IV documentation, and human-oversight traceability
(Article 14). The evidence is end-to-end verifiable by any third party
(competent authority, internal auditor, downstream deployer) using the
free Java / Python / WASM verifier — no Aryamind involvement required.

The remainder of this pack documents the deployment model, the data
flows, the GDPR article-by-article position, the security posture, the
customer deployment checklist, what CarveTrace explicitly does *not*
provide, and the roadmap for v0.4 hardening.

---

## 2. Deployment Model and Data Flow

### 2.1 What runs where

```
+-------------------- Customer's infrastructure (any cloud / on-prem) -------------------+
|                                                                                        |
|   +------------------+        +------------------------+        +-------------------+  |
|   | Customer's AI    |  --->  | CarveTrace JVM         |  --->  | Reports dir       |  |
|   | inference        |  emit  | (carvetrace-cli.jar)   | write  | (PDF/HTML/MD/.ctp)|  |
|   | service          |        |   - signs events        |       +-------------------+  |
|   +------------------+        |   - hash-chains them    |                              |
|                               |   - serves UI on :8080  |                              |
|                               +------------------------+                                |
|                                       |                                                 |
|                                       v                                                 |
|                               +------------------------+                                |
|                               | RocksDB on customer    |                                |
|                               | disk (--carve-data)    |                                |
|                               +------------------------+                                |
|                                       |                                                 |
|                                       v (operator-triggered, optional)                  |
|                               +------------------------+                                |
|                               | Reverse-proxy (TLS)    | <--- compliance officer        |
|                               | + customer auth        |      via browser               |
|                               +------------------------+                                |
+----------------------------------------------------------------------------------------+

                          |                                          |
                          | (customer-configured, periodic)          | (operator-triggered)
                          v                                          v
              +--------------------------+              +----------------------------+
              | Customer's chosen        |              | OpenTimestamps Bitcoin     |
              | RFC 3161 TSA             |              | calendars (optional)       |
              | (e.g. FreeTSA, DigiCert) |              | + Blockstream / mempool    |
              +--------------------------+              +----------------------------+

              CarveTrace sends: 32-byte SHA-256 digest.   No payloads, no PII.
```

The CarveTrace JVM is the only piece of CarveTrace code the customer
runs. The verifier sub-projects (`carvetrace-verify-python`,
`carvetrace-verify-wasm`) are optional and run wherever the customer
chooses to verify reports — typically on the auditor's own machine,
offline.

### 2.2 What CarveTrace stores

| Artefact | Storage | Personal data? |
|---|---|---|
| Signed event chain | RocksDB at `--carve-data` (customer disk) | Only what the customer's `@CarveProducer` writes into event payloads — CarveTrace is a generic envelope, see §2.4 |
| TSA RFC-3161 anchor tokens | Inside chain events as `ExternalTimeAnchor` lifecycle events (same RocksDB) | No |
| OpenTimestamps `.ots` upgrades | `ExternalTimeAnchor` + upgrade lifecycle events (same RocksDB) | No |
| Optional sidecar files (`.tsaa`) | Operator-supplied directory | No |
| Generated reports (`.pdf`, `.html`, `.md`, `.json`, `.ctp`) | Operator-supplied `--output` path | Depends on report contents — operator chooses period + filters |
| In-memory report job index | JVM heap of the running server | Job-id strings + status; no event payloads |
| Optional persisted report index | `carvetrace.reports-dir` (CarveTraceProperties, empty by default) | Job metadata only |
| Audit log entries | stdout via Logback → customer's SIEM | user identifier, role, HTTP method, request URI, source IP, outcome verb. No event payloads, no AI Act decision payloads (see §6) |
| Producer signing keys | PEM file path or PKCS#11 the customer wires | N/A (cryptographic key material) |

### 2.3 What CarveTrace sends over the network

Every outbound HTTP call from a running CarveTrace JVM is either
customer-triggered or initiated by an operator-configured schedule.
There is no telemetry, no usage reporting, and no "phone home" of any
kind. The full inventory:

| Destination | Triggered by | Payload | Carries personal data? |
|---|---|---|---|
| Customer-configured RFC 3161 TSA | Periodic anchor (cron schedule the operator picks) or explicit `--tsa-anchor-now` flag | 32-byte SHA-256 digest of chain head | No |
| `*.opentimestamps.org` calendars (Alice, Bob, Finney by default — operator-configurable) | `--opentimestamps` flag on a report or on the periodic anchor | 32-byte SHA-256 digest | No |
| `blockstream.info` + `mempool.space` block-header API | `carvetrace verify` on a report that contains a Bitcoin-confirmed OpenTimestamps proof, when the operator opts in to the cross-check resolver | Public-block-height GETs | No |
| Operator-supplied URIs in event `content_ref` fields | When the verifier resolves a content reference (e.g. to confirm a sidecar payload hash) | None — GETs the operator's chosen URL | Determined entirely by the operator's choice of URI |

There is no other outbound traffic. The two literal `*.carvetrace.com`
string references in the codebase are:

- `https://verify.carvetrace.com/` — used as the base URI passed to the
  openhtmltopdf renderer so that relative URLs in generated HTML
  resolve to a stable canonical prefix. **The URL is never fetched.**
- `https://carvetrace.com/errors/` — used as the RFC 7807
  `type` URI prefix in JSON error bodies returned by the embedded
  Spring server's exception handler. **The URL is never fetched.**

If either string causes a procurement concern (some scanners flag any
public-domain reference as a potential exfil channel), the customer
can verify by inspecting `PdfReportRenderer.java` and
`GlobalExceptionHandler.java` in the open-source tree.

### 2.4 What goes into an "event"

This is the most common question from DPOs. CarveTrace is a **generic
envelope**: the customer's `@CarveProducer` method decides what fields
go into each event. The protocol (defined in
`carvetrace-protocol/lifecycle_event.proto` and friends) provides
event types like `AiInferenceEvent`, `HumanOversightEvent`,
`RetentionEnforcement`, `SubjectKeyRevocation`, `ExternalTimeAnchor` —
each with structured fields the customer chooses to fill or leave empty.

For an AI-inference event, the canonical recommended fields are:

- `model_id` (string — e.g. `"fraud-scorer-v3.2"`)
- `input_data_reference` (URI or hash of the inference input — **the
  customer chooses whether this is a direct value, a URI to a payload
  held elsewhere, or a pseudonym**)
- `decision` (the model output)
- `confidence` (numeric)
- `timestamp_hlc` (auto-stamped by the producer)

Whether any of those fields contains personal data is **a controller
decision the customer makes inside their own
`@CarveProducer`-annotated method**. CarveTrace does not parse,
extract, or interpret payload fields; it signs them, chains them, and
gives the customer the helpers (HMAC pseudonymisation, crypto-shredding,
content-reference indirection) to keep personal data minimised.

The recommended pattern, documented in `docs/ai-compliance-guide.md`
and demonstrated in `carvetrace-samples/sample-ai-inference/`, is:

- Pseudonymise subject identifiers at the producer boundary using
  `HmacPseudonymizer` (per-subject HMAC-SHA-256 with a key the
  operator's `PseudonymKeyStore` holds — see §3 GDPR Art. 6 / Art. 32).
- Reference bulk inputs (images, documents, transcripts) by hash, not
  by value, holding the raw payload in the customer's existing data
  store under its existing retention policy.
- Log only the decision metadata the AI Act actually demands — the
  goal is forensic reconstructability, not a copy of the inference
  request body.

---

## 3. GDPR Article-by-Article Position

This section reads like a DPIA worksheet. For each article, we state
what the article requires, what CarveTrace ships, and what the
customer remains responsible for.

### Article 5 — Principles relating to processing

| 5(1)(a) — Lawfulness, fairness, transparency | Controller obligation; CarveTrace gives the controller cryptographic evidence to *demonstrate* lawful processing after the fact (recital 39 + Art. 5(2) accountability). |
| 5(1)(b) — Purpose limitation | CarveTrace does not aggregate or re-purpose data. Events live in the customer's chain for the retention period the customer declares (Art. 12.3 of the AI Act). |
| 5(1)(c) — Data minimisation | Supported via `HmacPseudonymizer` + content-reference indirection (see §2.4). Whether the customer applies it is a controller decision. |
| 5(1)(d) — Accuracy | Append-only chain; corrections are emitted as new events that reference the corrected event by hash. No silent edits. |
| 5(1)(e) — Storage limitation | `RetentionPolicyDeclaration` + `RetentionEnforcement` + `SubjectKeyRevocation` lifecycle events implement crypto-shredding and archive flows (see `docs/article-12-3-retention.md`). |
| 5(1)(f) — Integrity & confidentiality | ECDSA-P256 signatures + SHA-256 hash-chain (integrity); customer chooses encryption-at-rest for the RocksDB directory + TLS termination at their reverse-proxy (confidentiality). |
| 5(2) — Accountability | This is CarveTrace's headline value: the chain *is* the demonstrable record. Reports verifiable offline by any third party. |

### Article 6 — Lawfulness of processing

Lawful basis is a controller decision per processing activity. CarveTrace
does not select a basis on the controller's behalf. The pattern we
recommend in `docs/ai-compliance-guide.md`:

- For **AI inference logging itself**: usually Art. 6(1)(c) "legal
  obligation" once the AI Act Article 12 record-keeping duty is in
  force for the model in question.
- For **embedded subject identifiers inside event payloads**: same
  lawful basis the customer relies on for the underlying inference.
  Use `HmacPseudonymizer` so the chain stores pseudonyms, not direct
  identifiers, and tie the pseudonym key destruction event
  (`SubjectKeyRevocation`) to the customer's Art. 17 erasure
  workflow (§3 Article 17).

### Article 7 — Conditions for consent

If the customer's lawful basis is consent, CarveTrace's record of
inference includes whichever consent identifier the customer chose to
embed. CarveTrace does not capture or verify consent itself. The
customer's existing consent management system remains the source of
truth; CarveTrace can record (as another event type) the
consent-decision events emitted by that system, giving the auditor a
single chain that spans `consent_granted → inference → human_oversight
→ consent_revoked → retention_enforcement`.

### Article 15 — Right of access

When a data subject requests their data:

- The customer queries their primary store (CarveTrace is **not** a
  primary store of subject data — it stores the inference *event*, not
  the subject record).
- For the inference-history portion of the response, the customer
  filters their CarveTrace chain by the pseudonym corresponding to the
  subject (HMAC of the subject identifier under the pseudonym key).
- `carvetrace report --filter subject-pseudonym=<id>` returns the
  filtered set as a signed PDF + machine-readable JSON.

CarveTrace does not provide a "subject access portal" — it provides
the primitives the customer's existing DSAR workflow uses.

### Article 16 — Right to rectification

Implemented by emitting a `CorrectionEvent` (or domain-equivalent) that
references the original event by hash. The chain preserves both
versions (which is what auditors and regulators expect: see
`docs/threat-model.md` — silent edits would be a tamper signal).
Whether the customer surfaces the corrected version or both versions
to the subject is a controller decision.

### Article 17 — Right to erasure ("right to be forgotten")

This is the article that most often blocks an audit-log product, so
the design merits a full paragraph.

CarveTrace ships **crypto-shredding** as the AI-Act-compatible erasure
mechanism. The customer's DSAR workflow calls
`carvetrace retention shred-subject --subject-pseudonym <id>
--legal-basis "GDPR Article 17" --evidence-hash <hash>`. The CLI:

1. Emits a `SubjectKeyRevocation` lifecycle event into the chain,
   carrying the pseudonym, the legal-basis string, and the timestamp.
2. Destroys the per-subject HMAC key in the operator's
   `PseudonymKeyStore`.
3. Existing events that referenced the subject by pseudonym remain in
   the chain — the hash linkage is preserved, so chain integrity is
   not broken — but any payload field encrypted under the destroyed
   key becomes permanently unintelligible.

From a regulator perspective: "the subject's PII payload is
cryptographically destroyed; the chain entry remains as proof the
inference happened and was logged; the destruction itself is logged."
This satisfies both Article 17 and AI Act Article 12 simultaneously.

Three notes:

- Strategy `DELETE` (physical deletion of the event row) is also
  supported but **not recommended** outside of regulator-mandated
  erasure orders, because it loses the forensic record. The
  `RetentionPolicyValidator` accepts the strategy but the default
  shipped policy uses `ARCHIVE` and the recommended GDPR-driven
  strategy is `CRYPTO_SHRED`.
- The per-subject keystore (`PseudonymKeyStore`) is **operator-wired**
  — the customer chooses HSM, KMS, or filesystem backing. The
  `HmacPseudonymizer` is a thin helper; the security of the key
  destruction is only as strong as the keystore. v0.4 ships a
  turnkey `CryptoShredEnvelope` on top of Google Tink to reduce this
  to a configuration choice.
- If the customer's existing inference store (the customer's
  database) also contains subject data, **erasure there is a separate
  customer responsibility** — CarveTrace cannot erase data it never
  received.

### Article 18 — Right to restriction

Implemented by the customer at the application boundary (mark the
subject as restricted in the customer's primary store; the
`@CarveProducer` stops emitting inference events for restricted
subjects). CarveTrace does not gate event emission; it signs whatever
the customer emits.

### Article 19 — Notification obligation

Application-level. CarveTrace has no opinion.

### Article 20 — Right to data portability

The signed JSON output of `carvetrace report --filter
subject-pseudonym=<id> --format json` is structured, machine-readable,
and includes the cryptographic proof so the receiving controller can
verify the chain of custody. The format is documented in
`docs/protocol-reference.md`.

### Article 21 — Right to object

Application-level; see Article 18.

### Article 22 — Automated individual decision-making

For high-risk AI under the AI Act, Article 22 GDPR + Article 14 AI Act
both apply. CarveTrace records the `HumanOversightEvent` (lifecycle
event type) chained via `intended_after` to the corresponding
inference, giving the auditor a single chain that proves human review
took place and at what time. The protocol fields and use are
documented in `docs/ai-compliance-guide.md` and
`docs/ai-act-events.md`.

### Article 25 — Data protection by design and by default

CarveTrace ships the following by-design defaults:

- The embedded server binds to `127.0.0.1:8080` by default; binding to
  `0.0.0.0` requires the operator to explicitly enable RBAC, or pass
  the `--i-accept-no-auth` flag which is logged at WARN level at
  startup (see `StartupSecurityCheck.java`).
- `PemKeyLoader` refuses to load PEM files whose filesystem
  permissions are world-readable (SEC-007 hardening in v0.3).
- `RetentionPolicyValidator` refuses to accept retention policies
  shorter than the AI Act Article 12.3 minimum (180 days), and
  refuses unknown strategy values.
- The AuditLogger emits **metadata only** (user, role, HTTP verb, URI,
  source IP, outcome) — no event payload contents land in the audit
  log (see §6).
- Cryptographic primitives are fixed to ECDSA-P256 + SHA-256 (no
  algorithm-negotiation surface; no downgrade path).

### Article 28 — Processor

We do not consider Aryamind a processor for the customer's CarveTrace
events because we do not receive them (see §1 Executive Summary). The
DPA template in `docs/compliance/dpa-template.md` covers the residual
support-engagement scope where the customer chooses to share data with
us in connection with a support case.

If the customer's procurement team requires a "full processor DPA" as
a precondition for any code that touches personal data — even
self-hosted software — the DPA template is drafted to meet that bar
while being technically accurate about the limited scope.

### Article 30 — Records of processing activities

CarveTrace gives the customer (the controller) cryptographic
processing records for the inference activities recorded in the chain.
The customer's own Art. 30 register lists "AI inference logging via
CarveTrace" as one processing activity; CarveTrace itself does not
need to appear as a processor in that register.

### Article 32 — Security of processing

The customer's existing infrastructure-security baseline (network
isolation, encryption at rest, key management) applies unchanged.
CarveTrace contributes:

- **ECDSA-P256 signatures** on every event (Java reference
  implementation + Python + WASM verifiers produce byte-identical
  verdicts; see `docs/cross-impl-harness.md`).
- **SHA-256 hash chain** linking each event to its predecessor.
- **Pluggable signer transports** (PEM, PKCS#11; PKCS#11 path enables
  HSM-backed signing without code changes).
- **RBAC** for the embedded server (Spring Security; ADMIN /
  OPERATOR / VIEWER roles documented in `docs/auth-deployment-guide.md`).
- **Audit log** of every access decision (see §6).
- **Refuse-start guardrails** for unsafe configurations (see Article 25).

CarveTrace does **not** ship: encryption at rest for the RocksDB
directory (delegate to filesystem-level encryption — LUKS, dm-crypt,
EBS encryption, etc.); TLS termination (delegate to a reverse proxy);
secrets management for the signing key (delegate to Vault / KMS /
HSM via PKCS#11). The full list of "out of scope" controls is in §7.

### Article 33 — Breach notification (controller → supervisory authority)

A CarveTrace breach in a customer environment is the customer's
incident, on the customer's infrastructure. Aryamind has no visibility
into the customer's runtime and therefore plays no role in the 72-hour
notification clock unless the customer chooses to involve us in
incident response (a billable engagement). If a vulnerability is
discovered in CarveTrace code, we follow the published security
disclosure process (`SECURITY.md` — 48h ack, 7-day triage, 30-day
public disclosure post-fix).

### Article 34 — Breach notification to data subjects

Controller obligation; CarveTrace has no opinion.

### Article 35 — Data Protection Impact Assessment

This document, combined with the customer's documentation of *what
they choose to put into event payloads*, is intended to make the DPIA
straightforward. The §8 deployment checklist is structured as a DPIA
worksheet.

---

## 4. Data Flow Inventory

> Single-page summary of what enters, what exits, what stays. Copy
> verbatim into a DPIA.

| Flow | Direction | Carries | Triggered by | Retention |
|---|---|---|---|---|
| AI inference call → `@CarveProducer` method | Inbound to CarveTrace | Customer-controlled fields (see §2.4) | Customer's application code | Per chain — `RetentionPolicyDeclaration` |
| `@CarveProducer` → RocksDB envelope | Internal | Signed event + chain pointer | Per inference | Per chain — `RetentionPolicyDeclaration` |
| RocksDB → embedded UI (browser) | Outbound from CarveTrace to operator | Filtered event metadata + report PDFs | Operator browser action | Session lifetime; reports persisted per `--output` |
| CarveTrace → customer SIEM (audit log) | Outbound from CarveTrace via stdout | JSON access-decision metadata (user, role, verb, URI, IP, outcome) — NO event payload contents | Every HTTP request to the embedded UI / API | Per customer SIEM retention |
| CarveTrace → customer TSA | Outbound from CarveTrace to a customer-chosen third party | 32-byte SHA-256 digest | Periodic schedule the operator picks, or `--tsa-anchor-now` | TSA retains per their own policy |
| CarveTrace → OpenTimestamps Bitcoin calendars | Outbound to public infrastructure (operator opt-in) | 32-byte SHA-256 digest | `--opentimestamps` flag | Bitcoin chain (permanent, public) |
| Verifier → Blockstream / mempool.space | Outbound (operator opt-in to cross-check) | Block-height GETs | `carvetrace verify` on a Bitcoin-confirmed report | N/A |
| Aryamind ← customer | Inbound to Aryamind via email only | Anything the customer chooses to attach to a support ticket | Customer-initiated support case | Per DPA — 90 days |

No flow originates from CarveTrace toward Aryamind. We have no
ingest endpoint.

---

## 5. Cryptographic Properties

| Property | Implementation | Reference |
|---|---|---|
| Event signature | ECDSA over P-256 with SHA-256, deterministic encoding of the protobuf payload | `carvetrace-sdk-java-core` |
| Chain hash | SHA-256 over `(previous_hash || canonical_event_bytes)` | `protocol-reference.md` |
| Time-of-existence proof | RFC 3161 token from operator-chosen TSA, embedded as `ExternalTimeAnchor` lifecycle event | `docs/tsa-anchoring-guide.md` |
| Long-horizon time anchor | OpenTimestamps → Bitcoin chain | `docs/opentimestamps-guide.md` |
| Pseudonymisation helper | HMAC-SHA-256 keyed per-subject | `HmacPseudonymizer.java` |
| Crypto-shredding | Per-subject HMAC key destruction via `SubjectKeyRevocation` + operator `PseudonymKeyStore` | `docs/article-12-3-retention.md` |
| Cross-impl verification parity | Same byte-level verdict from Java / Python / WASM verifiers; tested by harness | `docs/cross-impl-harness.md`, `docs/verifier-guide.md` |
| Algorithm agility | Intentionally absent — no negotiation, no downgrade surface; algorithm migration is a future protocol-version bump |  |

---

## 6. Logging Behaviour (audit-relevant)

This section answers the most common procurement question: "Does
CarveTrace log personal data anywhere?"

**Short answer.** No. The audit log carries access metadata (user,
role, HTTP method, request URI, source IP, outcome verb) and nothing
else. Event payloads are never written to the audit log. The Logback
configuration sends both the application log and the audit log to
stdout, where the customer's log shipper (Fluent Bit, Vector,
Filebeat, the container runtime's log driver, etc.) routes them to
the customer's SIEM under the customer's existing log-retention policy.

**Audit log entry shape** (one line of JSON per access decision):

```json
{
  "ts": "2026-05-17T09:14:22.481Z",
  "user": "alice@acme.example",
  "role": "OPERATOR",
  "method": "GET",
  "uri": "/api/events/abc123...",
  "ip": "10.42.7.4",
  "outcome": "ACCESS_GRANTED"
}
```

Outcome verbs: `ACCESS_GRANTED`, `ACCESS_GRANTED_RBAC_DISABLED`,
`ACCESS_GRANTED_LOCAL_BYPASS`, `ACCESS_DENIED`, `ACCESS_DENIED:<role>`,
`SUCCESS`, `FAILED`. `OPERATION` records for mutating endpoints carry
the operation name and resource identifier instead of the HTTP URI.

**Application log entry.** Standard Spring Boot lifecycle messages
(startup, shutdown, scheduled-task completion, exception stack traces
when an unexpected error occurs). Event payloads are never logged.
The customer should treat the application log as containing
operational telemetry only.

If a customer's SIEM ingest policy classifies the user / IP fields as
personal data (under recital 30, IP addresses can qualify), the
customer's existing SIEM data-handling policy applies; CarveTrace's
contribution is the data minimisation in what gets emitted in the
first place.

---

## 7. Out of Scope (what CarveTrace explicitly does NOT provide)

Listing these honestly is the fastest way through procurement.

- **At-rest encryption of the RocksDB directory.** Delegate to
  filesystem-level encryption: LUKS / dm-crypt on bare-metal, EBS
  encryption on AWS, Azure Disk Encryption on Azure, GCP persistent
  disk encryption on GCP, or PVC-level encryption on Kubernetes.
- **TLS termination.** The embedded Spring server binds plain HTTP on
  loopback. Customer's reverse proxy (nginx, HAProxy, Envoy, an ALB,
  an ingress controller) terminates TLS. Documented in
  `docs/auth-deployment-guide.md`.
- **Secrets management for the signing key.** The PEM file path is an
  operator-provided argument; PKCS#11 support is shipped for HSM /
  Vault / cloud-KMS backed signing. Wiring is operator responsibility.
- **Identity provider.** The Spring Security RBAC layer expects
  pre-authenticated principals (delegated to the reverse proxy, OIDC
  provider, or SAML IdP the customer chooses). CarveTrace ships
  Basic-auth + dev-mode bypass; production deployments use upstream
  auth.
- **Per-subject keystore implementation.** `PseudonymKeyStore` is an
  interface; v0.3 ships a filesystem reference implementation. v0.4
  ships a Google-Tink-backed `CryptoShredEnvelope` with KMS-backed
  key wrapping; until then, customers wire their own KMS-backed
  implementation.
- **Cryptographic-key rotation automation.** Manual rotation is
  documented; automated rotation orchestration is a v0.4 candidate.
- **DSAR portal / consent-management UI.** CarveTrace gives the
  customer's existing DSAR / consent workflow the primitives (filter,
  shred, export); the customer-facing UI is the customer's existing
  privacy-portal vendor.
- **Multi-tenant isolation.** CarveTrace is **single-tenant by design**.
  One JVM, one chain, one signing key, one RBAC realm. A SaaS provider
  hosting CarveTrace for downstream customers runs one JVM per
  downstream customer.
- **Third-party SOC 2 / ISO 27001 attestation of Aryamind itself.**
  We do not need it — we do not handle customer data. Aryamind's
  internal security practices are documented in `SECURITY.md` and our
  security disclosure process is published there.

---

## 8. Customer Deployment Checklist (DPIA-aligned)

A controller running CarveTrace in production should verify each item.

**Identity & access**

- [ ] Reverse proxy in front of CarveTrace terminating TLS.
- [ ] Spring Security RBAC enabled (`--auth-enabled` or
      `carvetrace.auth.enabled=true`).
- [ ] Pre-authenticated principal injected by the reverse proxy or
      IdP — Basic-auth dev-mode disabled in production.
- [ ] AuditLogger output piped to the customer SIEM.
- [ ] StartupSecurityCheck not bypassed with `--i-accept-no-auth`
      (or, if it is, the rationale is documented and audited).

**Cryptographic key material**

- [ ] Producer signing key on an HSM / KMS / Vault-backed PKCS#11
      token (preferred) or, if PEM, with `0600` filesystem permissions
      (CarveTrace refuses to load looser permissions; SEC-007).
- [ ] Key rotation procedure documented.
- [ ] Pseudonym keystore wired and backed by the customer's KMS.

**Storage & retention**

- [ ] `--carve-data` directory on encrypted storage.
- [ ] `RetentionPolicyDeclaration` configured per AI Act 12.3
      (≥180 days) and per the customer's GDPR Article 5(1)(e) policy.
- [ ] Strategy choice (`ARCHIVE` / `CRYPTO_SHRED` / `DELETE`)
      documented per event type with the legal basis recorded.
- [ ] Archive-segment storage location (if strategy is `ARCHIVE`)
      configured and durable.

**Network exposure**

- [ ] Embedded server bound to loopback or to the reverse-proxy's
      internal interface — never directly to a public network.
- [ ] TSA URL configured (or anchoring intentionally disabled with
      documented rationale).
- [ ] OpenTimestamps + Blockstream / mempool.space access decisions
      documented (enabled / disabled, egress firewall rules).

**Logging & observability**

- [ ] AuditLogger shipped to SIEM.
- [ ] Prometheus scrape endpoint (`/actuator/prometheus`) firewalled
      to the customer's Prometheus only.
- [ ] No additional logging of event payloads added in customer
      `@CarveProducer` overrides (data minimisation review).

**Article 30 register**

- [ ] "AI inference logging via CarveTrace" listed as a processing
      activity, with the lawful basis the customer relies on.
- [ ] Categories of personal data the customer chose to embed in
      event payloads enumerated.

**DSAR readiness**

- [ ] Operator runbook for `carvetrace report --filter
      subject-pseudonym=<id>` (Art. 15).
- [ ] Operator runbook for `carvetrace retention shred-subject` (Art. 17).
- [ ] Pseudonym-resolution path documented (which keystore, which key
      version) so a future DSAR can locate the right pseudonym.

**Vendor management**

- [ ] DPA signed (`docs/compliance/dpa-template.md` reflects the
      single-tenant, no-data-flow-to-Aryamind reality).
- [ ] Security-questionnaire FAQ reviewed (`docs/compliance/security-questionnaire-faq.md`).
- [ ] SECURITY.md disclosure process noted by the customer's
      vulnerability-management team.

---

## 9. Roadmap (compliance-adjacent)

The hardening items the v0.4 milestone targets, in priority order:

1. **Turnkey crypto-shred envelope** on top of Google Tink, with a
   reference KMS-backed `PseudonymKeyStore` for AWS KMS, GCP KMS, and
   Azure Key Vault. Reduces the §3 Article 17 "operator-wired" caveat
   to a configuration choice.
2. **Automated key-rotation orchestration** for producer signing keys.
3. **Third-party penetration test** (Aryamind-funded) with the
   resulting report available under NDA to enterprise prospects.
4. **OIDC-native RBAC** so customers using Auth0 / Okta / Azure AD do
   not need to terminate auth at the reverse proxy.
5. **Operator-side DPIA template generator** — `carvetrace dpia` CLI
   command that introspects the configured RetentionPolicyDeclaration,
   the configured TSA / OTS endpoints, and the configured RBAC, and
   emits a pre-filled DPIA worksheet the customer's DPO can review.

None of these are blockers for v0.3 production deployment in
EU-AI-Act-scope environments; they reduce friction and lower the
operator burden.

---

## 10. References

| Document | Purpose |
|---|---|
| `docs/architecture.md` | Three operational modes + module map |
| `docs/protocol-reference.md` | `.ctp` protocol spec |
| `docs/ai-compliance-guide.md` | AI Act Article 12 sub-article mapping with code samples |
| `docs/article-12-3-retention.md` | Crypto-shredding + retention strategies |
| `docs/security-overview.md` | 5-axis internal security audit |
| `docs/security-known-limitations.md` | Medium-finding list + v0.4 remediation plans |
| `docs/threat-model.md` | Threat model + trust tiers |
| `docs/auth-deployment-guide.md` | RBAC + reverse-proxy integration |
| `docs/tsa-anchoring-guide.md` | RFC 3161 timestamping |
| `docs/opentimestamps-guide.md` | Bitcoin time-anchoring |
| `docs/observability-guide.md` | Prometheus + Grafana wiring |
| `docs/compliance/dpa-template.md` | Data Processing Agreement template (this pack's companion) |
| `docs/compliance/security-questionnaire-faq.md` | Common enterprise security-questionnaire answers |
| `docs/compliance/pitch-compliance-summary.md` | One-page summary for non-DPO stakeholders |
| `SECURITY.md` | Security disclosure process |

---

*This pack is maintained against the CarveTrace v0.3 codebase. When a
customer's compliance review surfaces a question this pack does not
answer, please open an issue at the CarveTrace repository or email
`compliance@aryamind.com` and we will fold the answer back into the
next revision.*
