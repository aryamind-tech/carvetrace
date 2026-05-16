# CarveTrace roadmap

Snapshot of what's shipped, what's in-flight, and what's deferred.
Authoritative dates + commit refs live in the per-version shipping
reports under `/tmp/carvetrace-*-shipped.md` (per Claude session); this
doc summarises across them.

## v0.1.x — shipped

### v0.1.0 (2026-05-13 pivot from Carvetrace)
- Reconcile (`carvetrace reconcile`) — diff `.ctp` vs source-of-truth.
- Three operational modes: live embedded, bridge, batch migration.
- Java SDK + verifier + CLI + sample apps.

### v0.1.1
- Foundation crypto fixes (issues 12.1, 12.4 RESOLVED).
- `carvetrace reconcile --carve-data` (RocksDB secondary mode).
- `CanonicalReport` proto + Attestation.
- 4 multi-format renderers (HTML / PDF / MD / JSON).
- `carvetrace report` (periodic chain audit).
- `carvetrace prove-event` (single-event spotlight + Merkle proof).
- `carvetrace verify` (unified offline verifier).
- TSA RFC 3161 stack (`TsaClient`, `TsaAnchorService`,
  `CarveTsaAutoConfiguration`, `TsaAnchorVerifier`).
- `@CarveOutboxProducer` (JPA-backed outbox in Spring Boot starter).

### v0.1.2
- `OwpFileReader` forward-compat: accepts both `OWP1` and `CTP1` magic.
- Multi-format report renderer in `carvetrace-verify-python`.

## v0.2.0 — shipped 2026-05-15

- **WASM Verifier SPA** — Rust+WebAssembly drag-and-drop verifier at
  `carvetrace-verify-wasm/`. Forked from `carvetrace-verify-wasm` during the
  CARVETRACE.MIGRATE work order. 35/35 cargo tests green.
- **OWP→CTP no-back-compat rebrand** — every `Carvetrace*` / `Owp*`
  identifier flipped to `Carve*` / `Ctp*` (REBRAND.SHIP). Proto
  package `carvetrace.witness.v1` → `carvetrace.witness.v1`. Magic byte
  `OWP1` → `CTP1` with no back-compat. Cross-impl harness GREEN on
  regenerated fixtures (4 valid + 18 tampered).
- **Observability foundation** — `/actuator/carvetrace` endpoint,
  Grafana dashboard JSON, `observability-guide.md`.
- **Cloud deployment story** — `cloud-deployment-guide.md` overview +
  AWS / Azure / GCP / Kubernetes guides + Helm chart skeleton at
  `deploy/helm/carvetrace/` + Dockerfiles for sample-ai-inference and
  carvetrace-cli.
- **Carvetrace decommissioning** — 12 `carvetrace-*` repos archived (`ARCHIVE.md`
  markers). `carvetrace-decommission.md` operator runbook.

### v0.2.0 — known deferrals

- **Comprehensive Micrometer instrumentation** of producer / TSA /
  outbox / reconcile / verifier / chain-state metrics. Catalogued in
  `observability-guide.md`; Counter/Timer registrations not yet wired
  in source. Dashboard panels reading "No data" until the v0.2.x
  follow-up lands.
- **V02-V06 cross-impl corpus** (sample-payments + witness-demo-events).
  Original fixtures came from Carvetrace Witness server (archived). Corpus
  shrunk from 28 → 22 fixtures.
- **WASM SPA hosting on `verify.carvetrace.com`** — apex `carvetrace.com`
  registered 2026-05-16. CNAME for `verify.` subdomain + Cloudflare
  Pages project still TODO. Deploy workflow's TODO_OPERATOR_DOMAIN
  marker can be flipped once DNS is configured.
- **Helm chart publication to Artifact Hub** — skeleton ships in repo
  but not packaged or pushed.

## v0.2.2 — shipped 2026-05-15

- **Embedded web UI** in `carvetrace-cli` via the new `serve`
  subcommand. Single fat JAR distribution: customer runs
  `java -jar carvetrace-cli.jar serve --carve-data <path>` and a
  Spring Boot server starts with an embedded React + Vite + TypeScript
  SPA. Local-only by default (binds 127.0.0.1).
