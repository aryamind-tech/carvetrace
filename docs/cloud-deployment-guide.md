# CarveTrace cloud deployment — overview

This guide is the entry point for deploying CarveTrace to a cloud
environment. It describes the deployment models CarveTrace supports,
the storage / network / secrets / observability considerations that
apply to all of them, and points to per-cloud guides for AWS, Azure,
GCP, and cloud-agnostic Kubernetes.

## Deployment models

CarveTrace ships as a library / SDK + a sample producer + a CLI. There
is **no managed service**; customers run the SDK inside their own
applications. Three deployment shapes are common:

| Shape | When | Notes |
|---|---|---|
| **Embedded in application JVM** | Customer already has a Spring Boot or plain-JVM application that emits the events to attest. | Add `carvetrace-sdk-spring-boot-starter` as a dep. Easiest. |
| **Sidecar producer** | Customer's application emits events to Kafka / a message broker; the CarveTrace SDK runs in a separate process consuming + attesting. | See `carvetrace-samples/sample-bridge-kafka`. Suits service meshes. |
| **Batch producer** | Periodic / scheduled jobs that attest historical data. | See `carvetrace-samples/sample-batch-migration`. K8s `CronJob` etc. |

In all three shapes, the SDK persists chain state to a local RocksDB
under `${CARVETRACE_DATA_DIR}` (default `/var/lib/carvetrace`). Plan
for persistent storage on every node that runs a CarveTrace producer.

## Decision matrix — embedded vs Kubernetes vs serverless

| Concern | Embedded in app | Kubernetes StatefulSet | Serverless (Lambda / Cloud Run) |
|---|---|---|---|
| Setup complexity | Lowest | Medium | Highest |
| State persistence | Inherits app's | StatefulSet + PVC | Requires external state (S3 / DB) — RocksDB local-only by default |
| Single-writer-per-shard | App responsibility | StatefulSet pod ordinality | Hard — requires distributed lock / external coordinator |
| Cost | Marginal | Pod + PVC + load balancer | Per-invocation; can be cheap or surprising |
| Recommended for | Latency-sensitive in-process attestation | Production server-side producers | NOT recommended in v0.2.0 — local chain state breaks |

**v0.2.0 recommendation**: embed in the application or run as a
Kubernetes StatefulSet. Serverless requires external chain-state
storage that is not in the v0.2.0 surface (a v0.3+ feature once the
chain-head store gets a remote-only adapter).

## Storage

The on-node CarveTrace state is RocksDB at `${CARVETRACE_DATA_DIR}`.
Sizing rule of thumb: **~120 bytes / event** for the chain log + ~600 bytes
per shipped `.ctp` proof file (independent of event count).

Storage class recommendations:

- **AWS**: EBS `gp3` (right-sized) for the StatefulSet PVC. EFS works for
  read-only verify pods but the producer needs block storage for fsync
  semantics.
- **Azure**: Premium SSD v2 (right-sized). Premium SSD v1 OK if PSv2 not
  available in the region.
- **GCP**: `pd-ssd` (provisioned IOPS in higher tiers if write throughput
  matters).
- **On-prem K8s**: any block PV with `fsync` semantics.

Backup: **always** snapshot the PVC volume periodically. The chain is the
authoritative state; losing it loses signing history. See per-cloud
guides for snapshot strategies.

## Network

CarveTrace producers need:

- **Outbound HTTPS** to the TSA provider URL(s) (default Sectigo public
  TSA + DigiCert; can be overridden via `carvetrace.tsa.providers`).
- **Outbound to the customer's downstream sink** if the outbox stack is
  enabled (Kafka, S3, etc.).
- **No inbound traffic** unless the application embeds CarveTrace in a
  request-handler (then the application's own inbound rules apply).

Verifiers (running `carvetrace-cli verify` or the WASM SPA) need:

- **No network** for the WASM verifier — verification is fully in-browser
  + offline.
- **Outbound HTTPS** to TSA provider(s) for the Java CLI if running RFC
  3161 timestamp-token validation against the embedded anchors.

## Secrets management

CarveTrace's signing key is the production-critical secret. Options:

| Pattern | When |
|---|---|
| **File on PVC**, read by the SDK at startup | Simplest. Use cloud-native secret stores (KMS-encrypted PVC, sealed-secret, external-secrets) to manage rotation. |
| **Env-var loaded at startup** | For sidecar / serverless paths where the orchestrator injects the secret. Set `CARVETRACE_PRODUCER_KEY_PEM=<full PEM body>`. |
| **PKCS#11 HSM** | For evidence-grade deployments where a software key is unacceptable. See `carvetrace-sdk-java-pro/.../pkcs11/`. |

Recommended default: mount the key at `/etc/carvetrace/keys/producer-key.pem`
via a Kubernetes Secret (or equivalent cloud-native mechanism), with
`mode: 0400` so only the running container can read it.

## Observability

Prometheus + Grafana wiring is documented in
[`observability-guide.md`](observability-guide.md). The TL;DR:

1. Add `micrometer-registry-prometheus` + `spring-boot-starter-actuator`
   to the application classpath.
2. Expose `/actuator/prometheus` + `/actuator/carvetrace` +
   `/actuator/health`.
3. Import `docs/grafana/carvetrace-dashboard.json` into Grafana.

For cloud-managed Prometheus (AWS AMP / Azure Monitor / GCP MSfP), see
the per-cloud guide.

## Cost considerations

CarveTrace adds three cost dimensions to your cloud bill:

1. **Storage** (PVC for chain state) — ~120 bytes/event * event count
   + retention window. For 1M events/day with a 30-day retention,
   that's ~3.6 GB of PVC.
2. **TSA anchoring** — public free TSAs (Sectigo, DigiCert) cost
   nothing. Paid TSAs (DigiCert Cloud HSM, AATL providers) bill per
   anchor; CarveTrace anchors on a configurable schedule (default
   1/hour). Math: 24 anchors/day * 365 days = ~9k anchors/year.
3. **Observability** — Prometheus scrape volume + Grafana licence (if
   cloud-managed). Roughly proportional to the number of producer pods.

## Per-cloud guides

- [AWS deployment](cloud/aws-deployment.md) — ECS Fargate / EKS / Secrets Manager / CloudWatch / AMP
- [Azure deployment](cloud/azure-deployment.md) — AKS / Key Vault / Azure Monitor
- [GCP deployment](cloud/gcp-deployment.md) — GKE / Secret Manager / Workload Identity / Cloud Monitoring
- [Kubernetes (cloud-agnostic)](cloud/kubernetes-deployment.md) — StatefulSet pattern, RBAC, secrets, NetworkPolicy

## Helm chart skeleton

The reference Helm chart lives at `deploy/helm/carvetrace/`. It's a
**skeleton** — customers adapt it for their context (deployment shape,
storage class, secret injection mechanism). See
[`kubernetes-deployment.md`](cloud/kubernetes-deployment.md) for guidance
on customising.
