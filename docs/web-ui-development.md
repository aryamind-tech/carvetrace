# CarveTrace Web UI — developer guide

How to develop and extend the embedded web UI in
`carvetrace-cli` + `carvetrace-ui-web`.

## Architecture

```
┌──────────────────────────────────┐    HTTP localhost:8080
│  Browser (React SPA)             │ ───────────────────────► ┌─────────────────────────────────┐
│  carvetrace-ui-web build output  │                         │  Spring Boot embedded server    │
│  bundled under classpath:/static │ ◄─────────────────────── │  (carvetrace-cli serve mode)    │
└──────────────────────────────────┘    JSON + multipart      └──────────┬──────────────────────┘
                                                                         │ direct method calls
                                                                         ▼
                                                              ┌─────────────────────────────────┐
                                                              │  Business services              │
                                                              │  EventQueryService              │
                                                              │  ChainStatusService             │
                                                              │  ReportJobService               │
                                                              │  SpotlightService               │
                                                              │  VerifyApiService               │
                                                              │  AnchorQueryService             │
                                                              └──────────┬──────────────────────┘
                                                                         │
                                                                         ▼
                                                              ┌─────────────────────────────────┐
                                                              │  Existing CarveTrace classes    │
                                                              │  RocksDbCarveDataReader         │
                                                              │  CtpFileReader                  │
                                                              │  RenderedReportParser           │
                                                              │  TsaAnchorService               │
                                                              │  (carvetrace-verify + sdk)      │
                                                              └─────────────────────────────────┘
```

The single fat JAR (`carvetrace-cli/target/carvetrace`, ~137 MB) bundles:

- All Spring Boot dependencies
- The React SPA build output at `BOOT-INF/classes/static/`
- All carvetrace-* JARs via `maven-shade-plugin`
- A POSIX shell stub so `./target/carvetrace` runs directly

## Run in dev mode

Backend (must bind `:8080` to match the Vite proxy below):
```bash
cd /home/othman/projects/carvetrace-cli
mvn -q package -DskipTests -Dcheckstyle.skip -Dwebui.skip=true
java -jar target/carvetrace serve \
    --port 8080 \
    --carve-data /tmp/ct-demo/chain \
    --producer-id default-producer \
    --shard-id 0 \
    --public-key /tmp/ct-demo/keys/producer-key-combined.pem \
    --bind 127.0.0.1 \
    --no-rbac-enabled
```

Frontend (Vite dev server on `:5173` with proxy to `:8080`):
```bash
cd /home/othman/projects/carvetrace-ui-web
npm run dev
```

Then open `http://localhost:5173/`. HMR works; Vite proxies `/api`,
`/ws`, `/actuator` to `http://localhost:8080`. To proxy at a different
port, set `VITE_API_TARGET` — see the next section.

## Run dev mode alongside the AI Act demo

When `carvetrace-samples/demo/DEMO_RUNBOOK.md` is running, the ingestion
service holds:

- TCP `:8080` — its REST API.
- The RocksDB **primary** lock on `/tmp/ct-demo/chain`.

The dev backend can coexist with the chain (it opens via
`RocksDB.openReadOnly` — see
`carvetrace-cli/.../server/persistence/EnvelopeLogReader.java`), but it
can't reuse `:8080`. Run the dev backend on a different port (e.g.
`:8090`) and point Vite's proxy at it via the `VITE_API_TARGET` env var
(supported in `vite.config.ts` since this section was added).

Backend on `:8090` (SPA omitted from the jar — Vite serves it):

```bash
cd /home/othman/projects/carvetrace-cli
mvn -q package -DskipTests -Dcheckstyle.skip -Dwebui.skip=true
java -jar target/carvetrace serve \
    --port 8090 \
    --carve-data /tmp/ct-demo/chain \
    --producer-id default-producer \
    --shard-id 0 \
    --public-key /tmp/ct-demo/keys/producer-key-combined.pem \
    --bind 127.0.0.1 \
    --no-rbac-enabled
```

Frontend with the proxy redirected:

```bash
cd /home/othman/projects/carvetrace-ui-web
VITE_API_TARGET=http://localhost:8090 npm run dev
```

Then open `http://localhost:5173/`. HMR works as in standalone dev
mode; events written by the demo's ingestion service show up
immediately (no caching layer in front of the envelope log).

