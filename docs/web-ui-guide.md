# CarveTrace Web UI — user guide

CarveTrace v0.2.3 ships with an embedded web UI inside `carvetrace-cli`.
The same fat JAR that customers use as the operator CLI also serves a
local browser interface for compliance officers and DevOps. Enterprise
deployments authenticate against your existing SSO via a reverse proxy
(oauth2-proxy / Traefik forward-auth / nginx auth_request) ; the embedded
server reads the proxy-injected headers and enforces a three-tier role
model (VIEWER / OPERATOR / ADMIN). See
[`auth-deployment-guide.md`](auth-deployment-guide.md) for the proxy
setup, the IdP-specific walkthroughs, and the role/group mapping.

## Authentication and access control

* **Local development** (default) : `--bind 127.0.0.1` with no auth headers
  auto-promotes the request to ADMIN. The TopBar shows `local-dev / ADMIN`.

* **Enterprise deployment** : run behind a reverse proxy. The proxy
  authenticates the user against your IdP (Okta / Azure AD / Keycloak /
  Google) and forwards `X-Auth-Request-User` + `X-Auth-Request-Groups`
  (oauth2-proxy convention) or `X-Forwarded-User` + `X-Forwarded-Groups`
  (Traefik convention) headers. CarveTrace maps the user's groups to a
  role via the `carvetrace.rbac.role-mappings` block in `application.yml`.

* **Refusal contract** : binding to a non-loopback address with RBAC
  disabled refuses to start unless you explicitly pass `--i-accept-no-auth`
  (dangerous, dev-only). See the StartupSecurityCheck error message for
  the three safe deployment patterns.

The Settings page surfaces the resolved role + producer fingerprint so
operators can quickly verify their identity.

## Quick start

```bash
java -jar carvetrace-cli.jar serve --carve-data /var/lib/carvetrace
```

Opens an HTTP server on `http://127.0.0.1:8080/`. Browse there.

Optional flags:

```
--port 8080                  TCP port (default 8080).
--bind 127.0.0.1             Bind address (default 127.0.0.1, local only).
--carve-data <path>          Required. RocksDB data directory.
--producer-id default        Default producer id label.
--shard-id 0                 Shard id label.
--public-key <pem>           Optional PEM public key for verify-with-signature flows.
--signing-key <pem>          Optional PEM private key (PKCS#8). Required for /reports
                             to emit signed canonical reports.
--tsa-provider name=url      Repeatable. Required for /anchors/manual.
--rbac-enabled               Enable RBAC (default true ; negate with --no-rbac-enabled).
--rbac-header-source         oauth2-proxy | traefik | custom (default oauth2-proxy).
--i-accept-no-auth           DANGEROUS — allow non-loopback bind without RBAC.
```

Press Ctrl+C to stop the server cleanly.

## Pages

### Dashboard
Three-card overview: chain head (current seq, head hash, on-disk size),
latest TSA anchor (provider, age, anchored head), and a quick-actions
panel that links to Reconcile / Reports / Verify. The bottom card lists
the 10 most recent events.

### Events
Cursor-paginated browser over the chain log. Filter by event type, click
a row to see the full event envelope. Each detail page links to the
Prove-event flow for that event hash.

### Verify
Drag-and-drop verifier. Accepts PDF / HTML / Markdown / JSON / .ctp.
Verification runs entirely on the local server — no data leaves the
machine. v0.2.2 reports structural-parse PASS + cryptographic checks
SKIP; full attestation validation with a producer public key is a
v0.2.3 follow-up (use the `carvetrace verify --public-key` CLI path in
the meantime for full crypto).

### Reconcile
Three-step wizard (select source → configure → review & run).
Source types: PostgreSQL/JDBC, CSV, JSON Lines. Configure compare
columns, PII columns, period, time tolerance. On submit, navigate to
the result page which polls the job state and renders verdict +
anomaly list + Article 12 coverage breakdown.

v0.2.2 ships the architecture end-to-end (job submission, async
execution, polling); the actual `ReconcileRunner` integration is
stubbed — `POST /api/v1/reconcile` returns a verdict=VERIFIED job with
a deferral note in the `message` field. Full integration in v0.2.3.

