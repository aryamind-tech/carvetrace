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
| Archive the 15 `aryamind-tech/onde-*` GitHub repos via the Settings → Archive flow (read-only on GitHub) | **TODO** |
| Push CarveTrace local commits (~250 across 13 repos accumulated this session + prior) to public repos | **TODO** |
| Tag `v0.2.1` once everything stabilised (recommend tagging after Discovery feedback) | **TODO** |
| Create `aryamind-tech/carvetrace-*` GitHub repos if not already on GitHub | **TODO** |
| Decide carvetrace-license-issuer creation (if commercial model warrants) | **DECISION** |

## Domain and DNS

| Item | Status |
|---|---|
| Register `carvetrace.com` apex domain | **TODO** |
| Register `carvetrace.io` apex domain (optional, brand-protection) | **DECISION** |
| Configure DNS for `verify.carvetrace.com` (CNAME to Cloudflare Pages target) | **TODO** (depends on first row) |
| Decide retention of `onde.io` apex (keep / redirect / release) | **DECISION** |
| Decide retention of `verify.aryamind.ma` (current public Onde verifier) | **DECISION** |

## Cloudflare Pages

| Item | Status |
|---|---|
| Configure `carvetrace-verify-wasm/` deployment to `verify.carvetrace.com` (Cloudflare Pages project + GitHub Actions secrets `CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_ACCOUNT_ID`) | **TODO** (depends on domain) |
| Bind `CARVETRACE_CROSS_REPO_PAT` secret for cross-impl conformance workflow | **TODO** |
| Take down or 301-redirect `verify.onde.io` (if registered) and `verify.aryamind.ma` deployments | **TODO** |
| First production deploy + smoke-test via DevTools network tab | **TODO** |

## Maven Central

| Item | Status |
|---|---|
| Decide deprecation policy for `io.onde.*` and `ma.aryamind.onde.*` groupIds | **DECISION** |
| Publish `ma.aryamind.carvetrace.*` artifacts (11 Java repos in dependency order) | **TODO** |
| Confirm Sonatype Central Portal credentials (`OSSRH_TOKEN_USER`, `OSSRH_TOKEN_PASSWORD`) still valid | **TODO** |
| Bind GPG signing key for release artifacts | **TODO** |
| First release dry-run (`-DautoPublish=false`) on Sonatype before flipping `autoPublish=true` | **TODO** |

## Trademark and IP

| Item | Status |
|---|---|
| File OMPIC (Morocco) trademark for "CarveTrace" | **TODO** |
| File EUIPO (EU) trademark for "CarveTrace" via Paris Convention priority claim from OMPIC | **TODO** |
| Update `LICENSING.md` if needed post-filing | **TODO** (deferred until filings clear) |
| Decide retention of "Onde" trademark filings (if any were submitted) | **DECISION** |

## Commercial planning

| Item | Status |
|---|---|
| Define CarveTrace commercial licensing model (per-producer / per-event / flat enterprise / hybrid) | **DECISION** |
| Decide fate of `onde-license-issuer/` (convert to `carvetrace-license-issuer/`, or retire) | **DECISION** |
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
| Rotate any leaked Onde-era secrets (audit by greping commit log + key servers) | **DECISION** + **TODO** |

## Telemetry receiver (optional / deferred)

| Item | Status |
|---|---|
| Deploy `onde/tools/telemetry-receiver/` (Cloudflare Worker + D1) to `telemetry.carvetrace.com` if telemetry is desired | **PARKED** (carryover from Onde; CarveTrace may want a different shape) |

## R2 / artifact storage

| Item | Status |
|---|---|
| Decide retention of Cloudflare R2 buckets used during Onde Stage B push (release tarballs) | **DECISION** |
| Migrate to new bucket naming under `carvetrace-*` if continuing | **TODO** |
| Audit + purge any orphaned `onde-witness` / `onde-store` release artifacts post-archive | **TODO** |

## Maven groupId migration cleanup

Pre-V02.SHIP commits used `io.carvetrace` as the groupId in
`carvetrace-cli/pom.xml`; other repos use `ma.aryamind.carvetrace`.
Decision pending on the canonical groupId.

| Item | Status |
|---|---|
| Decide canonical groupId (`ma.aryamind.carvetrace` matches the OMPIC entity) | **DECISION** |
| Align all 11 Java repos' poms on the chosen groupId | **TODO** (depends on decision) |
| Update Sonatype Central Portal coordinates accordingly | **TODO** |

## SendGrid / customer comms

| Item | Status |
|---|---|
| Verify `aryamind.ma` SendGrid sender is still bound | **TODO** |
| Update any prior customer comms (none yet for production customers — empty queue) | **PARKED** |

---

## Done (no operator action needed)

Items resolved by recent work orders (CARVETRACE.V02.SHIP,
CARVETRACE.REBRAND.SHIP, ONDE.MIGRATE, CARVETRACE.V021.CLEANUP) and
fully closed:

- ✅ `Owp*` / `Onde*` class renames + magic-byte flip + proto cascade (REBRAND.SHIP)
- ✅ 22-fixture cross-impl corpus regen + acceptance decision (V021.CLEANUP Phase 6)
- ✅ Comprehensive Micrometer instrumentation across producer / TSA / outbox / reconcile / verify (V021.CLEANUP Phase 3)
- ✅ Project-wide Checkstyle `*` import cleanup (V021.CLEANUP Phase 4) — `mvn test` runs clean WITHOUT `-Dcheckstyle.skip` on all 11 Java repos
- ✅ Spring Boot starter pom dependency declaration fix (V021.CLEANUP Phase 1)
- ✅ WASM SPA sample files regenerated with CTP1 magic (V021.CLEANUP Phase 2)
- ✅ Onde meta-repo archived locally (V021.CLEANUP Phase 5)
- ✅ Cloud deployment guides (AWS / Azure / GCP / Kubernetes) (V02.SHIP Phase 5)
- ✅ Reference Helm chart skeleton (V02.SHIP Phase 5)
- ✅ Dockerfiles for `sample-ai-inference` and `carvetrace-cli` (V02.SHIP Phase 4)
- ✅ Grafana dashboard JSON + observability-guide.md (V02.SHIP Phase 3 + V021.CLEANUP Phase 3.6)
- ✅ Top-level `README.md` + `roadmap.md` + `capabilities-inventory.md` v0.2.0/v0.2.1 markers (V02.SHIP Phase 6)
- ✅ 12 `onde-*` repos archived locally with `ARCHIVE.md` markers (ONDE.MIGRATE Phase 4 + earlier batch)

The only known-but-deferred technical item is
`carvetrace_reconcile_anomalies_total{anomaly_type}` (V021.CLEANUP Phase 3.4
documented this as scheduled for v0.2.2).