- **`carvetrace-ui-web`** new repo: React 18 + Vite 5 + TypeScript +
  Tailwind. 10 pages (Dashboard, Events, Event detail, Reconcile
  wizard, Reconcile result, Reports, Verify, Prove event, TSA
  anchoring, Settings). Industry-standard tooling, no exotic
  dependencies. Bundle size ~290 KB JS / 17 KB CSS.
- **8 REST controllers** in `carvetrace-cli/server/controller/`:
  Events, Chain, Reconcile, Reports, Verify, Prove-event, Anchor,
  Settings. RFC 7807 problem-detail error responses.
- **3 documentation files** at `carvetrace/docs/`: web-ui-guide.md
  (user), web-ui-api.md (REST reference), web-ui-development.md
  (extension guide).
- **Maven `frontend-maven-plugin`** integration so `mvn package`
  downloads Node 20, builds the SPA, copies to
  `classpath:/static/`, and shades into the single fat JAR
  (`target/carvetrace`, ~137 MB).

### v0.2.2 — known deferrals

- **Reconcile/Report/Spotlight/Manual-anchor REST endpoints** return
  stubbed responses. Architecture wired (job submission, async
  execution, polling, download URLs); full integration of
  `ReconcileRunner` / `CanonicalReportBuilder` / `SpotlightProofBuilder`
  / `TsaAnchorService` deferred to v0.2.3.
- **Verify-with-public-key** flow on the web UI — use
  `carvetrace verify --public-key` CLI for full attestation crypto
  until v0.2.3.
- **`/actuator/prometheus`** exposure has a transitive-dep wiring
  issue in this shaded build (`PrometheusScrapeEndpoint` doesn't
  register). The producer-side metrics catalogued in
  `observability-guide.md` still fire; for production Prometheus
  scrape use the producer JVM + Spring Boot starter, not the `serve`
  server.
- **WebSocket progress streaming** — reserved at `/ws/v1/**` but not
  wired. Reconcile/Report result pages poll via HTTP every second
  instead. Switch to WebSocket lands in v0.3 once long-ops genuinely
  exceed 2-second thresholds.
- **No authentication** — local-only is the v0.2.2 security model.

## v0.2.3 — shipped 2026-05-15

Reverse-proxy authentication + three-tier RBAC (CARVETRACE.AUTH.SHIP).

- **Spring Security** integrated into the embedded `serve` server with
  a header-based `AuthHeaderFilter` reading `oauth2-proxy` /
  `traefik forward-auth` / `custom` header sources.
- **Three roles** : VIEWER (read-only), OPERATOR (run/generate),
  ADMIN (system operations). Mapped from IdP groups via
  `carvetrace.rbac.role-mappings` in `application.yml`.
- **`@PreAuthorize` matrix** on every controller method enforces the
  contract. RFC 7807 401/403 responses include `requiredRole` +
  `currentRole` so the frontend can render specific UX.
- **Audit logging** : dedicated `AUDIT` SLF4J logger emits one-line
  JSON records on every access decision + every mutating operation
  (RECONCILE_SUBMITTED / REPORT_SUBMITTED / SPOTLIGHT_GENERATED /
  TSA_ANCHOR_MANUAL).
- **Frontend role-aware UI** : SPA polls `GET /api/v1/auth/me`,
  conditionally renders action buttons via `useCanPerform`, shows
  `InsufficientPermissions` on locked pages, displays the user + role
  in the TopBar.
- **Startup security check** : refuses to start on a non-loopback bind
  with RBAC disabled unless the operator explicitly passes
  `--i-accept-no-auth`.
- **Documentation** : `auth-deployment-guide.md` covers three proxy
  patterns (oauth2-proxy sidecar, Traefik forwardAuth, nginx
  auth_request) + four IdP walkthroughs (Okta, Azure AD, Keycloak,
  Google Workspace). Cloud guides (AWS / Azure / GCP / Kubernetes)
  each get an auth-integration section pointing at the right cloud-
  native path.
- **Tests** : +44 backend (RoleTest, AuthHeaderFilterTest,
  EndpointAuthorizationTest, AuthControllerTest, StartupSecurityCheckTest,
  AuditLoggerTest) ; +7 frontend (vitest + @testing-library) for the
  AuthContext + InsufficientPermissions surface.

