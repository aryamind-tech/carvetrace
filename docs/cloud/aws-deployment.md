# AWS deployment guide

Deploy a CarveTrace producer on AWS. Two recommended deployment models —
**ECS Fargate** (simpler) and **EKS** (more control). Both share the
same approach to storage, secrets, observability, and backup.

## Quick decision

| Pick | When |
|---|---|
| **ECS Fargate** | Lower ops overhead. Multiple-task scheduling, no node management. Best when CarveTrace is one of many containerised services. |
| **EKS** | You already run Kubernetes elsewhere. StatefulSet semantics give clean ordinality + PVC binding. Better for stateful producers needing strict single-writer-per-shard. |

The rest of this guide assumes EKS for stateful producers; ECS Fargate
notes are inlined.

## Container image

Use the Dockerfile pattern from `carvetrace-samples/sample-ai-inference/Dockerfile`
or `carvetrace-cli/Dockerfile`. Build:

```bash
docker build -t <registry>/carvetrace-producer:0.1.0 \
  -f carvetrace-samples/sample-ai-inference/Dockerfile \
  carvetrace-samples/sample-ai-inference
docker push <registry>/carvetrace-producer:0.1.0
```

Registry can be ECR (`<aws-acct>.dkr.ecr.<region>.amazonaws.com/...`).

## Storage — EBS

For EKS, use the **EBS CSI driver** with a `gp3` `StorageClass`:

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: carvetrace-ebs-gp3
provisioner: ebs.csi.aws.com
parameters:
  type: gp3
  iops: "3000"          # gp3 defaults; bump for write-heavy producers
  throughput: "125"     # MiB/s default; bump for high event rates
  encrypted: "true"
  kmsKeyId: "alias/aws/ebs"
volumeBindingMode: WaitForFirstConsumer
reclaimPolicy: Retain   # do NOT delete on PVC removal
```

`reclaimPolicy: Retain` is intentional — the EBS volume survives
StatefulSet deletion so a fresh pod can pick up where the previous one
left off.

For ECS Fargate, attach **EFS** for shared storage or use the new EBS
volumes for ECS feature (available 2023+) for block storage with stricter
fsync.

## Secrets — AWS Secrets Manager

Store the producer signing key as a Secrets Manager secret:

```bash
aws secretsmanager create-secret \
  --name carvetrace/producer-key-prod \
  --secret-string file://producer-key.pem
```

In EKS, use the **AWS Secrets and Configuration Provider** (ASCP) CSI
driver to mount the secret as a file under `/etc/carvetrace/keys/`. The
pod's IRSA role (IAM Roles for Service Accounts) grants
`secretsmanager:GetSecretValue` on the specific secret ARN.

Minimum IAM policy attached to the pod's IRSA role:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["secretsmanager:GetSecretValue"],
      "Resource": "arn:aws:secretsmanager:<region>:<account>:secret:carvetrace/producer-key-prod-*"
    }
  ]
}
```

For ECS Fargate, reference the secret directly in the task definition's
`secrets` block; ECS handles the fetching.

## Observability — CloudWatch + AMP

Two recommended paths for metrics:

1. **AWS Managed Prometheus (AMP)** — scrapes `/actuator/prometheus`
   via the AMP collector or a self-managed Prometheus running on the
   cluster. AMP backs the same PromQL the Grafana dashboard uses.
2. **CloudWatch Container Insights** — bypasses Prometheus and uses the
   built-in CloudWatch agent. Less granular but cheaper for low-volume
   deployments.

For logs, set `CARVETRACE_LOG_FORMAT=json` so the container emits
structured JSON; CloudWatch Logs automatically picks up stdout.

Grafana for AMP: AWS Managed Grafana with the AMP data source plugged in.
Import `carvetrace-dashboard.json` directly.

## Backup — EBS snapshots

EBS supports automated snapshotting via **AWS Backup** or **Data
Lifecycle Manager**. Recommended policy: hourly snapshots, 30-day retention.

For point-in-time recovery, the snapshot frequency must be greater
than the maximum acceptable data loss window. CarveTrace SDK fsyncs the
chain on every TSA anchor (default hourly), so an hourly snapshot
window aligns naturally.

## Networking — security groups + NACLs

The producer pod needs:

- **Outbound 443** to public TSA endpoints (Sectigo, DigiCert) — or to
  the customer's private TSA proxy.
- **Outbound to the downstream sink** (Kafka, S3, etc.) — if the outbox
  is enabled.
- **No inbound** unless the producer is also an HTTP service.

Recommended: place producer pods in a private subnet with a NAT gateway
or VPC endpoint for the outbound. Verifier-only pods (running
`carvetrace-cli verify`) can run with no internet access at all.

## Provisioning checklist

- [ ] ECR repository for the producer image
- [ ] EBS CSI driver installed on the EKS cluster (or EFS access point
      for ECS Fargate)
- [ ] StorageClass `carvetrace-ebs-gp3` (or equivalent)
- [ ] Secrets Manager secret with the producer signing key
- [ ] IRSA role bound to a ServiceAccount, with `secretsmanager:GetSecretValue`
- [ ] AMP workspace + Grafana dashboard imported
- [ ] CloudWatch Logs log group with retention policy
- [ ] AWS Backup plan for the producer EBS volumes
- [ ] Security group: outbound 443 only

## Helm install

```bash
helm install carvetrace-prod ./deploy/helm/carvetrace \
  --namespace carvetrace --create-namespace \
  --set image.repository=<aws-acct>.dkr.ecr.<region>.amazonaws.com/carvetrace-producer \
  --set image.tag=0.1.0 \
  --set persistence.storageClass=carvetrace-ebs-gp3 \
  --set serviceAccount.annotations."eks\.amazonaws\.com/role-arn"=arn:aws:iam::<acct>:role/carvetrace-producer-role \
  --set secret.csi.enabled=true
```

See `deploy/helm/carvetrace/values.yaml` for the full surface.

## Authentication and RBAC (v0.2.3)

Two AWS-native paths to put SSO in front of the embedded web UI :

1. **ALB + Cognito User Pool**. Attach a Cognito User Pool to the ALB
   listener (`actions[0].type = authenticate-cognito`). The ALB forwards
   `X-Amzn-Oidc-Identity` + `X-Amzn-Oidc-Data` headers ; for the
   v0.2.3 contract, run an `oauth2-proxy` sidecar that translates these
   into the canonical `X-Auth-Request-*` headers, OR use
   `--rbac-header-source=custom` + the AWS header names.

2. **ALB + IAM Identity Center via SAML**. Same shape, but SAML-backed.
   The user-pool path is simpler if you don't already have a SAML IdP.

For EKS clusters, follow the Kubernetes pattern in
[`kubernetes-deployment.md`](kubernetes-deployment.md#authentication-and-rbac-v023)
with `oauth2-proxy` as a sidecar.

Full IdP setup + role/group mapping live in
[`../auth-deployment-guide.md`](../auth-deployment-guide.md).
