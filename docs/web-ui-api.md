# CarveTrace Web UI — REST API reference

The `serve` command's embedded Spring Boot server exposes a JSON
REST API at `/api/v1/` plus standard Spring Boot Actuator endpoints
at `/actuator/`.

Base URL: `http://<bind>:<port>` (default `http://127.0.0.1:8080`).

All `Content-Type: application/json` unless noted. Error responses
follow RFC 7807 Problem Details:

```json
{
  "type": "https://carvetrace.com/errors/not-found",
  "title": "Resource not found",
  "status": 404,
  "detail": "event not found: hash=abc...",
  "instance": "/api/v1/events/abc..."
}
```

## Authentication and roles

CarveTrace v0.2.3 enforces role-based access control via reverse-proxy
auth headers ; see [`auth-deployment-guide.md`](auth-deployment-guide.md).

Three roles : VIEWER (read-only), OPERATOR (run/generate), ADMIN
(system operations). Each endpoint tags the minimum role required.

Auth-related error envelopes :

```json
// 401 — no auth headers reached the server.
{
  "type": "https://carvetrace.com/errors/unauthorized",
  "title": "Authentication required",
  "status": 401,
  "detail": "Authentication required. Configure a reverse proxy with SSO + role group claims, or run with --bind 127.0.0.1 for local-only access.",
  "instance": "/api/v1/reconcile"
}

// 403 — authenticated but role is insufficient.
{
  "type": "https://carvetrace.com/errors/forbidden",
  "title": "Insufficient permissions",
  "status": 403,
  "detail": "This operation requires the OPERATOR role. Your assigned role is VIEWER.",
  "instance": "/api/v1/reconcile",
  "requiredRole": "OPERATOR",
  "currentRole": "VIEWER"
}
```

### `GET /api/v1/auth/me`

Returns the current user, role, group memberships, the flat list of
operation names the SPA queries via `useCanPerform`, and the sign-in URL
the SPA redirects to on 401.

```json
{
  "username": "alice@example.com",
  "role": "OPERATOR",
  "groups": ["compliance-officers"],
  "permittedOperations": [
    "view_events", "view_reports", "view_anchors", "view_settings",
    "verify_file", "run_reconcile", "generate_report", "generate_spotlight"
  ],
  "signInUrl": "/oauth2/sign_in"
}
```

The `signInUrl` field (v0.2.3) is configurable via
`carvetrace.auth.sign-in-url` ; defaults to `/oauth2/sign_in`. The SPA
appends `?rd=<encoded current path>` when redirecting so the auth front
can route back after sign-in. Typical values :
* `/oauth2/sign_in` — oauth2-proxy.
* `/authelia/` — Authelia.
* `https://idp.example.com/login` — direct redirect to an external IdP.

### Role matrix

| Endpoint                                            | Method | Role     |
|-----------------------------------------------------|--------|----------|
| `/api/v1/auth/me`                                   | GET    | any auth |
| `/api/v1/events`, `/{hash}`, `/by-tx/*`             | GET    | VIEWER   |
| `/api/v1/chain/status`                              | GET    | VIEWER   |
| `/api/v1/verify`                                    | POST   | VIEWER   |
| `/api/v1/reconcile`                                 | POST   | OPERATOR |
| `/api/v1/reconcile/{id}`, `/history`                | GET    | VIEWER   |
| `/api/v1/reports`                                   | POST   | OPERATOR |
| `/api/v1/reports/{id}`, `/history`, `/{id}/download`| GET    | VIEWER   |
| `/api/v1/prove-event`                               | POST   | OPERATOR |
| `/api/v1/prove-event/{id}/download`                 | GET    | VIEWER   |
| `/api/v1/anchors`, `/latest`                        | GET    | VIEWER   |
| `/api/v1/anchors/manual`                            | POST   | ADMIN    |
| `/api/v1/settings`                                  | GET    | VIEWER   |
| `/actuator/health`                                  | GET    | public   |
| `/actuator/**`                                      | GET    | ADMIN    |

## Events

### `GET /api/v1/events`
Paginated event list.
- Query: `cursor` (seq of last seen, exclusive), `limit` (1–500,
  default 50), `type` (filter on event_type payload field).
- Response: `PageResultDto<EventSummaryDto>` —
  `{ items: [...], nextCursor, hasMore }`.

```bash
curl http://localhost:8080/api/v1/events?limit=100&type=payment.completed
```

### `GET /api/v1/events/{hash}`
Single event by chain hash (hex). 404 if not found.

### `GET /api/v1/events/by-tx/{txId}`
Single event by application tx-id. v0.2.2 walks the chain in O(N);
side-index in v0.3.

## Chain

### `GET /api/v1/chain/status`
Current head + producer identity + size on disk.

```json
{
  "producerId": "default",
  "shardId": 0,
  "currentHead": "abc...",
  "currentSeq": 42,
  "lastEventHlc": 1715817600000,
  "keyFingerprint": "",
  "chainSizeBytes": 1234567
}
```