### Reports
Form to generate periodic chain audit reports in PDF / HTML / MD /
JSON. After submit, the report shows up in the History table with a
download link. v0.2.2 produces stub content (real
`CanonicalReportBuilder` integration deferred to v0.2.3).

### Prove event
Form to generate a spotlight proof for a single event by tx-id or
event hash. Output PDF or JSON, downloadable. v0.2.2 stub; full
`SpotlightProofBuilder` integration in v0.2.3.

### TSA anchoring
Lists recent TSA anchors from the chain's `anchors/` directory (if
present). Stats card shows total + success rate + time since last
anchor. The "Anchor now" button submits a job; the actual anchor
execution requires the TSA scheduler bean to be wired alongside the
producer keypair, currently exposed only via the Spring Boot starter
and deferred for the web UI to v0.2.3.

### Settings
Read-only view of the running server's configuration (data path,
producer id, shard id, server bind address, version). To change
settings: stop the server, re-run `carvetrace serve` with different
flags, refresh.

## Security model

- **Local-only by default.** Binds `127.0.0.1` — only the local machine
  can reach the server. Pass `--bind 0.0.0.0` to expose on LAN
  (deliberate operator choice; consider firewalling).
- **No authentication.** v0.2.2 has no user model. The expectation is
  that the producer JVM and the web UI run on the same trusted host as
  the operator. Multi-user authentication is a v0.3 candidate.
- **No outbound network calls.** Verify endpoint accepts upload only;
  the `POST /api/v1/verify/url` mode is intentionally disabled in
  v0.2.2 to preserve the local-only stance.
- **CORS.** Not enabled. The SPA is same-origin to the API.

## Configuration

All configuration is via CLI flags to `carvetrace serve`. There's no
config file or persisted settings file in v0.2.2.

Environment variables passed to the JVM (e.g., `JAVA_TOOL_OPTIONS`)
apply normally. The server inherits `CARVETRACE_DATA_DIR` if you set
that to a path matching `--carve-data` — useful when running
containerised.

## FAQ

**Can I run multiple producers in one server?**
Not in v0.2.2 — the server binds to one `(producer-id, shard-id)` per
invocation. For multi-shard deployments, run one `serve` instance per
shard on different ports.

**Does the UI write to the chain?**
No. The UI is read-only against the producer's RocksDB. Manual TSA
anchoring is the only mutation surface, and that's deferred to v0.2.3.

**Why does the dashboard show "Server unreachable"?**
The TopBar's heartbeat polls `/actuator/health`. If the server stops
or the browser loses connectivity, the indicator flips to "Server
unreachable". Refresh the page once the server is back up.

**Where are logs?**
Server logs go to stdout. Pipe `carvetrace serve` through `tee` or a
log file as desired. Log format is JSON-compatible (set
`-Dlogging.pattern.console="..."` for custom formatting).

**Can I expose this on the internet?**
Yes technically (`--bind 0.0.0.0`), but **don't** — there's no auth.
Reverse-proxy with mTLS or wait for v0.3 auth.

## Limitations in v0.2.2

- Reconcile / Reports / Prove-event / Manual-anchor REST endpoints
  return stubbed data (architecture wired; full
  ReconcileRunner / CanonicalReportBuilder / SpotlightProofBuilder /
  TsaAnchorService integration in v0.2.3).
- Verify-with-public-key is deferred — use `carvetrace verify
  --public-key` CLI for full attestation crypto.
- `/actuator/prometheus` exposure has a transitive-dependency wiring
  issue in this specific shaded build; the carvetrace-side metrics
  catalogued in `observability-guide.md` still fire against
  `Metrics.globalRegistry`, but the `/actuator/prometheus` endpoint
  on the `serve` server is not registered. Use `carvetrace`-mode CLI
  + the Spring Boot starter for production Prometheus scrape.
- WebSocket progress streaming for long ops is deferred — the
  reconcile result page polls via HTTP every second instead. Switch to
  WebSocket lands once the underlying long-running calls genuinely
  exceed 2 seconds in production traces.
- No authentication (v0.3).
- No persistent job history — restart loses in-flight + completed
  jobs (in-memory job stores).
- No URL-mode verify (deliberate, local-only stance).