### v0.2.3 — known deferrals

- **No fine-grained per-resource ACLs.** Role-tier model is intentionally
  simple ; resource-level permissions wait for customer feedback in
  v0.3+.
- **Frontend test coverage** focused on the AuthContext + hooks layer.
  Page-level conditional rendering is verified manually via the smoke
  matrix in `/tmp/carvetrace-auth-shipped.md`.

## v0.2.4 — shipped (CARVETRACE.SELFVERIFY.WIRE)

Closes the production gap identified in `RECON_TAMPER_PROTECTIONS.md` §D :
`ChainVerifier` existed and was tested, but had **no production caller**.
v0.2.4 wires it.

- `ChainIntegrityChecker` orchestrator in
  `carvetrace-sdk-spring-boot-starter` :
  full-chain + range-limited check, Micrometer metrics
  (`carvetrace_chain_integrity_*`), Spring event
  (`ChainIntegrityDivergenceEvent`) on FAIL.
- `ChainIntegrityScheduler` runs at `carvetrace.integrity.check-interval-ms`
  (default 10 min). `fail-fast-on-divergence=true` closes the application
  context on FAIL.
- `CarveIntegrityAutoConfiguration` registered in the v0.2.x autoconfig
  imports file. Depends on an application-supplied
  `Supplier<Iterator<CarveEvent>>` qualified `carveTraceChainEventsSupplier`
  (mirrors the established TSA chain-head supplier pattern — the starter
  has no `ProducerContext` bean).
- CLI : `carvetrace integrity check --carve-data <path>` with text + JSON
  output and `--exit-on-divergence` flag.
- REST :
  - `GET  /api/v1/integrity/status` (VIEWER) returns the cached last
    result.
  - `POST /api/v1/integrity/check` (OPERATOR) triggers a synchronous
    check.
- Web UI Dashboard : "Chain integrity" card with PASS/FAIL/ERROR badge,
  "Run check now" button gated by `useCanPerform("run_integrity_check")`.
- Docs : `docs/integrity-checking.md` (mechanism + config + limits),
  `docs/what-carvetrace-proves.md` (frank scenario-by-scenario table).

