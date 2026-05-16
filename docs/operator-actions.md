# Operator Actions — CarveTrace v0.2.1

This document consolidates every operator action required to bring
CarveTrace from current local state (v0.2.1 code complete) to fully
deployed and published state. Code-side cleanup is complete; everything
below requires human decision or external account access.

## Status legend

- **TODO** — concrete action item, ready to execute when operator chooses
- **DECISION** — needs an operator decision before any action
- **PARKED** — known but no urgency, no commitment

---

## GitHub repository management

| Item | Status |
|---|---|
| Archive the 15 `aryamind-tech/carvetrace-*` GitHub repos via the Settings → Archive flow (read-only on GitHub) | **TODO** |
| Push CarveTrace local commits (~250 across 13 repos accumulated this session + prior) to public repos | **TODO** |
| Tag `v0.2.1` once everything stabilised (recommend tagging after Discovery feedback) | **TODO** |
| Create `aryamind-tech/carvetrace-*` GitHub repos if not already on GitHub | **TODO** |
| Decide carvetrace-license-issuer creation (if commercial model warrants) | **DECISION** |

## Domain and DNS

| Item | Status |
|---|---|
| Register `carvetrace.com` apex domain | **DONE** (2026-05-16) |
| Register `carvetrace.io` apex domain (optional, brand-protection) | **DECISION** |
| Configure DNS for `verify.carvetrace.com` (CNAME to Cloudflare Pages target) | **TODO** |
| Decide retention of `carvetrace.com` apex (keep / redirect / release) | **DECISION** |
| Decide retention of `verify.aryamind.ma` (current public Carvetrace verifier) | **DECISION** |

## Cloudflare Pages

| Item | Status |
|---|---|
| Configure `carvetrace-verify-wasm/` deployment to `verify.carvetrace.com` (Cloudflare Pages project + GitHub Actions secrets `CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_ACCOUNT_ID`) | **TODO** |
| Bind `CARVETRACE_CROSS_REPO_PAT` secret for cross-impl conformance workflow | **TODO** |
| Take down or 301-redirect `verify.carvetrace.com` (if registered) and `verify.aryamind.ma` deployments | **TODO** |
| First production deploy + smoke-test via DevTools network tab | **TODO** |

## Maven Central

| Item | Status |
|---|---|
| Decide deprecation policy for any prior public publications under the legacy `io.carvetrace.*` / `ma.aryamind.carvetrace.*` groupIds (all 11 repos unified on `com.carvetrace` on 2026-05-16) | **DECISION** |
| Publish `com.carvetrace.*` artifacts (11 Java repos in dependency order) | **TODO** |
| Confirm Sonatype Central Portal credentials (`OSSRH_TOKEN_USER`, `OSSRH_TOKEN_PASSWORD`) still valid | **TODO** |
| Bind GPG signing key for release artifacts | **TODO** |
| First release dry-run (`-DautoPublish=false`) on Sonatype before flipping `autoPublish=true` | **TODO** |

## Trademark and IP

| Item | Status |
|---|---|
| File OMPIC (Morocco) trademark for "CarveTrace" | **TODO** |
| File EUIPO (EU) trademark for "CarveTrace" via Paris Convention priority claim from OMPIC | **TODO** |
| Update `LICENSING.md` if needed post-filing | **TODO** (deferred until filings clear) |
| Decide retention of "Carvetrace" trademark filings (if any were submitted) | **DECISION** |

## Commercial planning

| Item | Status |
|---|---|
| Define CarveTrace commercial licensing model (per-producer / per-event / flat enterprise / hybrid) | **DECISION** |
| Decide fate of `carvetrace-license-issuer/` (convert to `carvetrace-license-issuer/`, or retire) | **DECISION** |
| Write pricing one-pager | **TODO** (depends on model decision) |
| Write comparison sheet vs immudb / SQL Server Ledger / equivalents | **TODO** |
| Sales deck (or one-pager + demo flow + FAQ as substitute) | **TODO** |
| Decide channel strategy: direct enterprise sales vs partner / SI route | **DECISION** |

## Discovery calls preparation

| Item | Status |
|---|---|
| Identify 5-10 qualified prospects (HR Tech / Healthcare AI / French + Moroccan grands comptes) | **TODO** |
| Demo script for a 30-min Discovery call (covers: 30s pitch, sample reconcile run, .ctp drag-drop in WASM SPA, Q&A) | **TODO** |
| FAQ doc anticipating compliance / cost / SLA / data-residency / vendor-lock-in questions | **TODO** |
| Aryamind / founder bio one-pager | **TODO** |
| Practice runs against an internal "tough auditor" persona before any real prospect call | **TODO** |

## CI / CD secrets

| Item | Status |
|---|---|
| Bind `OSSRH_TOKEN_USER` / `OSSRH_TOKEN_PASSWORD` to GitHub Actions for the 11 Maven repos | **TODO** |
| Bind `CLOUDFLARE_API_TOKEN` / `CLOUDFLARE_ACCOUNT_ID` for the WASM SPA deploy | **TODO** (depends on Cloudflare) |
| Bind `CARVETRACE_CROSS_REPO_PAT` for cross-repo PR coordination | **TODO** |
| Rotate any leaked Carvetrace-era secrets (audit by greping commit log + key servers) | **DECISION** + **TODO** |

## Telemetry receiver (optional / deferred)

| Item | Status |
|---|---|
| Deploy `carvetrace/tools/telemetry-receiver/` (Cloudflare Worker + D1) to `telemetry.carvetrace.com` if telemetry is desired | **PARKED** (carryover from Carvetrace; CarveTrace may want a different shape) |

## R2 / artifact storage

