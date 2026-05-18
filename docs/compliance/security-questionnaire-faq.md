# CarveTrace Security Questionnaire — FAQ

> **Audience.** Enterprise security teams, vendor-risk-management
> teams, and procurement reviewers running a standard vendor
> security questionnaire (CAIQ, SIG, Vendor Security Alliance Questionnaire,
> Vanta Trust Centre items, etc.) against CarveTrace.
>
> **Purpose.** Pre-answer the questions that come up on every
> questionnaire, with a citation to the place in the codebase or
> documentation each answer can be verified against. This means a
> reviewer can complete a questionnaire in an hour instead of a week.
>
> **Format.** Each entry is **Q**, **A**, **Reference**. References
> are paths under the CarveTrace open-source repositories; the
> reviewer can clone and verify.

---

## A. Vendor profile

**A.1 — Who publishes CarveTrace?**

Aryamind SARL, a French société à responsabilité limitée. Solo founder
+ contributors. Registered in France.

**Reference.** `LICENSING.md`, company registration on request.

---

**A.2 — Is CarveTrace open source?**

Yes. The protocol, SDK core, reference verifier, CLI, and embedded UI
are released under the Apache 2.0 licence. Commercial wiring
(enterprise support, hardened deployments, advanced reporting) is
offered under a separate commercial agreement.

**Reference.** `LICENSING.md`, source repositories at
`carvetrace-{protocol,sdk-java-core,verify,cli,verify-python,verify-wasm}`.

---

**A.3 — What is the deployment model?**

Single-tenant, customer-hosted. CarveTrace runs as a JVM artefact
inside the customer's own infrastructure (any cloud, on-prem, or
Kubernetes). Aryamind operates no SaaS endpoint for the customer.

**Reference.** `docs/compliance/compliance-pack.md` §1, §2;
`docs/architecture.md`.

---

**A.4 — How is CarveTrace supported?**

Open-source community support via the GitHub issue tracker. Commercial
support tiers (response SLAs, escalation, deployment review) under
the commercial agreement.

**Reference.** `README.md`, `SECURITY.md` for security-disclosure SLA.

---

## B. Data handling (the most-asked section)

**B.1 — Does Aryamind receive any customer data?**

**No.** Under normal operation, no data flows from a customer's
CarveTrace deployment to Aryamind. There is no ingest endpoint, no
telemetry, no usage reporting, no error-reporting service.

The only circumstance in which Aryamind may incidentally receive
customer data is if the customer chooses to attach logs, sample
events, or configuration files to a support ticket they open.

**Reference.** `docs/compliance/compliance-pack.md` §2.3 (outbound
network calls inventory), `docs/compliance/dpa-template.md` §1.

---

**B.2 — Where is customer data stored?**

On the customer's own infrastructure, in a RocksDB directory the
customer designates with `--carve-data`. CarveTrace does not upload
data to any third-party storage.

**Reference.** `docs/compliance/compliance-pack.md` §2.2;
`CarveTraceProperties.getDataPath()` in `carvetrace-cli/src/main/`.

---

**B.3 — What network calls does the running CarveTrace JVM make?**

All outbound traffic is either operator-triggered or
operator-scheduled. The full inventory:

| Destination | Trigger | Payload |
|---|---|---|
| Customer-chosen RFC 3161 TSA | Periodic anchor or `--tsa-anchor-now` | 32-byte SHA-256 digest |
| OpenTimestamps Bitcoin calendars (operator-configurable) | `--opentimestamps` | 32-byte SHA-256 digest |
| `blockstream.info` + `mempool.space` | `carvetrace verify` with Bitcoin cross-check | Public block-height GETs |
| Customer-supplied `content_ref` URIs | Verifier resolving a reference | GETs the customer's URL |

No outbound call carries personal data. No outbound call goes to
Aryamind.

**Reference.** `docs/compliance/compliance-pack.md` §2.3; source
classes `TsaClient`, `OpenTimestampsClient`,
`BlockstreamMempoolCrossCheckResolver`, `HttpContentResolver`.

---

**B.4 — The codebase contains string references to
`verify.carvetrace.com` and `carvetrace.com/errors/`. Are those
contacted?**

