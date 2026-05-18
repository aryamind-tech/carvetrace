# SHIP — UI API path + empty-chain 500 cleanup

Closes the three errors visible in `carvetrace serve` logs after the v0.3
launcher rebuild. The user framed all three as "frontend SPA making API
requests without leading slash" — diagnosis shows only ONE is actually a
leading-slash bug ; the other two have distinct root causes and are
addressed accordingly.

## Diagnosis

| # | Symptom in logs | Real cause | Fix layer |
|---|---|---|---|
| 1 | `No static resource api/actuator/health` | `TopBar.tsx:14` calls `get<HealthDto>("/../actuator/health")`. axios concatenates with `baseURL="/api/v1"` → `/api/v1/../actuator/health`. The browser normalises one `/../` segment → `/api/actuator/health`. `WebConfig.java:41` explicitly returns null for any path starting with `api/` so the static resource handler 404s with the path it received. | UI (TopBar) |
| 2 | `No static resource api/v1/tsa/status` | `TsaSchedulerStatusController` (in `carvetrace-sdk-spring-boot-starter`) is registered as a `@Bean` inside `CarveTsaAutoConfiguration`, which is gated by `@ConditionalOnProperty(prefix = "carvetrace.tsa", name = "enabled", havingValue = "true")` (CarveTsaAutoConfiguration:58). The user's local `carvetrace serve --port 8080 --carve-data /tmp/dev-rocksdb` invocation does NOT set `carvetrace.tsa.enabled=true`, so the controller bean never exists. The request falls through to `SpaPathResourceResolver`, which refuses to SPA-route `api/` paths (WebConfig:41) and returns null → 404. **Not a leading-slash bug, not a registration bug — feature-gated controller working as designed.** | dev-config (no code change) |
| 3 | `/api/v1/events` returns 500 with `no envelope log at /tmp/dev-rocksdb/envelopes` | `EventQueryService.page()` (line 56) opens `EnvelopeLogReader` ; on an empty/fresh carve-data dir RocksDB throws, the reader wraps as `IOException("no envelope log at …")` and the controller propagates → 500. `chainHead()` and `eventsByType()` already swallow that exact message and return zeroed data ; `page()` was the only one missed. | CLI (EventQueryService) |

## Files modified

| File | Change |
|---|---|
| `carvetrace-ui-web/src/components/layout/TopBar.tsx` | Import `api` instead of `get` ; call `api.get<HealthDto>("/actuator/health", { baseURL: "" })`. The empty `baseURL` override bypasses the `/api/v1` prefix without resorting to `/../` escapes. |
| `carvetrace-cli/src/main/java/com/carvetrace/cli/server/service/EventQueryService.java` | Add `catch (IOException io) { if (msg == null \|\| !contains("no envelope log")) throw io; }` after the try-with-resources in `page()`. Identical pattern to `chainHead()` / `eventsByType()`. Returns an empty `PageResultDto` instead of bubbling 500. |
| `carvetrace-cli/src/test/java/com/carvetrace/cli/server/service/EventQueryServiceTest.java` | New test `page_returns_empty_when_envelope_log_absent` : constructs a separate `EventQueryService` against a fresh `@TempDir`, asserts `items()` is empty, `hasMore()` is false, `nextCursor()` is null. |

## Test results

```
[INFO] Tests run: 7, Failures: 0, Errors: 0, Skipped: 0 -- EventQueryServiceTest
[INFO] Tests run: 2, Failures: 0, Errors: 0, Skipped: 0 -- EventsControllerTest
[INFO] BUILD SUCCESS
```

`page_returns_empty_when_envelope_log_absent` is the new regression test
(the +1 over the previous 6 in `EventQueryServiceTest`).

## Built-bundle verification

The fresh `npm run build` produced new content-hash assets — proving the
fix actually landed in the bundle:

```
dist/assets/index-5jbvqsK1.js   (was index-Dg40vjLZ.js)
dist/assets/index-BBnCMVYT.css  (was index-BKv2Az_Q.css)
```

Inside `target/carvetrace` (launcher built 2026-05-18 04:25) :

| Pattern | Expected | Observed |
|---|---|---|
| `/../actuator/health` (the bug) | absent | absent ✓ |
| `/actuator/health` (the fix) | present | `"/actuator/health"` ✓ |
| Any bare `api/v1` without leading slash | absent | absent ✓ |
| `/api/v1` (the configured axios baseURL) | present | present ✓ |
| Embedded `static/index.html` refs | matches new dist hashes | `index-5jbvqsK1.js` + `index-BBnCMVYT.css` ✓ |

## Endpoint verification (post-restart)

The user must restart the stale `carvetrace serve` process (PID 600677,
started 03:47 ; the new launcher is dated 04:25). After restart :

```bash
# Health probe — was the broken one ; should now return 200 with status JSON
curl -s http://localhost:8080/actuator/health
# expected: {"status":"UP",...}

# Events page on empty RocksDB — was 500 ; should now return 200 + empty page
curl -s "http://localhost:8080/api/v1/events?limit=10"
# expected: {"items":[],"nextCursor":null,"hasMore":false}

# TSA status — still expected to 404 in this dev config (TSA disabled)
curl -s -w "%{http_code}\n" -o /dev/null http://localhost:8080/api/v1/tsa/status
# expected: 404 (TSA auto-config gated off ; not a leading-slash bug)
```

To exercise `/api/v1/tsa/status` end-to-end, re-launch with the property
set explicitly :

```bash
./target/carvetrace serve \
  --port 8080 --carve-data /tmp/dev-rocksdb \
  --spring.config.location=/path/to/application-with-tsa.yml
# or via JVM property :
java -Dcarvetrace.tsa.enabled=true -Dcarvetrace.tsa.providers[0].name=freetsa \
     -Dcarvetrace.tsa.providers[0].url=https://freetsa.org/tsr \
     -jar target/carvetrace serve --port 8080 --carve-data /tmp/dev-rocksdb
```

Then `curl /api/v1/tsa/status` returns the scheduler status JSON
(`TsaSchedulerStatusDto`).

## Operator restart (you run this)

```bash
kill 600677                                            # stop stale 03:47 process
./target/carvetrace serve --port 8080 \
  --carve-data /tmp/dev-rocksdb
```

## Out of scope (deliberate)

- No source-level change to `TsaSchedulerStatusController` or its
  auto-config — the conditional is intentional and matches the
  outbox-integrity / anchor-publisher pattern. Surfacing a friendlier 503
  when TSA is disabled would change a public REST contract and belongs in
  a separate work order.
- No version bump on UI or CLI artefacts.
- No git commit, tag, push, or deploy — all changes local.
- No SPA UX change for the TSA card (graceful 404 handling on
  `Dashboard.tsx`'s `useQuery` would be a separate ergonomic improvement).

## Net result

- The actual leading-slash bug (TopBar health probe) is gone.
- The 500 on empty RocksDB is gone, replaced by a 200 + empty page.
- `/api/v1/tsa/status` 404 is documented as feature-gating, not a code bug.
- Regression test guards the empty-chain path.