### Trigger events from the dev loop

To generate fresh chain events while iterating on a UI page, fire the
n8n webhook that drives the demo workflow:

```bash
curl -s -X POST http://localhost:5678/webhook/ai-act-demo \
  -H "Content-Type: application/json" \
  -d @/tmp/n8n-spike/sidecar-spike/cv-payload.json | python3 -m json.tool
```

The default payload is a real opensporks HR resume. To send a custom
CV inline, the four required fields are `candidate_id`,
`candidate_pseudonym`, `cv_text`, `target_role`:

```bash
curl -s -X POST http://localhost:5678/webhook/ai-act-demo \
  -H "Content-Type: application/json" \
  -d '{
    "candidate_id": "demo-002",
    "candidate_pseudonym": "pseudo-002",
    "cv_text": "10 years backend Java, Spring Boot, Kafka, AWS...",
    "target_role": "Senior Backend Engineer"
  }' | python3 -m json.tool
```

The call blocks ~8 s while bart-large-mnli classifies on CPU, then
returns `{ inference_event_hash_hex, ingestion_status: "WRITTEN", ... }`
— at this point the inference event is already on the chain (seq +1)
and the inference detail is visible at
`http://localhost:5173/events/<inference_event_hash_hex>`.

To complete the Article 14 pair (inference + oversight, seq +2), open
the recruiter form and submit it. The workflow's `Form URL ready` node
exposes the single-use link as its output — open `/home/executions` in
n8n, click the waiting execution, click the `Form URL ready` node,
copy `form_url` from the right-hand panel into a new browser tab.

For scripted iteration (no UI clicks), fetch the URL by API instead:

```bash
BID="cli-spike-stable-id-v1"
EXEC=$(curl -s -b /tmp/n8n-cookies.txt -H "browser-id: $BID" \
        http://localhost:5678/rest/executions \
       | python3 -c "import json,sys; print(next(e['id'] for e in json.load(sys.stdin)['data']['results'] if e['status']=='waiting'))")
curl -s -b /tmp/n8n-cookies.txt -H "browser-id: $BID" \
     http://localhost:5678/rest/executions/$EXEC \
  | python3 -c "import re,sys; m=re.search(r'http://localhost:5678/form-waiting/[0-9]+\?signature=[a-f0-9]+', sys.stdin.read()); print(m.group(0))"
```

For a fully scripted classify → form-submit → drain-wait → bundle →
verify → tamper arc (no browser interaction), use the orchestrator
shipped with the spike:

```bash
cd /tmp/n8n-spike/sidecar-spike && .venv/bin/python demo_runner.py
```

~15 s end-to-end. Useful as a one-shot data generator before reloading
the UI to see the latest state. See
`carvetrace-samples/demo/DEMO_RUNBOOK.md` for the full operator runbook.

**Alternative — no Node toolchain (baked SPA, no HMR):** drop
`-Dwebui.skip=true` from the Maven build so the SPA lands in the jar,
then open `http://localhost:8090/` directly.

**WSL2 gotcha**: if a Windows browser shows `ERR_CONNECTION_REFUSED`
on `:5173` or `:8090`, the loopback bind isn't traversable by
Windows's localhost forwarder. Either hit the WSL2 IP from
`hostname -I`, or rebind to `0.0.0.0` and add `--i-accept-no-auth`
(single-user box only).

## Run in prod mode (single JAR)

```bash
cd /home/othman/projects/carvetrace-cli
mvn -q clean package -DskipTests -Dcheckstyle.skip
java -jar target/carvetrace serve --carve-data /var/lib/carvetrace
```

The first `mvn package` downloads Node 20 + runs `npm install` (~2-3
minutes on a cold machine). Subsequent rebuilds are fast.

To skip the SPA build (CLI-only dev):
```bash
mvn -q package -DskipTests -Dcheckstyle.skip -Dwebui.skip=true
```

## Adding a new REST endpoint

1. Define the DTO record(s) in
   `carvetrace-cli/src/main/java/io/carvetrace/cli/server/dto/`.
2. Add a service in `…/server/service/` that wraps the underlying
   business class. Services are thin — parse, delegate, return DTO.
3. Add a `@RestController` in `…/server/controller/`. One controller
   per logical group of endpoints. Keep them minimal — they should
   not contain business logic.