| Item | Status |
|---|---|
| Decide retention of Cloudflare R2 buckets used during Carvetrace Stage B push (release tarballs) | **DECISION** |
| Migrate to new bucket naming under `carvetrace-*` if continuing | **TODO** |
| Audit + purge any orphaned `carvetrace-witness` / `carvetrace-store` release artifacts post-archive | **TODO** |

## Maven groupId migration cleanup

Pre-2026-05-16, two groupIds were in play : `io.carvetrace` (carvetrace-cli,
sdk-java-pro, sdk-spring-boot-starter) and `ma.aryamind.carvetrace` (other 8
repos). Both have been unified under `com.carvetrace` (reverse-DNS of the
new carvetrace.com apex) — see the per-repo `refactor: groupId ... → com.carvetrace`
commits dated 2026-05-16.

| Item | Status |
|---|---|
| Align all 11 Java repos' poms on `com.carvetrace` | **DONE** (2026-05-16) |
| Update Sonatype Central Portal coordinates accordingly | **TODO** |

## SendGrid / customer comms

| Item | Status |
|---|---|
| Verify `aryamind.ma` SendGrid sender is still bound | **TODO** |
| Update any prior customer comms (none yet for production customers — empty queue) | **PARKED** |

---

## Done (no operator action needed)

Items resolved by recent work orders (CARVETRACE.V02.SHIP,
CARVETRACE.REBRAND.SHIP, CARVETRACE.MIGRATE, CARVETRACE.V021.CLEANUP) and
fully closed:

- ✅ `Owp*` / `Carvetrace*` class renames + magic-byte flip + proto cascade (REBRAND.SHIP)
- ✅ 22-fixture cross-impl corpus regen + acceptance decision (V021.CLEANUP Phase 6)
- ✅ Comprehensive Micrometer instrumentation across producer / TSA / outbox / reconcile / verify (V021.CLEANUP Phase 3)
- ✅ Project-wide Checkstyle `*` import cleanup (V021.CLEANUP Phase 4) — `mvn test` runs clean WITHOUT `-Dcheckstyle.skip` on all 11 Java repos
- ✅ Spring Boot starter pom dependency declaration fix (V021.CLEANUP Phase 1)
- ✅ WASM SPA sample files regenerated with CTP1 magic (V021.CLEANUP Phase 2)
- ✅ Carvetrace meta-repo archived locally (V021.CLEANUP Phase 5)
- ✅ Cloud deployment guides (AWS / Azure / GCP / Kubernetes) (V02.SHIP Phase 5)
- ✅ Reference Helm chart skeleton (V02.SHIP Phase 5)
- ✅ Dockerfiles for `sample-ai-inference` and `carvetrace-cli` (V02.SHIP Phase 4)
- ✅ Grafana dashboard JSON + observability-guide.md (V02.SHIP Phase 3 + V021.CLEANUP Phase 3.6)
- ✅ Top-level `README.md` + `roadmap.md` + `capabilities-inventory.md` v0.2.0/v0.2.1 markers (V02.SHIP Phase 6)
- ✅ 12 `carvetrace-*` repos archived locally with `ARCHIVE.md` markers (CARVETRACE.MIGRATE Phase 4 + earlier batch)

The only known-but-deferred technical item is
`carvetrace_reconcile_anomalies_total{anomaly_type}` (V021.CLEANUP Phase 3.4
documented this as scheduled for v0.2.2).

## Auth configuration required before customer rollout (v0.2.3)

CarveTrace v0.2.3 introduces three-tier RBAC via reverse-proxy authentication.
Before rolling out to a customer, the operator must :

1. **Decide on the SSO provider.** Okta / Azure AD / Keycloak / Google
   Workspace are all supported via OIDC. The customer's existing IdP is the
   right answer ; CarveTrace doesn't add its own user store.

2. **Configure the IdP application.**
   - Register an OIDC client with redirect URI
     `https://<host>/oauth2/callback`.
   - Ensure the ID token carries a `groups` claim. For Azure AD this requires
     adding a groups claim under **Token configuration** ; for Okta it
     requires a groups claim filter in the application's Sign-On settings ;
     for Keycloak it requires a Group Membership protocol mapper ; for Google
     Workspace it requires Cloud Identity Premium OR a single-role
     email-domain model. See [`auth-deployment-guide.md`](auth-deployment-guide.md).

3. **Choose the proxy pattern.**
   - Kubernetes : `oauth2-proxy` sidecar (recommended).
   - Traefik : `forwardAuth` middleware against an `oauth2-proxy` service.
   - Bare-metal / VM : nginx `auth_request` against `oauth2-proxy`.

4. **Map the IdP groups to CarveTrace roles** in `application.yml` :
   ```yaml
   carvetrace.rbac.role-mappings:
     VIEWER:   { groups: [<idp-viewer-group>] }
     OPERATOR: { groups: [<idp-operator-group>] }
     ADMIN:    { groups: [<idp-admin-group>] }
   ```

5. **Test the auth flow before going live.** Use the Phase 7 smoke pattern :
   ```bash
   curl -H "X-Auth-Request-User: test@example.com" \
        -H "X-Auth-Request-Groups: <idp-admin-group>" \
        http://<bind>:8080/api/v1/auth/me | jq
   ```
   Verify the response carries the expected role + `permittedOperations`.

6. **Confirm safe-startup contract.** With RBAC enabled, the
   StartupSecurityCheck must log
   `StartupSecurityCheck : public bind (...), RBAC enabled — proxy expected
   to inject ... authentication headers.` at INFO level. If you see the
   REFUSING TO START message, fix the config before exposing the port.

7. **Verify audit-log shipping.** The dedicated `AUDIT` SLF4J logger emits
   single-line JSON records on every access decision + every mutating
   operation. Wire your log shipper (Fluent Bit, Vector, etc.) to route
   the `AUDIT` logger to the customer's SIEM.
