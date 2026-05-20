# CarveTrace

CarveTrace is a Java + Python evidence engine that gives existing event
streams cryptographic audit-grade integrity — every event signed with
ECDSA P-256, hash-chained to its predecessor, replayable from cold
storage years later, byte-for-byte identical across Java / Python / WASM
verifiers.

## Quick start

The shortest path to seeing CarveTrace work end-to-end: the
sample-ai-inference demo.

```bash
cd /home/othman/projects/carvetrace-samples/sample-ai-inference
./demo.sh
```

It boots a sample producer, captures 25 synthetic AI-inference events,
emits a `.ctp` witness-proof, then verifies the proof with the standalone
CLI. The script's tail prints the verification verdict.

## Web UI (v0.2.2)

For a browser-based view of a running producer's chain:

```bash
java -jar carvetrace-cli.jar serve --carve-data /var/lib/carvetrace
```

Opens at `http://127.0.0.1:8080/`. Local-only by default. See
[`docs/web-ui-guide.md`](docs/web-ui-guide.md) for the full guide.

## Repo map

This is the meta-repo. The product surface is split across sibling
directories under `/home/othman/projects/carvetrace-*`:

| Repo | Purpose |
|---|---|
| `carvetrace-protocol` | Canonical Protobuf3 + CBOR schemas (`.ctp` format). |
| `carvetrace-sdk-java-core` | Stable SDK surface: `EventProducer`, `EventConsumer`, `RawRecord`, etc. |
| `carvetrace-sdk-java-pro` | Pro features: bridge runtime, batch migrator, multi-party signers, packager. |
| `carvetrace-sdk-spring-boot-starter` | `@CarveProducer` / `@CarveConsumer` / `@CarveOutboxProducer` annotations + auto-config. |
| `carvetrace-sdk-adapter-{file,jdbc,kafka,rocksdb,s3}` | Pluggable EventSource / EventSink adapters. |
| `carvetrace-verify` | Java reference verifier + `CtpFileReader` + `CtpFileWriter`. |
| `carvetrace-verify-python` | Python cross-impl verifier + corpus harness. |
| `carvetrace-verify-wasm` | Rust + WebAssembly drag-and-drop browser verifier. |
| `carvetrace-cli` | `carvetrace verify / reconcile / prove-event / report` CLI. |
| `carvetrace-samples` | sample-ai-inference, sample-batch-migration, sample-bridge-kafka, sample-spring-boot-kafka. |

## Documentation

| Document | Audience |
|---|---|
| [`docs/capabilities-inventory.md`](docs/capabilities-inventory.md) | Future-self + prospect technical leads. Full surface inventory with file-anchored proof of each capability. |
| [`docs/sdk-feature-matrix.md`](docs/sdk-feature-matrix.md) | Decision matrix for embedding choices. |
| [`docs/protocol-reference.md`](docs/protocol-reference.md) | Public `.ctp` protocol spec. |
| [`docs/architecture.md`](docs/architecture.md) | Three operational modes + module map. |
| [`docs/reconcile-guide.md`](docs/reconcile-guide.md) | `carvetrace reconcile` user guide. |
| [`docs/evidence-report-guide.md`](docs/evidence-report-guide.md) | Evidence summary PDF / HTML rendering. |
| [`docs/ai-evidence-guide.md`](docs/ai-evidence-guide.md) | AI Decision Evidence platform guide. EU AI Act / Article 12 mapping lives in [`docs/article-12-mapping.md`](docs/article-12-mapping.md) ; sibling docs cover [NIST AI RMF](docs/nist-ai-rmf-mapping.md) and [ISO/IEC 42001](docs/iso-42001-mapping.md). |
| [`docs/tsa-anchoring-guide.md`](docs/tsa-anchoring-guide.md) | RFC 3161 timestamp anchoring. |
| [`docs/observability-guide.md`](docs/observability-guide.md) | Prometheus + Grafana wiring. |
| [`docs/cloud-deployment-guide.md`](docs/cloud-deployment-guide.md) | Cloud deployment overview. |
| [`docs/cloud/aws-deployment.md`](docs/cloud/aws-deployment.md) | AWS-specific guide. |
| [`docs/cloud/azure-deployment.md`](docs/cloud/azure-deployment.md) | Azure-specific guide. |
| [`docs/cloud/gcp-deployment.md`](docs/cloud/gcp-deployment.md) | GCP-specific guide. |
| [`docs/cloud/kubernetes-deployment.md`](docs/cloud/kubernetes-deployment.md) | Cloud-agnostic Kubernetes. |
| [`docs/web-ui-guide.md`](docs/web-ui-guide.md) | Embedded web UI (`serve` command) user guide. |
| [`docs/web-ui-api.md`](docs/web-ui-api.md) | Web UI REST API reference. |
| [`docs/web-ui-development.md`](docs/web-ui-development.md) | Web UI developer / extension guide. |
| [`docs/roadmap.md`](docs/roadmap.md) | What's shipped / deferred / pending. |
| [`docs/carvetrace-decommission.md`](docs/carvetrace-decommission.md) | 2026-05-15 Carvetrace→CarveTrace migration runbook. |

## Deployment

For production deployment see [`deploy/helm/carvetrace/`](deploy/helm/carvetrace/)
and the per-cloud guides under `docs/cloud/`. Dockerfiles for the sample
producer and CLI live in `carvetrace-samples/sample-ai-inference/`
and `carvetrace-cli/` respectively.

## Licensing

Per-repo `LICENSE` (Apache 2.0 for the verifier and the canonical
proto schemas; commercial license for the Pro SDK). See each repo's
`LICENSE.md` for terms.

## Status

v0.2.0 was shipped 2026-05-15. See [`docs/roadmap.md`](docs/roadmap.md)
for the full version history + what's deferred to v0.2.x / v0.3+.
