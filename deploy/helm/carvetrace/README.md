# CarveTrace Helm chart skeleton

Reference Helm chart for deploying a CarveTrace producer as a Kubernetes
StatefulSet. **Skeleton, not production-ready**: operators adapt for
their cluster (storage class, secrets mechanism, network policy CIDRs,
service exposure, observability sidecars).

## Quick start

```bash
helm install carvetrace-prod ./deploy/helm/carvetrace \
  --namespace carvetrace --create-namespace \
  --set image.repository=<registry>/carvetrace-producer \
  --set image.tag=0.1.0 \
  --set persistence.storageClass=<your-storage-class> \
  --set secret.name=<existing-secret-with-producer-key>
```

## What's templated

- `templates/statefulset.yaml` — single-writer-per-shard StatefulSet with
  PVC template, security context, probes, env config, key mount.
- `templates/service.yaml` — headless Service for the StatefulSet.
- `templates/serviceaccount.yaml` — optional ServiceAccount with
  cloud-native workload-identity annotations.
- `templates/servicemonitor.yaml` — optional ServiceMonitor for
  Prometheus Operator.
- `templates/networkpolicy.yaml` — optional egress lock-down.
- `templates/NOTES.txt` — post-install instructions.

## Values

See `values.yaml` for the full surface. Key knobs:

| value | what |
|---|---|
| `replicas` | Number of shards. Each replica owns exactly one shard. |
| `persistence.storageClass` | Cluster-specific storage class. See per-cloud guides. |
| `secret.mode` | `vanilla` (Kubernetes Secret), `csi` (Secrets Store CSI Driver), `external` (Secret exists already). |
| `serviceAccount.annotations` | Cloud-native workload-identity annotation (EKS / AKS / GKE). |
| `metrics.serviceMonitor.enabled` | Enable Prometheus scrape config (requires Prometheus Operator). |
| `networkPolicy.enabled` | Lock egress to TSA + downstream sinks. |

## Cloud-specific guides

- AWS: `carvetrace/docs/cloud/aws-deployment.md`
- Azure: `carvetrace/docs/cloud/azure-deployment.md`
- GCP: `carvetrace/docs/cloud/gcp-deployment.md`
- Cloud-agnostic Kubernetes: `carvetrace/docs/cloud/kubernetes-deployment.md`

## Not in v0.2.0

- Operator (CRD + controller) for declarative producer lifecycle — v0.3 candidate.
- Multi-replica per shard — chain state is single-writer; HPA is incompatible with the producer.
- ConfigMap rendering for `application.yml` — the v0.2.0 starter expects environment-variable configuration.

## Publishing to Artifact Hub

The chart is **not published** to Artifact Hub or any Helm registry as of
v0.2.0. Operator may package + push via `helm package` once the chart
templates have been adapted for their context.
