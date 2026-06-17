# CarveTrace pen-test scope + vendor shortlist

**Authored 2026-06-17. Used to scope the first annual third-party penetration
test against the CarveTrace surface, as committed in the public
/security page.**

## Scope of the test

The first pen-test covers two distinct surfaces. Both are in scope ; vendors
are asked to quote them as separate engagements that can run in parallel.

### Surface 1 — Public verifier (verify.carvetrace.com)

**What it is :** a static page hosting a WASM verifier that runs entirely in
the visitor's browser. No backend. No customer data. No authentication.
Drag-and-drop verification of CarveTrace evidence bundles.

**Assets in scope :**
- The hosting layer (Cloudflare Pages, DNS, TLS termination).
- The static asset bundle : HTML, CSS, JS, the WASM binary, the sample
  bundles, the bundle-verifier script.
- The Content-Security-Policy + headers.
- The bundle-verifier WASM code itself.

**Adversary model :**
- Untrusted visitor (anonymous, possibly malicious bundle).
- MITM attacker on the visitor's network.
- Supply-chain attacker who has compromised one of the upstream Rust /
  npm dependencies used to build the WASM bundle.

**Out of scope :**
- Cloudflare's edge infrastructure (their pen-tests cover that ; we trust
  the Cloudflare SOC 2).
- The visitor's browser.
- Any customer-side CarveTrace deployment.

**Specific test cases we want exercised :**
1. **Malicious bundle handling** : can a crafted ZIP cause the verifier to
   crash, panic, leak memory across requests, or claim VERIFIED where it
   shouldn't ? Bring fuzz corpora.
2. **DOM-XSS via bundle content** : if a bundle's report.html or
   COMPLIANCE_NOTE.md contains script content, does the verifier sanitize
   correctly ?
3. **CSP bypass attempts** : the page enforces strict CSP. Can a creative
   bundle attribute, iframe, or asset loading trick bypass it ?
4. **Supply-chain compromise simulation** : if a malicious dependency were
   added to the build, would the cross-implementation conformance canary
   catch verdict-divergence ?
5. **TLS / mixed-content / referrer-policy compliance** : the page commits
   to no-referrer ; verify.
6. **Service-worker abuse** : does the page register one, and if so, what's
   its scope ?
7. **Sub-resource integrity** : every asset loaded should be same-origin
   and either SRI-pinned or inline. Audit.

### Surface 2 — Commercial software release (carvetrace-cli, SDKs)

**What it is :** the CLI + embedded Spring Boot server + Java SDKs + adapters
that customers install on their own infrastructure. Self-hosted.

**Assets in scope :**
- The CLI JAR / shaded launcher (target/carvetrace).
- The Spring Boot REST API (`carvetrace serve`).
- The Java SDK (carvetrace-sdk-java + Spring Boot starter).
- The producer-side adapters (RocksDB, JDBC, Kafka, S3, File).
- The cryptographic signing path (event signing, TSA anchoring, bundle
  signing).
- The verifier-side libraries the CLI invokes for `carvetrace verify-bundle`.

**Adversary model :**
- Network attacker on the deployment's LAN (assumes mTLS or VPN-protected
  internal network, but tests should challenge that assumption).
- Authenticated operator (RBAC role) trying to escalate privileges.
- Malicious payload from a producer SDK call (e.g. via a deployer's
  compromised upstream system) trying to corrupt the chain or sign
  forgeable events.
- Storage-layer attacker with read-write access to the RocksDB directory.

**Out of scope :**
- The HSM the customer manages their producer signing key in (the customer
  pen-tests their HSM).
- The customer's network perimeter.
- The customer's identity provider (the CLI federates ; the IdP pen-tests
  itself).

**Specific test cases we want exercised :**
1. **Authentication bypass** on the REST API. The operator UI is gated by
   reverse-proxy auth + RBAC ; can a crafted header chain bypass either ?
2. **Chain integrity** : can an attacker with RocksDB write access tamper
   without detection ? The chain integrity check (`carvetrace integrity`)
   should catch it ; verify.
3. **Signing-key extraction** : can a payload, log, or stack trace surface
   bytes that approximate the signing key ? Memory-disclosure side
   channels included.
4. **Bundle verification correctness** : pen-test the
   `carvetrace verify-bundle` path against adversarial bundles. We have
   a cross-impl harness ; what does it miss ?
