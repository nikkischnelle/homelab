# Homelab

## Talos Cluster

Kubernetes Cluster deployed through Talos Linux on three Minisforum MS-01s.

- GitOps with ArgoCD
- External secrets using Bitwardens new Secrets Manager
- Monitoring with Prometheus, Loki, Grafana Alloy and Grafana
- Cilium CNI with BGP LoadBalancing
- Gateway API with Cilium Gateway
- Databases through Zalando's Postgres-Operator and MariaDB Operator
- kube-apiserver Authentication via Authentik OIDC
- (Mostly) following security best practices in workload configurations.
  - PSAs and Kyverno for validation and mutation
- Storage via Linstor through Piraeus-Operator

## Installation

### Installing Cert-Manager

```bash
helm install cert-manager cert-manager/cert-manager \
    --namespace cert-manager --create-namespace \
    --values talos/infra/cert-manager/values.yaml
```

### Install ArgoCD

```bash
helm install argocd argo/argo-cd \
    --namespace argocd --create-namespace \
    --values talos/infra/argocd/values.yaml
```

### Adding secret for bitwarden external secrets

Set var to Bitwarden MachineAccount token

```bash
BITWARDEN_SM_TOKEN=...
```

```bash
kubectl create secret generic bitwarden-access-token \
    --from-literal=token=$BITWARDEN_SM_TOKEN \
    --namespace external-secrets
```