No. Both are document-URI string constants:

- `https://verify.carvetrace.com/` is passed to the openhtmltopdf
  renderer as a base URI so relative-URL resolution in generated
  HTML stays stable; the URL is never fetched.
- `https://carvetrace.com/errors/` is the RFC 7807 `type` URI prefix
  in JSON error bodies returned by the embedded Spring server's
  exception handler; the URL is never fetched.

A reviewer can verify by grepping for the strings and confirming the
callers are renderer/exception-handler code, not an HTTP client.

**Reference.** `PdfReportRenderer.java`, `GlobalExceptionHandler.java`.

---

**B.5 — Does CarveTrace store personal data in logs?**

No. The audit log emits structured JSON with these fields only:
timestamp, user identifier, role, HTTP method, request URI, source
IP, outcome verb. Event payloads are never written to the audit log.
Application logs carry Spring Boot lifecycle messages and exception
stack traces; event payloads are not logged.

Whether the user/IP fields meet a particular jurisdiction's definition
of personal data (e.g. recital 30 GDPR) is a customer-environment
classification; CarveTrace's contribution is the minimisation of what
is emitted in the first place.

**Reference.** `docs/compliance/compliance-pack.md` §6; source
class `AuditLogger.java`.

---

**B.6 — Is event data encrypted at rest?**

Encryption at rest is delegated to the customer's filesystem-layer
encryption (LUKS / dm-crypt on bare-metal, EBS encryption on AWS,
Azure Disk Encryption, GCP persistent disk encryption, PVC encryption
on Kubernetes). CarveTrace does not implement application-layer
RocksDB encryption.

Event integrity is independently guaranteed by ECDSA-P256 signatures
on each event and SHA-256 hash chaining between events.

**Reference.** `docs/compliance/compliance-pack.md` §7 (out of scope);
`docs/security-overview.md`.

---

**B.7 — Is event data encrypted in transit?**

Between the customer's application and the embedded CarveTrace server:
delegated to the customer's TLS-terminating reverse proxy. The
embedded Spring server binds to loopback by default; the customer
fronts it with nginx / HAProxy / Envoy / an ingress controller / a
cloud load balancer.

Between the CarveTrace JVM and the customer-chosen RFC 3161 TSA:
HTTPS to whatever URL the operator configures.

Between the CarveTrace JVM and OpenTimestamps / Blockstream /
mempool.space: HTTPS.

**Reference.** `docs/auth-deployment-guide.md`;
`docs/tsa-anchoring-guide.md`.

---

**B.8 — How are cryptographic keys managed?**

The producer signing key is a PEM file path or a PKCS#11 token
configured by the operator. PKCS#11 enables HSM / Vault / cloud-KMS
backed signing without code changes.

If a PEM file is used, `PemKeyLoader` refuses to load it if the
filesystem permissions are world-readable (SEC-007 in v0.3) — the
process fails to start instead of silently loading a weakly-protected
key.

Key rotation is operator-orchestrated today; automated rotation is on
the v0.4 roadmap.

**Reference.** `docs/auth-deployment-guide.md`;
`docs/security-overview.md`; source class `PemKeyLoader`.

---

**B.9 — How is the embedded server access-controlled?**

Spring Security RBAC with three roles: ADMIN, OPERATOR, VIEWER. The
operator configures authentication delegation (pre-authenticated
principal from reverse proxy / OIDC / SAML; Basic auth and dev-mode
bypass are available for development only).

At startup, `StartupSecurityCheck` refuses to start the server on a
non-loopback bind address unless RBAC is enabled. The unsafe
override (`--i-accept-no-auth`) emits a WARN-level startup log entry
that ships to the customer's SIEM.

Every access decision (granted, denied) is recorded by `AuditLogger`
(see B.5).

**Reference.** `docs/auth-deployment-guide.md`; source classes
`StartupSecurityCheck`, `AuditLogger`.

---

**B.10 — Is the embedded server multi-tenant?**

No. CarveTrace is single-tenant by design: one JVM, one chain, one
signing key, one RBAC realm. A SaaS provider hosting CarveTrace for
downstream customers should run one CarveTrace JVM per downstream
customer.