4. Use `@PathVariable` / `@RequestParam` / `@RequestBody @Valid`
   bindings; Spring picks up `jakarta.validation.constraints.*`.
5. Throw `IllegalArgumentException` for 400, `NotFoundException` for
   404; the `GlobalExceptionHandler` maps them to RFC 7807 problems.

## Adding a new frontend page

1. Create `src/pages/MyPage.tsx`.
2. Wire it into `src/App.tsx`'s `<Routes>` block.
3. Add a nav entry in `src/components/layout/Sidebar.tsx`.
4. Use `useQuery` / `useMutation` from `@tanstack/react-query` for
   data fetching — the `QueryClient` is configured at root.
5. API calls go through `src/api/client.ts` — `get<T>(path, params?)`
   and `post<T, B>(path, body)`. TypeScript types live in
   `src/api/types.ts`; keep them in sync with the Java records.
6. UI primitives are in `src/components/ui/` — prefer `<Card>`,
   `<VerdictBadge>`, `<HashDisplay>` over hand-rolling.
7. Styling: Tailwind classes (no custom CSS modules in this codebase).
   The token set is in `tailwind.config.js`'s `theme.extend.colors`.

## Build pipeline

The Maven build phases relevant to the web UI:

1. `generate-resources`:
   - `frontend-maven-plugin:install-node-and-npm` — downloads Node 20
     into `target/node/` on first run, cached on subsequent.
   - `frontend-maven-plugin:npm install` — installs deps from
     `../carvetrace-ui-web/package.json`.
   - `frontend-maven-plugin:npm run build` — runs `tsc --noEmit && vite
     build`, producing `../carvetrace-ui-web/dist/`.
2. `process-resources`:
   - `maven-resources-plugin:copy-resources` — copies
     `../carvetrace-ui-web/dist/*` into
     `target/classes/static/`.
3. `package`:
   - `maven-shade-plugin:shade` — merges all dependency jars into one
     fat jar at `target/carvetrace.jar`.
   - The `AppendingTransformer` for
     `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`
     is critical — without it, only one Spring Boot module's
     auto-config imports survive shading and the Actuator endpoints
     don't register.
   - `maven-antrun-plugin:make-executable` — prepends a POSIX shell
     stub so `./target/carvetrace` runs directly.

## Skipping the SPA build

Pass `-Dwebui.skip=true` to skip both the npm round-trip and the
resource-copy step. The resulting JAR will be missing the SPA assets;
the SPA pages 404 but all REST endpoints still work.

## Testing

- Backend integration tests: `mvn test` runs the carvetrace-cli suite,
  including any `@SpringBootTest` controller tests you add. The
  cleanest pattern: bind a `SimpleMeterRegistry`, instantiate the
  controller with a mocked service, assert response shapes via
  `MockMvc`.
- Frontend smoke tests: `npm test` is a no-op in v0.2.2; UI flows are
  validated manually against the running server. Playwright-driven E2E
  tests are a v0.3 candidate.

## Common pitfalls

- **Forgetting the AppendingTransformer**: actuator endpoints silently
  vanish from `/actuator/`. Symptom: only `health` and `info` show up
  even though you configured exposure.
- **`@SpringBootApplication` scanBasePackages**: only my package is
  scanned. Don't expect cross-package component discovery without
  explicit `@Import` or autoconfig wiring.
- **PicoCLI + Spring Boot interaction**: `ServeCommand.call()` must
  **block** (CountDownLatch) so the CLI's `main` doesn't fall through
  to `System.exit(0)` and tear down Tomcat.
- **Resource handler vs API mapping**: `addResourceHandler("/**")` is
  greedy. Always exclude `/api/`, `/actuator/`, `/ws/` prefixes in
  the SPA fallback resolver.
- **Vite alias `@/`**: tsconfig + vite.config must agree on the
  `paths` mapping. Don't add path aliases in only one place.

## v0.3 roadmap (planned, not in v0.2.2)

- WebSocket progress streaming for long-running operations.
- Authentication (probably OAuth2 / OIDC with PKCE).
- Multi-tenant / multi-shard view (current is 1 producer × 1 shard).
- Persistent job history (today in-memory).
- Playwright E2E test suite.
- Service-worker offline caching of the SPA.
