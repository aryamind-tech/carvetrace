# GCP deployment guide

Deploy a CarveTrace producer on GCP. **GKE** is the recommended target.
Cloud Run is viable only for the embedded shape (no stateful chain;
chain state must live elsewhere — not supported in v0.2.0).

## Container image — Artifact Registry

```bash
gcloud artifacts repositories create carvetrace \
  --repository-format=docker \
  --location=<region>

docker tag carvetrace-producer:0.1.0 \
  <region>-docker.pkg.dev/<project>/carvetrace/producer:0.1.0
docker push <region>-docker.pkg.dev/<project>/carvetrace/producer:0.1.0
```

GKE auth: nodes' service account needs `Artifact Registry Reader`.

## Storage — Persistent Disk

Use **GCE Persistent Disk** with `pd-ssd`:

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: carvetrace-pd-ssd
provisioner: pd.csi.storage.gke.io
parameters:
  type: pd-ssd
  csi.storage.k8s.io/fstype: ext4
volumeBindingMode: WaitForFirstConsumer
reclaimPolicy: Retain
```

For higher IOPS, GKE supports **Hyperdisk Extreme** (regions vary);
swap the provisioner parameters accordingly.

## Secrets — Secret Manager + Workload Identity

1. Create the Secret Manager secret:
   ```bash
   gcloud secrets create carvetrace-producer-key --replication-policy=automatic
   gcloud secrets versions add carvetrace-producer-key --data-file=producer-key.pem
   ```
2. Configure **GKE Workload Identity** so the pod's ServiceAccount maps
   to a GCP IAM service account that has `roles/secretmanager.secretAccessor`
   on the secret:
   ```bash
   gcloud iam service-accounts create carvetrace-producer
   gcloud secrets add-iam-policy-binding carvetrace-producer-key \
     --member="serviceAccount:carvetrace-producer@<project>.iam.gserviceaccount.com" \
     --role="roles/secretmanager.secretAccessor"

   kubectl annotate serviceaccount carvetrace-producer \
     iam.gke.io/gcp-service-account=carvetrace-producer@<project>.iam.gserviceaccount.com
   ```
3. Mount the secret into the pod via the **GCP Secrets Store CSI Driver
   provider**:
   ```yaml
   apiVersion: secrets-store.csi.x-k8s.io/v1
   kind: SecretProviderClass
   metadata:
     name: carvetrace-keys
   spec:
     provider: gcp
     parameters:
       secrets: |
         - resourceName: "projects/<project>/secrets/carvetrace-producer-key/versions/latest"
           path: "producer-key.pem"
   ```

## Observability — Cloud Monitoring

GKE includes the **Google Managed Service for Prometheus (GMP)** out of
the box. It scrapes `/actuator/prometheus` automatically when the pod
has the `monitoring.googleapis.com/scrape: "true"` annotation:

```yaml
metadata:
  annotations:
    monitoring.googleapis.com/scrape: "true"
    monitoring.googleapis.com/port: "8080"
    monitoring.googleapis.com/path: "/actuator/prometheus"
```

The same metrics are queryable in Cloud Monitoring via PromQL. For
Grafana, use Grafana Cloud or self-hosted with the GCP data source.

Logs: stdout flows to Cloud Logging automatically. With
`CARVETRACE_LOG_FORMAT=json` the JSON fields parse natively.

## Backup — PD snapshots

Use Compute Engine snapshot schedules attached to the PD. Recommended:
hourly snapshots, 30-day retention. Cross-region snapshots are supported
for DR.

```bash
gcloud compute resource-policies create snapshot-schedule carvetrace-hourly \
  --region=<region> --hourly-schedule=1 --start-time=00:00 \
  --max-retention-days=30 --storage-location=<region>

# attach to the PV's underlying disk via gke pd-snapshot-controller or
# by labeling the PVC; see GKE docs.
```

## Networking — VPC + Cloud Firewall

Producer pod outbound:

- 443 to TSA endpoints (or VPC Peering / Private Google Access for a
  closed deployment).
- Outbound to downstream sink (Pub/Sub, GCS, etc.).

For private GKE clusters, use **Cloud NAT** for egress; producer pods
themselves can be on a private node pool with no public IPs.

## Provisioning checklist

- [ ] Artifact Registry repo for the producer image
- [ ] GKE cluster with Workload Identity enabled
- [ ] PD CSI driver (enabled by default on GKE)
- [ ] StorageClass `carvetrace-pd-ssd`
- [ ] Secret Manager secret with the producer signing key
- [ ] GCP service account + Workload Identity binding
- [ ] Secrets Store CSI driver with GCP provider
- [ ] GMP scrape annotations on the producer Pod template
- [ ] Snapshot schedule on the producer PD
- [ ] Cloud NAT / VPC routing for outbound

## Helm install

```bash
helm install carvetrace-prod ./deploy/helm/carvetrace \
  --namespace carvetrace --create-namespace \
  --set image.repository=<region>-docker.pkg.dev/<project>/carvetrace/producer \
  --set image.tag=0.1.0 \
  --set persistence.storageClass=carvetrace-pd-ssd \
  --set serviceAccount.annotations."iam\.gke\.io/gcp-service-account"=carvetrace-producer@<project>.iam.gserviceaccount.com \
  --set secret.csi.enabled=true \
  --set secret.csi.provider=gcp \
  --set secret.csi.providerClass=carvetrace-keys \
  --set podAnnotations."monitoring\.googleapis\.com/scrape"=true \
  --set podAnnotations."monitoring\.googleapis\.com/port"=8080 \
  --set podAnnotations."monitoring\.googleapis\.com/path"=/actuator/prometheus
```

## Authentication and RBAC (v0.2.3)

GCP-native paths :

1. **Cloud Run + IAP** (Identity-Aware Proxy). IAP forwards
   `X-Goog-Authenticated-User-Email` ; pair it with an `oauth2-proxy`
   sidecar configured for the Google provider to convert into the canonical
   `X-Auth-Request-*` headers CarveTrace expects.

2. **GKE + oauth2-proxy sidecar**. Same pattern as the Kubernetes guide ;
   bind CarveTrace to `127.0.0.1` and let the proxy handle the OIDC flow
   against Google Workspace.

Group claims in Google Workspace require either Cloud Identity Premium
(for group membership claims via the Cloud Identity API + the
`--google-group` oauth2-proxy flag) OR a domain-wide single-role model
via `oauth2-proxy --email-domain=example.com`. See the Google Workspace
section of [`../auth-deployment-guide.md`](../auth-deployment-guide.md).