Scenarios closed in v0.2.4 : 1, 2, 3, 6 (all "tampering by parties without
the producer key"). Scenario 5 (key compromise) and 10 (multi-party strip)
remain ; see `what-carvetrace-proves.md` for the full matrix.

## v0.2.8 — shipped (CARVETRACE.OUTBOX.INTEGRITY)

Closes recon scenario 9. Every `OutboxEntry` row now carries an
HMAC-SHA256 MAC over a canonical preimage
(`carvetrace_outbox_v1\n || id || createdAt || payload || eventType || producerId`).
The scheduler re-verifies on publication ; on mismatch the row transitions
to `TAMPERED` and publishes an `OutboxIntegrityViolationEvent`.

- New enum value `OutboxEntry.Status.TAMPERED` (terminal).
- New column `integrity_mac BLOB` (Liquibase changeset
  `carvetrace-outbox-2-integrity-mac`). Legacy rows = all-zero or `NULL`
  MAC, skipped at verify time.
- Auto-config `CarveOutboxIntegrityAutoConfiguration` reads the secret
  from the env var named by `carvetrace.outbox.integrity.hmac-secret-env`
  (default `CARVETRACE_OUTBOX_HMAC`). Fail-fast if missing.
- Metric `carvetrace_outbox_tampered_total` (Counter).
- Doc : `docs/outbox-integrity-guide.md` (mechanism, config, rotation,
  operator response).

REST + UI surface deferred — operators query the new status via
`SELECT count(*) FROM carvetrace_outbox WHERE status = 'TAMPERED'` for
v0.2.8 ; a follow-up wires the REST endpoint to match the v0.2.4
chain-integrity pattern.

## v0.2.9 — shipped (CARVETRACE.TSA.SCHEDULER.HARDEN)

Closes recon findings §5.3 + §5.4 + §5.8 (TSA scheduler silent failure,
silent parse swallowing in `readAll`, conflated CLI exit codes).

- `CarveTsaProperties.FailurePolicy` : configurable
  `maxConsecutiveFailures` (default 5), `gapAlertThreshold` (default 1h),
  `onEscalation` (WARN / HALT / PUBLISH).
- `TsaAnchorEscalationEvent` published when threshold crosses ;
  `HALT` mode closes the application context.
- New Micrometer metrics : `carvetrace_tsa_anchor_consecutive_failures`,
  `carvetrace_tsa_anchor_gap_seconds`,
  `carvetrace_tsa_anchor_escalation_total{reason}`.
- `TsaAnchorService.readAllWithFailures()` (structured) +
  `carvetrace_tsa_anchor_file_parse_failures_total` Counter.
- `carvetrace verify` no-public-key path returns exit 3 (input error)
  instead of exit 1 (was conflated with "no TSA anchors warning").
- Docs : `docs/tsa-anchoring-guide.md` "Failure policy and escalation"
  section + CLI exit code table.

Deferred to a follow-up : TSA health indicator endpoint, multi-TSA
failover instrumentation, REST `GET /api/v1/anchors/health` +
Dashboard card. See `SHIP_TSA_SCHEDULER_HARDEN.md`.

## v0.2.6 — shipped (CARVETRACE.MULTIPARTY.VERIFY.WIRE)

Closes recon scenario 10 (strip a co-signer from a multi-party event).
The pre-v0.2.6 `MultiPartySignatureVerifier` had no production caller
(per RECON §E) — v0.2.6 wires it into the
`ChainIntegrityChecker` from v0.2.4.

- `ChainIntegrityChecker` constructor overload accepts an optional
  `Function<byte[], PublicKey>` resolver. Wired by autoconfig from an
  application-supplied bean qualified `carveTraceMultiPartyKeyResolver`.
- Each event whose `multiPartyMode != NONE` is re-verified via
  `MultiPartySignatureVerifier.verify(event, resolver)`. Failure ⇒ the
  whole check transitions to FAIL with a multi-party-specific reason +
  Spring event publication.
- New Micrometer Counters :
  `carvetrace_chain_multiparty_check_total{outcome="valid"|"invalid"}`.
- `IntegrityCheckResult` gains three fields :
  `multiPartyEventsChecked`, `multiPartyAllValid`, `multiPartyFailureReason`.

Deferred to a follow-up : .ctp verifier integration (Java + Python +
WASM), cross-impl fixtures, UI sub-status on the Dashboard. The
self-verify path is the highest-leverage closure for scenario 10 today
— the .ctp surface ports are tracked as v0.2.10+.

## v0.2.5 — shipped (CARVETRACE.TSA.ANCHOR.IN.CHAIN) — Java end-to-end

Opt-in `mode: chain` anchor storage : the scheduler writes TSA anchors
as chain events instead of orphan `.tsaa` files. Every prior event
becomes cryptographically fixed by the anchor.

- Proto extension : `ChainProof.tsa_anchors` carries
  `TsaAnchorSummary` index entries. The chain-event payload reuses the
  existing `carvetrace.protocol.lifecycle.ExternalTimeAnchor` message
  (no new wire type).
- Producer side : `TsaAnchorChainEmitter` in
  `carvetrace-sdk-java-pro` glues `TsaClient` (RFC 3161 timestamp) to
  `ProducerContext.writeEvent`. Wired by the starter when
  `carvetrace.tsa.mode=chain` AND a `ProducerContext` bean is supplied.
- Java verifier side : `ChainIntegrityChecker` re-validates every
  anchor event's `anchored_chain_hash` against its `parent_hash` AND
  the RFC 3161 token via `Rfc3161AnchorVerifier`. Autoconfig wires a
  default verifier seeded with the bundled DigiCert / Sectigo /
  GlobalSign roots.
- Metrics : `carvetrace_chain_anchors_total{outcome="valid"|"invalid"}`.
- Default mode remains `file` (backward compat). Operators opt in by
  setting `mode=chain` once their producer wiring supplies a
  `ProducerContext` bean.

**Deferred** (tracked for v0.2.10) :
- Python verifier port (RFC 3161 via `asn1crypto`+`oscrypto`).
- WASM/Rust verifier port (RFC 3161 via `rasn`+`rasn-cms`).
- UI WASM evidence-summary surface for chain anchors.
- Cross-impl 18-fixture regen.

Scenario 8 (tamper `.tsaa` file) is now **DETECTED** when running in
chain mode ; the file-mode result is unchanged.

## v0.2.7 — shipped (CARVETRACE.ANCHOR.PUBLISHER, File + Webhook subset)

Closes scenario 5 (chain rewrite with compromised key) at the
"two-out-of-two compromise needed" threat-model level. The producer
fans out every in-chain TSA anchor to customer-controlled destinations
so the attacker would need to compromise BOTH the producer AND the
destination infrastructure to erase the trail.

- New SPI `AnchorPublisher` + `AnchorRecord` +
  `AnchorPublisherException` in `carvetrace-sdk-java-pro`.
- Three reference implementations :
  - `FileAnchorPublisher` — append-only JSONL per UTC day, 0640 perms.
  - `HttpWebhookAnchorPublisher` — POST with HMAC-SHA256 signature ;
    integrates with Splunk HEC / Datadog / Elastic / custom URLs.
  - `CompositeAnchorPublisher` — parallel fan-out with per-target
    timeout + Micrometer metrics (success / failure / timeout).
- Spring autoconfig `CarveAnchorPublisherAutoConfiguration` reads
  `carvetrace.anchor.publisher.targets[]` and wires the composite into
  `TsaAnchorScheduler` ; activates only when `enabled: true`.
- Hard guarantee : publication NEVER aborts the chain write. Chain is
  authoritative. External publication is the defense layer.
- Doc : `docs/anchor-publisher-guide.md` (configuration, payload,
  HMAC verification on consumer side, threat-model impact).

**Deferred** (tracked for v0.2.10) : `S3AnchorPublisher` (AWS SDK dep),
`SyslogAnchorPublisher`, dead-letter persistence, REST + UI surface,
automatic re-publication retry across ticks.

Scenario 5 is now **DETECTED CONDITIONALLY** — detection requires the
customer to actually inspect their external anchor archive ; CarveTrace
publishes, CarveTrace does NOT poll the destination.

## v0.2.x — candidate (no commitment)

- Wire the deferred Micrometer Counter/Timer/Gauge registrations across
  producer / TSA / outbox / reconcile / verifier / chain-state.
- Regenerate or replace the V02-V06 cross-impl fixtures.
- Publish the Helm chart to Artifact Hub (operator-side step).
- Resolve project-wide Checkstyle `*`-import violations.
- Configurable JSON logging format (CARVETRACE_LOG_FORMAT) — partially
  scaffolded in `cloud-deployment-guide.md`, needs the actual Logback
  / Spring profile config.

## v0.3+ — pending (operator-driven prioritisation)

Ordered by customer impact / market unlock:

- **Python SDK production** — currently `carvetrace-verify-python` is
  the cross-impl reference verifier only. A producer-side Python SDK
  unlocks Python data pipelines (ML training, ETL) as first-class
  CarveTrace producers.
- **Vault / KMS native integrations** — HashiCorp Vault, AWS KMS,
  Azure Key Vault, GCP KMS direct integrations for the signing key
  (today the key is mounted as a file or env var).
- **AI Lifecycle event schemas** — predefined event types for AI
  training / inference attestation (model fingerprint, training data
  hash, inference inputs, etc.) per upcoming EU AI Act Article 12
  guidance.
- **Annex III tagging** — surface for AI Act Annex III high-risk
  classification on individual events.
- **Premium compliance schemas per sector** — finance (PCI / SOX
  alignment), healthcare (HIPAA audit-trail alignment), legal
  (eDiscovery-friendly evidence packages).
- **Customer dashboard UI** — embedded multi-tenant view (current
  Grafana approach is operator-only).
- **RocksDB backup tooling CLI** — opinionated `carvetrace backup` /
  `carvetrace restore` commands wrapping the cloud-snapshot patterns.
- **Multi-tenancy** — first-class concept of "tenant" with chain
  partitioning and per-tenant key management.
- **Distributed chain-head store** — replace RocksDB-local-only with a
  remote-store adapter (Postgres / DynamoDB / Spanner) to unlock
  serverless deployment and multi-replica producers.
- **Kubernetes Operator** — CRD + controller for declarative
  CarveTrace producer / verifier lifecycle.