### `GET /api/v1/chain/stats`
Aggregate stats: events count + count-by-type + oldest/newest HLC.

## Reconcile

### `POST /api/v1/reconcile`
Submit an async reconcile job.
- Body: `ReconcileRequestDto` (see schema).
- Response: `202 Accepted` with `ReconcileJobDto` containing the job id.
- v0.2.2 returns a stubbed VERIFIED verdict after a ~600ms simulated run.

```bash
curl -X POST http://localhost:8080/api/v1/reconcile \
  -H "Content-Type: application/json" \
  -d '{
    "sourceType": "jdbc",
    "sourceUrl": "jdbc:postgresql://localhost:5432/audit",
    "sourceUser": "carvetrace",
    "sourcePassword": "...",
    "table": "payment_events",
    "txIdColumn": "tx_id",
    "compareColumns": ["amount","currency","status"],
    "sinceIso": "2026-05-01T00:00:00Z"
  }'
```

### `GET /api/v1/reconcile/{jobId}`
Poll job state. `status` ∈ QUEUED / RUNNING / COMPLETED / FAILED.

### `GET /api/v1/reconcile/{jobId}/result`
Detailed `ReconcileResultDto` once status=COMPLETED. 404 otherwise.

### `GET /api/v1/reconcile/history`
Recent 50 jobs (newest first).

## Reports

### `POST /api/v1/reports`
Submit a report-generation job.
- Body: `ReportRequestDto` (`format`: pdf/html/md/json, optional period
  + `includeArticle12` + `includeTsaAnchors`).
- Response: 202 with `ReportJobDto`.

### `GET /api/v1/reports/{jobId}`
Poll job state.

### `GET /api/v1/reports/{jobId}/download`
Stream the report bytes (with appropriate `Content-Type` +
`Content-Disposition: attachment`).

### `GET /api/v1/reports/history`
Recent 50 reports (newest first).

## Verify

### `POST /api/v1/verify`
Verify an uploaded artefact.
- `multipart/form-data` with field `file`.
- Response: `VerifyResultDto` — verdict + per-check status + optional
  failure attribution.

```bash
curl -X POST http://localhost:8080/api/v1/verify \
  -F "file=@my-report.pdf"
```

### `POST /api/v1/verify/url`
Disabled in v0.2.2 (local-only stance). Always returns ERROR.

## Prove event

### `POST /api/v1/prove-event`
Generate a spotlight proof for a single event.
- Body: `{ hash | txId, format }` where format ∈ pdf, json.
- Response: 202 with `SpotlightProofDto` (job id + download URL).

### `GET /api/v1/prove-event/{jobId}/download`
Stream the proof bytes.

## TSA anchors

### `GET /api/v1/anchors`
List the chain's persisted TSA anchors (newest first). Empty array if
no anchors directory.

### `GET /api/v1/anchors/latest`
The most recent anchor. 404 if no anchors.

### `POST /api/v1/anchors/manual`
Trigger a manual anchor (async). v0.2.2 returns `DEFERRED` — the TSA
scheduler bean isn't wired into the standalone `serve` mode (use the
Spring Boot starter's `CarveTsaAutoConfiguration` for production
anchoring; the web UI surfaces the read side only).

## Settings

### `GET /api/v1/settings`
Read-only snapshot of the running server's configuration.

## Actuator

### `GET /actuator/health`
Spring Boot Actuator health. Returns `{"status":"UP"}` when the server
is healthy.

### `GET /actuator/info`
Empty by default (no `info.*` properties wired in v0.2.2).

### `GET /actuator/prometheus`
**Deferred in v0.2.2.** A transitive-dependency wiring issue in the
shaded JAR prevents the `PrometheusScrapeEndpoint` from registering.
The Micrometer metrics catalogued in `observability-guide.md` still
fire against `Metrics.globalRegistry`; for production Prometheus
scrape, run the producer JVM with the
`carvetrace-sdk-spring-boot-starter` and scrape the producer's
actuator port — not the `serve` server's port.

## WebSocket

`/ws/v1/reconcile/{jobId}` and `/ws/v1/reports/{jobId}` are
**reserved** in v0.2.2 but not registered (no STOMP / native
websocket handlers wired). Reconcile + report progress is delivered
via HTTP polling on the corresponding GET endpoints. WebSocket lands
in v0.3 once long-running operations genuinely exceed the 2-second
polling threshold the work-order specs.

## Schemas

DTO definitions live in
`/home/othman/projects/carvetrace-cli/src/main/java/io/carvetrace/cli/server/dto/`
as Java records. They serialise to JSON using their record component
names (camelCase).

For TypeScript clients, mirror types are at
`/home/othman/projects/carvetrace-ui-web/src/api/types.ts`.

## Versioning

- **API base path** is `/api/v1/`.
- Breaking changes bump to `/api/v2/` and old endpoints stay live for
  one minor release of deprecation. v0.2.2 is the inaugural release;
  no deprecations yet.
- Schemas may add optional fields freely; required-field additions
  count as breaking.