**Reference.** `docs/compliance/compliance-pack.md` §7; `docs/architecture.md`.

---

## C. GDPR / privacy

**C.1 — Is Aryamind a processor under GDPR Art. 28 for the customer's
CarveTrace data?**

Aryamind's position is that we are a **software vendor**, not a
processor, for the customer's CarveTrace operation — comparable to
PostgreSQL or Apache Kafka — because we do not receive the customer's
data.

For customers whose procurement requires a signed processor DPA
regardless of architecture, we provide the DPA template at
`docs/compliance/dpa-template.md`, drafted to cover the residual
scope (support cases) honestly.

**Reference.** `docs/compliance/compliance-pack.md` §1, §3 Article 28.

---

**C.2 — How does CarveTrace support GDPR Article 17 (right to
erasure)?**

Crypto-shredding via the `SubjectKeyRevocation` lifecycle event +
per-subject HMAC key destruction. The operator runs
`carvetrace retention shred-subject --subject-pseudonym <id>
--legal-basis "GDPR Article 17" --evidence-hash <hash>`. The chain
hash linkage remains intact (so the chain integrity is preserved and
the AI Act Article 12 record-keeping is not broken), while the
payload fields encrypted under the destroyed key become permanently
unintelligible.

**Reference.** `docs/article-12-3-retention.md`;
`docs/compliance/compliance-pack.md` §3 Article 17;
`lifecycle_event.proto`.

---

**C.3 — How does CarveTrace support GDPR Article 15 (right of
access)?**

The operator filters the chain by the subject's pseudonym (HMAC of
the subject identifier under the pseudonym key) and exports the
filtered subset as a signed PDF + machine-readable JSON via
`carvetrace report --filter subject-pseudonym=<id>`. The operator's
existing DSAR workflow wraps this CLI invocation.

**Reference.** `docs/compliance/compliance-pack.md` §3 Article 15;
`docs/cli-reference.md`.

---

**C.4 — Where can a DPO see the full GDPR article-by-article analysis?**

`docs/compliance/compliance-pack.md` §3 covers Articles 5, 6, 7,
15-22, 25, 28, 30, 32-35.

---

**C.5 — What does the customer need to do for GDPR-compliant
deployment?**

The DPIA-aligned checklist in `docs/compliance/compliance-pack.md` §8
walks through identity & access, key material, storage & retention,
network exposure, logging, Art. 30 register, DSAR readiness, and
vendor management.

---

## D. AI Act / regulatory

**D.1 — Which AI Act articles does CarveTrace address?**

Article 12 (record-keeping) sub-articles 12.1, 12.2(a) through (d),
12.3, 12.4. Annex IV technical documentation. Article 14 human
oversight (via the `HumanOversightEvent` lifecycle event chained to
the inference it reviewed).

**Reference.** `docs/ai-compliance-guide.md`;
`docs/ai-act-annex-iv-supplement.md`;
`docs/article-12-3-retention.md`.

---

**D.2 — How is the customer's compliance evidence verifiable by a
regulator without trusting Aryamind?**

The reference Java verifier, the Python verifier
(`carvetrace-verify-python`), and the WebAssembly browser verifier
(`carvetrace-verify-wasm`) are open-source. A competent authority
can clone the verifier, drag-and-drop the customer's signed `.ctp`
report, and confirm chain integrity, signature validity, retention
compliance, and (if OpenTimestamps was used) Bitcoin block-header
inclusion — without ever contacting Aryamind.

The three verifier implementations are tested for byte-identical
verdict parity via the corpus harness.

**Reference.** `docs/verifier-guide.md`; `docs/cross-impl-harness.md`.

---

**D.3 — Are retention durations enforced?**

`RetentionPolicyValidator` refuses to accept any default or
per-event-type duration shorter than 180 days (the AI Act Article
12.3 minimum) and refuses unknown strategy values.

**Reference.** `docs/article-12-3-retention.md`;
`carvetrace-verify` package.

---

## E. Security posture

**E.1 — Has CarveTrace been audited by a third party?**

Not yet for v0.3. A third-party penetration test is funded for the
v0.4 milestone, with the resulting report available under NDA to
enterprise prospects.