5. **TSA token forgery** : can an attacker present a fabricated RFC 3161
   token that passes our path validation ? The PKIX hardening should
   reject it ; verify.
6. **SQL injection** in the JDBC adapter (if the deployment uses JDBC for
   the chain).
7. **Deserialization** in the protobuf parsers + the Spring Boot
   message handlers.
8. **JWT / token handling** in the operator UI auth layer.
9. **Race conditions** in the RocksDB writer + the outbox draining +
   the chain head store.
10. **Resource exhaustion** : can a crafted producer flood the chain ?
    Idempotency tokens + outbox rate-limiting are the defense ; pen-test
    them.

## Testing approach we want

- **Black-box + grey-box.** Start without access ; we provide source code
  access after the first 2 weeks for the grey-box phase.
- **No reading-only-test-data restriction.** All findings against
  production-like deployments are in scope. We will host a dedicated
  staging deployment + a fresh chain for the test.
- **Written report + read-out** in EN.
- **CVSS v4 scoring** with our environmental modifiers documented per
  finding.
- **Coordinated disclosure** : 90 days from triage to public disclosure ;
  shorter for actively-exploited findings.

## Deliverables we expect

1. **Findings report** — per-finding : description, reproduction steps,
   CVSS v4 base + environmental score, remediation recommendation,
   verification check.
2. **Executive summary** suitable for sharing with prospects' security
   teams in pre-sales.
3. **Re-test of remediation** within 60 days of initial report.
4. **Letter of attestation** stating the scope + date + summary of
   findings (count by severity, no detail). This is the artifact we share
   with prospects' procurement.
5. **Optional : board read-out** at the management review meeting.

## Vendor shortlist (EU-resident, credible at small-vendor scale)

Quotes will vary widely. The target band for both surfaces : €15K–€35K
for a 2-week engagement plus re-test.

| Vendor | EU office | Reputation | Notes |
|---|---|---|---|
| **Cure53** | Germany | Best-in-class for web + WASM ; deep open-source contributor base. Likely top of the recommendation list. | Premium pricing ; possibly out of band. |
| **NCC Group** | UK + EU offices | Industrial-grade ; safe procurement choice. | UK-HQ ; some EU procurement teams prefer EU-resident. |
| **SySS** | Germany | Excellent on cryptographic implementations + protocol-level testing. Strong fit for surface 2. | Mid-band pricing. |
| **Securitum** | Poland | Strong on web + dev-friendly engagement model. | Lower-cost ; good fit for a first engagement. |
| **Synacktiv** | France | French SARL ; native French-language deliverables. Excellent on deep system testing. | Mid-band ; SARL-to-SARL relationship. |
| **HackTracking** | Spain | Smaller boutique ; agile engagement model. | Best for a smaller-scope iteration. |
| **Almond / IT Glue Security** | France | French boutiques ; good relationships with French enterprise procurement. | Variable quality across consultants ; pick named consultants. |

**Recommended approach :** RFQ 3 vendors. Default trio :
- **Synacktiv** (French SARL-to-SARL, surfaces 1 + 2).
- **Cure53** (premium quote on surface 1, for the WASM expertise).
- **SySS** (German cryptographic specialism, surface 2).

Pick the best-value of the three. If budget allows, take Synacktiv (relationship
+ language + visibility) + Cure53 (specialist depth on surface 1) as a pair.

## Scheduling target

- **RFQ sent** : Q3 2026 once we have the first signed pilot in flight.
- **Engagement** : 2-week test, last week of Q3 / first week of Q4.
- **Report received** : within 2 weeks of test completion.
- **Remediation + re-test** : Q4 2026.
- **Letter of attestation** : Q4 2026, used in pre-sales for 2027 cycles.

## Budget approval gate

This is a founder-only call (€15K–€35K is non-trivial for a pre-revenue
SARL). Defer engagement until the first pilot revenue is in. Mark as a
Session 5+ TODO with the pilot-revenue gate.

## What we publish on the website

After remediation is complete :

- A line on /security saying "annual third-party pen-test conducted, last
  test [vendor], [quarter] [year]."
- A line on the /trust page same.
- The letter of attestation available on request for prospects under NDA
  (don't publish full findings — invites copycat exploits).
- A timeline + remediation summary in the SECURITY.md of the affected repos.
