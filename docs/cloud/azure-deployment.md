# Azure deployment guide

Deploy a CarveTrace producer on Azure. **AKS** (Azure Kubernetes Service)
is the recommended target for production producers. App Service is
viable for embedded shapes only (no stateful chain).

## Container image

Push to ACR (Azure Container Registry):

```bash
az acr login --name <registry>
docker tag carvetrace-producer:0.1.0 <registry>.azurecr.io/carvetrace-producer:0.1.0
docker push <registry>.azurecr.io/carvetrace-producer:0.1.0
```

Bind AKS to ACR via `az aks update -n <cluster> -g <rg> --attach-acr <registry>`.

## Storage — Azure Managed Disk

Use the **Azure Disk CSI driver** with a `Premium_LRS` `StorageClass`:

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: carvetrace-managed-premium
provisioner: disk.csi.azure.com
parameters:
  storageAccountType: Premium_LRS
  kind: Managed
  fsType: ext4
volumeBindingMode: WaitForFirstConsumer
reclaimPolicy: Retain
```

For higher IOPS, use **Premium SSD v2** (regions vary). Premium LRS is
the safe default.

## Secrets — Azure Key Vault + Workload Identity

1. Create the Key Vault and store the signing key as a secret:
   ```bash
   az keyvault create -n carvetrace-prod-kv -g <rg> --location <region> \
     --enable-rbac-authorization
   az keyvault secret set --vault-name carvetrace-prod-kv \
     --name producer-key --file producer-key.pem
   ```
2. Configure **Azure AD Workload Identity** on the AKS cluster (preferred
   over the deprecated AAD Pod Identity).
3. Mount the secret into the producer pod via the **Secrets Store CSI
   Driver** with Azure provider:
   ```yaml
   apiVersion: secrets-store.csi.x-k8s.io/v1
   kind: SecretProviderClass
   metadata:
     name: carvetrace-keys
   spec:
     provider: azure
     parameters:
       usePodIdentity: "false"
       useVMManagedIdentity: "false"
       clientID: <workload-identity-client-id>
       keyvaultName: carvetrace-prod-kv
       cloudName: AzurePublicCloud
       objects: |
         array:
           - |
             objectName: producer-key
             objectType: secret
             objectAlias: producer-key.pem
       tenantId: <tenant-id>
   ```

The producer pod's ServiceAccount needs the `azure.workload.identity/client-id`
annotation; the Key Vault role assignment is `Key Vault Secrets User`.

## Observability — Azure Monitor

Two paths:

1. **Azure Monitor managed Prometheus** — first-party Prometheus-compatible
   service. Scrapes `/actuator/prometheus` via the AMA (Azure Monitor
   Agent) collector. Grafana via Azure Managed Grafana with the workspace
   data source.
2. **Container Insights** — built-in metrics + logs without the
   Prometheus layer. Coarser, cheaper.

Logs: stdout from the container goes to Azure Monitor Logs
automatically if Container Insights is enabled. Combined with
`CARVETRACE_LOG_FORMAT=json` the entries are queryable in Log Analytics
with structured field access.

## Backup — Azure Backup

Azure Backup for AKS supports persistent volume snapshotting via
**Velero** (the underlying tooling). Recommended policy: hourly
snapshots, 30-day retention. Snapshots land in a Recovery Services
Vault.

For cross-region DR, Azure-to-Azure Site Recovery can replicate the
underlying disks; less common for CarveTrace deployments since the
chain is replayable via the SDK's restore-and-replay path.

## Networking — NSG + Private Link

Producer pod outbound:

- 443 to public TSAs (or NSG-allow only to the Aryamind/customer TSA proxy
  if running in a closed network).
- Outbound to the downstream sink (Event Hubs, Storage, etc.).

For zero-egress deployments, route TSA traffic through a Private Link
service to an Aryamind-operated TSA proxy (out of scope in v0.2.0;
contact Aryamind for the pre-release option).

## Provisioning checklist

- [ ] ACR with admin user disabled, RBAC enabled
- [ ] AKS cluster bound to ACR via attach-acr
- [ ] Azure Disk CSI driver enabled
- [ ] StorageClass `carvetrace-managed-premium`
- [ ] Key Vault with the producer signing key + RBAC role assignment
- [ ] Workload Identity configured on the AKS cluster
- [ ] Secrets Store CSI driver with the Azure provider
- [ ] Azure Monitor Prometheus or Container Insights enabled
- [ ] Velero / Azure Backup for the producer PVCs
- [ ] NSG: outbound 443 only

## Helm install

```bash
helm install carvetrace-prod ./deploy/helm/carvetrace \
  --namespace carvetrace --create-namespace \
  --set image.repository=<registry>.azurecr.io/carvetrace-producer \
  --set image.tag=0.1.0 \
  --set persistence.storageClass=carvetrace-managed-premium \
  --set serviceAccount.annotations."azure\.workload\.identity/client-id"=<client-id> \
  --set secret.csi.enabled=true \
  --set secret.csi.provider=azure \
  --set secret.csi.providerClass=carvetrace-keys
```

## Authentication and RBAC (v0.2.3)

Azure-native pattern : **App Service** Easy Auth in front of the CarveTrace
container forwards Azure AD identity headers. For the AKS path (preferred
when you also run other workloads), deploy `oauth2-proxy` as a sidecar
with the Microsoft Entra ID provider and bind CarveTrace to `127.0.0.1`.

```
oauth2-proxy args:
  --provider=oidc
  --oidc-issuer-url=https://login.microsoftonline.com/<tenant>/v2.0
  --client-id=<carvetrace-app-id>
  --scope=openid profile email groups
```

Map Entra ID security groups to CarveTrace roles in `carvetrace.rbac.role-mappings`.
See [`../auth-deployment-guide.md`](../auth-deployment-guide.md) for the
Azure AD walkthrough, including the **Token configuration → Add groups
claim** step which is required so group claims actually land in the ID
token.