The v0.3 internal audit (5-axis: key management, authentication +
RBAC, crypto primitives, attack surface, dependencies) is documented
in `docs/security-overview.md`, with the open Medium-finding list in
`docs/security-known-limitations.md`.

**Reference.** `docs/security-overview.md`;
`docs/security-known-limitations.md`.

---

**E.2 — What is the vulnerability disclosure process?**

Reports to `security@aryamind.com`; PGP key published at
https://aryamind.com/security. Acknowledgement within 48 hours;
triage + severity + fix-by date within 7 days; public disclosure
(CVE if applicable) 30 days after the fix release.

**Reference.** `SECURITY.md`.

---

**E.3 — How are dependencies managed?**

Maven build with explicit version pinning. Dependency vulnerability
scanning runs in CI. The current dependency tree (with attribution) is
in the NOTICE / LICENSE files of each module.

**Reference.** Per-module `pom.xml` files; `LICENSING.md`.

---

**E.4 — What is the threat model?**

Documented at `docs/threat-model.md`. Five attacker classes (external
web attacker, compromised reverse proxy, malicious insider OPERATOR,
compromised TSA, supply-chain CVE), three trust tiers (single-process,
dual-infra, org separation), with explicit "what CarveTrace protects"
and "what is out of scope" lists.

**Reference.** `docs/threat-model.md`; `docs/security-overview.md`.

---

**E.5 — Does CarveTrace include a tamper-detection mechanism?**

Yes. Every event is signed (ECDSA-P256) and hash-chained
(SHA-256). The `RawRecord.previous_hash` field links each event to
its predecessor. Any insertion, deletion, or modification breaks the
chain, which the verifier detects on the next verification run. TSA
anchors + OpenTimestamps Bitcoin anchors provide upper-bounded time
proofs so back-dating attacks are detectable.

The `carvetrace verify --tamper-report` mode emits a dedicated tamper
report with exact event-position pointers for each anomaly.

**Reference.** `docs/tamper-report-guide.md`;
`docs/integrity-checking.md`.

---

## F. Operational concerns

**F.1 — What are the hardware requirements?**

A standard JVM-capable host. Reference deployment: 2 vCPU + 4 GB RAM
+ 50 GB disk handles ~500 events/second sustained with a single
TSA-anchor every 5 minutes. Throughput scales with CPU + disk IOPS;
the bottleneck under sustained high write rates is the ECDSA-P256
signing cost, mitigated by PKCS#11 HSM offload.

**Reference.** `docs/architecture.md` performance notes.

---

**F.2 — Can CarveTrace be deployed on Kubernetes?**

Yes. A Helm chart is provided at `deploy/helm/carvetrace/`. The
kubernetes-specific deployment guide is at
`docs/cloud/kubernetes-deployment.md`.

**Reference.** `docs/cloud/kubernetes-deployment.md`;
`deploy/helm/carvetrace/`.

---

**F.3 — Is there observability tooling?**

Prometheus scrape endpoint at `/actuator/prometheus`. Reference
Grafana dashboards in `docs/grafana/`. The Prometheus model is
pull-only: the customer's own Prometheus scrapes CarveTrace; nothing
is pushed to an external metrics service.

**Reference.** `docs/observability-guide.md`; `docs/grafana/`.

---

**F.4 — How is CarveTrace upgraded?**

CarveTrace ships semantic-versioned releases. The `.ctp` protocol is
versioned; the verifier maintains backward compatibility within a
major version. The upgrade procedure is a normal JVM restart with a
new jar; the RocksDB schema is backward-compatible within a major
version.

**Reference.** `CHANGELOG.md`; `docs/protocol-reference.md`.

---

**F.5 — What is the support / escalation process?**

Open-source: GitHub issue tracker, best-effort response.
Commercial: response SLAs and named-engineer escalation per the
commercial agreement.

For security issues: always `security@aryamind.com`, regardless of
support tier (`SECURITY.md`).

---

## G. Common compliance-framework crosswalks

**G.1 — SOC 2 mapping?**

CarveTrace is software the customer hosts; SOC 2 attestation is
about the operating organisation, not the software. For Aryamind's
own SOC 2 status: not currently attested. The Aryamind operational
footprint is small enough that customers typically accept the
documented disclosure process + the residual-scope DPA in lieu.

