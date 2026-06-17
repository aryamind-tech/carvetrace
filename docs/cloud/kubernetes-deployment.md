# Kubernetes deployment guide (cloud-agnostic)

Deploy a CarveTrace producer to any Kubernetes cluster. The pattern is
deliberately portable — it works on EKS / AKS / GKE / OpenShift /
self-hosted clusters with minimal per-cloud changes.

> **Canonical Helm chart shipped in v0.4 :**
> [`carvetrace-cli/charts/carvetrace`](https://github.com/aryamind-tech/carvetrace-cli/tree/service-mode/charts/carvetrace).
> The chart implements the StatefulSet pattern documented below and is the
> recommended starting point. The rest of this guide explains the underlying
> shape so you can customize the chart's `values.yaml` confidently.
>
> Quick install :
>
> ```bash
> # 1. Generate producer key pair (custody stays with you)
> openssl ecparam -name prime256v1 -genkey -noout -out producer-key.pem
> openssl ec -in producer-key.pem -pubout -out producer-pub.pem
>
> # 2. Create the Secret (or back it with External-Secrets Operator)
> kubectl -n carvetrace create secret generic carvetrace-producer-key \
>   --from-file=producer-key.pem=./producer-key.pem \
>   --from-file=producer-pub.pem=./producer-pub.pem
>
> # 3. Install the chart
> helm install carvetrace ./charts/carvetrace \
>   --namespace carvetrace --create-namespace \
>   --set producer.id=my-producer \
>   --set chainStorage.size=50Gi
> ```

## Why StatefulSet

CarveTrace producers are **stateful**: each replica owns a RocksDB
chain log that must persist across restarts and rolling updates.
Critically, **only one writer per shard** can run at a time — the chain
is single-writer-per-shard by design.

StatefulSet gives:

- Stable pod identity (`carvetrace-producer-0`, `-1`, …)
- Stable PVC binding (each pod gets its own volume that survives rolling
  restarts)
- Ordered, non-overlapping rollout (a new pod doesn't start until the
  previous one is terminated and its PVC is detached)

Deployment will NOT work safely — two replicas can write the same chain
simultaneously and corrupt it.

## Reference StatefulSet

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: carvetrace-producer
  namespace: carvetrace
spec:
  serviceName: carvetrace-producer
  replicas: 1               # exactly one per shard, see "Multi-shard"
  selector:
    matchLabels: {app: carvetrace-producer}
  template:
    metadata:
      labels: {app: carvetrace-producer}
    spec:
      serviceAccountName: carvetrace-producer
      securityContext:
        runAsNonRoot: true
        runAsUser: 65532
        fsGroup: 65532
      containers:
        - name: producer
          image: <registry>/carvetrace-producer:0.1.0
          ports:
            - {containerPort: 8080, name: http}
            - {containerPort: 8081, name: management}
          env:
            - name: CARVETRACE_DATA_DIR
              value: /var/lib/carvetrace
            - name: CARVETRACE_LOG_FORMAT
              value: json
            - name: SPRING_PROFILES_ACTIVE
              value: production
          volumeMounts:
            - {name: data, mountPath: /var/lib/carvetrace}
            - {name: keys, mountPath: /etc/carvetrace/keys, readOnly: true}
          resources:
            requests: {cpu: 200m, memory: 512Mi}
            limits:   {cpu: 1,    memory: 1Gi}
          readinessProbe:
            httpGet: {path: /actuator/health/readiness, port: management}
            initialDelaySeconds: 10
            periodSeconds: 5
          livenessProbe:
            httpGet: {path: /actuator/health/liveness, port: management}
            initialDelaySeconds: 30
            periodSeconds: 10
      volumes:
        - name: keys
          csi:
            driver: secrets-store.csi.k8s.io
            readOnly: true
            volumeAttributes:
              secretProviderClass: carvetrace-keys
  volumeClaimTemplates:
    - metadata: {name: data}
      spec:
        accessModes: [ReadWriteOnce]
        storageClassName: <your-storage-class>
        resources:
          requests: {storage: 20Gi}
```

## Multi-shard

For production at scale, split the chain across multiple shards (e.g.,
one shard per tenant or per data domain). Each shard is one StatefulSet
replica:

```yaml
spec:
  replicas: 5     # 5 shards
```

Each pod owns the shard whose index matches its ordinal
(`carvetrace-producer-0` owns shard 0, etc.). Configure the application
to derive its shard id from `HOSTNAME` or the pod-ordinal downward API.

## RBAC — minimum

```yaml
apiVersion: v1
kind: ServiceAccount
metadata: {name: carvetrace-producer, namespace: carvetrace}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {name: carvetrace-producer, namespace: carvetrace}
rules:
  - apiGroups: [""]
    resources: ["configmaps"]
    resourceNames: ["carvetrace-config"]
    verbs: ["get"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: {name: carvetrace-producer, namespace: carvetrace}
roleRef: {apiGroup: rbac.authorization.k8s.io, kind: Role, name: carvetrace-producer}
subjects:
  - {kind: ServiceAccount, name: carvetrace-producer, namespace: carvetrace}
```

Pod Security Standards: the StatefulSet above is **restricted**-compatible
(`runAsNonRoot`, `runAsUser` set, no host paths, no privilege escalation).

## NetworkPolicy

Lock outbound to only the TSA endpoints + downstream sink + DNS:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: carvetrace-producer, namespace: carvetrace}
spec:
  podSelector: {matchLabels: {app: carvetrace-producer}}
  policyTypes: [Egress]
  egress:
    - to: [{namespaceSelector: {matchLabels: {kubernetes.io/metadata.name: kube-system}}}]
      ports: [{protocol: UDP, port: 53}, {protocol: TCP, port: 53}]
    - to: []   # external TSA — narrow to specific CIDRs / DNS names if known
      ports: [{protocol: TCP, port: 443}]
    # add per-sink rules (e.g., Kafka, Postgres)
```

Tighten the `to: []` for production: use Cilium / Calico identity-aware
rules if available, or carve specific TSA endpoint CIDRs.

## Secret options

Three viable patterns for the signing key, ordered by recommended:

1. **External Secrets Operator** + cloud secret store (AWS Secrets
   Manager, Azure Key Vault, GCP Secret Manager). The pod sees a
   regular `Secret` resource; rotation handled out-of-band.
2. **Secrets Store CSI Driver** with cloud provider (per-cloud guides
   above). Direct mount from the secret store; no Kubernetes Secret
   resource exists, reducing exposure.
3. **Vanilla Kubernetes Secret** + node-disk encryption + sealed-secrets
   or SOPS for repo storage. Simplest, lowest external dependency.

Pattern 3 is fine for dev/staging; for production prefer 1 or 2.

## ServiceMonitor (Prometheus Operator)

If the cluster runs `kube-prometheus-stack`:

```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: carvetrace-producer
  namespace: carvetrace
  labels: {release: kube-prometheus-stack}
spec:
  selector: {matchLabels: {app: carvetrace-producer}}
  endpoints:
    - port: management
      path: /actuator/prometheus
      interval: 30s
```

## Helm chart skeleton

`deploy/helm/carvetrace/` ships a skeleton with the StatefulSet above,
templated values for image / storage / secrets / monitoring. The
README in that directory documents the configurable surface; customers
adapt for their cluster.

## Authentication and RBAC (v0.2.3)

The producer pod ships an embedded web UI which v0.2.3 exposes behind
RBAC. The recommended Kubernetes pattern is to deploy `oauth2-proxy` as
a sidecar in the same pod and route ingress through it ; CarveTrace
itself binds to `127.0.0.1` so the proxy is the only thing that can
reach it.

```yaml
spec:
  template:
    spec:
      containers:
        - name: oauth2-proxy
          image: quay.io/oauth2-proxy/oauth2-proxy:v7.6.0
          args:
            - --provider=oidc
            - --oidc-issuer-url=https://your-idp.example.com
            - --upstream=http://127.0.0.1:8080/
            - --http-address=0.0.0.0:4180
            - --set-xauthrequest=true
            - --scope=openid profile email groups
          envFrom:
            - secretRef: { name: oauth2-proxy-secrets }
          ports:
            - { containerPort: 4180 }

        - name: carvetrace
          image: aryamind/carvetrace-cli:0.2.3
          args:
            - serve
            - --carve-data=/data
            - --bind=127.0.0.1
            - --rbac-enabled
            - --rbac-header-source=oauth2-proxy
```

The Service points at port 4180 (the proxy). The full IdP-specific setup
(Okta / Azure AD / Keycloak / Google) + the role/group mapping live in
[`../auth-deployment-guide.md`](../auth-deployment-guide.md).

For a Traefik-native cluster, use a `forwardAuth` middleware against
oauth2-proxy and point `--rbac-header-source=traefik` so CarveTrace reads
`X-Forwarded-User` + `X-Forwarded-Groups`.

## What's NOT in v0.2.0

- **Operator** (CRD + controller for declarative producer lifecycle) —
  v0.3 candidate.
- **Distributed chain state** — RocksDB is local-only; a remote-store
  chain-head adapter is a v0.3 candidate (would unlock serverless +
  multi-replica per shard).
- **Auto-scaling** — single-writer-per-shard makes HPA inappropriate
  for the producer; use vertical scaling (resources.limits) instead.