The customer's own SOC 2 (where applicable) treats CarveTrace as a
component of the customer's audit-log control. The cryptographic
chain + offline verifier give the customer's SOC 2 auditor a
concrete control to test against.

**Reference.** `SECURITY.md`; `docs/compliance/compliance-pack.md` §7.

---

**G.2 — ISO 27001 mapping?**

CarveTrace contributes to the customer's ISO 27001 A.12.4 (logging
and monitoring) and A.18.1.3 (protection of records) controls. The
cryptographic-chain implementation gives the customer evidence for
A.18.1.3 that exceeds what conventional log-aggregation provides.

Aryamind itself is not currently ISO 27001-certified. See SOC 2
discussion above.

---

**G.3 — NIS2 / DORA mapping?**

For EU customers in scope of NIS2 (essential / important entities) or
DORA (financial-sector ICT-risk management): CarveTrace's signed
event chain supports the "ability to reconstruct events" requirement
in both frameworks. The customer's NIS2 / DORA program treats
CarveTrace as a logging and integrity-evidence control, not as a
managed service.

---

**G.4 — Cyber-resilience (e.g. NCSC, ANSSI, BSI baseline)?**

CarveTrace's design points relevant to national-baseline guidance:
defence-in-depth (refuse-start guardrails, world-readable PEM
refusal, RBAC-required-for-public-bind), least-privilege defaults
(loopback bind, RBAC roles), and integrity-by-cryptography
(append-only chain, signed events, time anchors). Specific control
mapping is on request — please open an issue or contact
`compliance@aryamind.com`.

---

## H. Procurement / contractual

**H.1 — Does Aryamind sign customer-specific DPAs?**

We start from the DPA template at
`docs/compliance/dpa-template.md`, which reflects the single-tenant
no-data-flow-to-Aryamind reality. We accept reasonable
customer-specific redlines and will negotiate in good faith.

We push back on customer DPAs drafted for a SaaS-processor model
(e.g. clauses requiring "Aryamind must encrypt customer data at
rest" — we do not hold customer data) because signing a DPA we
cannot perform against would be misleading. We will explain the
architectural reason for each pushback.

---

**H.2 — Does Aryamind sign customer-specific MSAs / NDAs?**

NDAs: yes, the standard pattern is a mutual NDA before commercial
discussions. MSAs / DPAs: per H.1, we start from our templates.

---

**H.3 — Where is Aryamind incorporated?**

France (SARL).

---

**H.4 — Does Aryamind carry cyber-liability insurance?**

Coverage details on request, under NDA.

---

**H.5 — Who are the principal contacts?**

| Topic | Contact |
|---|---|
| General / sales | `hello@aryamind.com` |
| Compliance / DPO-equivalent inquiries | `compliance@aryamind.com` |
| Security disclosures | `security@aryamind.com` (PGP at https://aryamind.com/security) |
| Support cases (commercial customers) | Per commercial agreement |

---

## I. Frequently asked closing questions

**I.1 — What is the single biggest risk a customer accepts by adopting
CarveTrace?**

The honest answer: **operator-implemented `PseudonymKeyStore`**. v0.3
ships a filesystem reference implementation; production deployments
should back it with the customer's KMS. The crypto-shredding
guarantee for GDPR Article 17 is only as strong as the key store. A
turnkey Google-Tink-backed envelope with cloud-KMS bindings ships in
v0.4.

The second biggest: **TLS termination + RBAC are operator
responsibilities**. The refuse-start guardrails prevent the worst
foot-gun (publicly bound, no auth), but the actual TLS + IdP wiring
sits with the customer's platform team.

---

**I.2 — What is the single biggest reason customers choose CarveTrace
over building it themselves?**

The cross-implementation verifier parity. Java + Python + WASM
verifiers produce byte-identical verdicts. A regulator can verify a
report in a browser, offline, without trusting Aryamind. Building
that property in-house — and then maintaining it across protocol
revisions — is the unglamorous engineering most teams underestimate.

---

*This FAQ is maintained against the CarveTrace v0.3 codebase. To
suggest additions, open an issue or email `compliance@aryamind.com`.*
