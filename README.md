# Homelab
Most of this is delpoyed with ArgoCD.

## Installation
### Installing Cert-Manager
```bash
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.17.0/cert-manager.yaml
```

### Install ArgoCD
```bash
kubectl create namespace argocd
kubectl apply -k kubernetes/manual/argocd/installation
```

#### Traefik Setup for ArgoCD
```bash
export CA_CERT=$(cat ca.crt | base64 -w0)
export CA_KEY=$(cat ca.key | base64 -w0)
envsubst < ca-secret.yml | kubectl apply -f -

kubectl apply -f kubernetes/misc/argocd/ingress.yml
```

### Installing Bitnami Sealed Secrets
```bash
kubectl apply -f kubernetes/misc/sealed-secrets/helm.yaml
```

#### Restoring previous keys
```bash
kubectl apply -f main.key
kubectl delete pod -n kube-system -l name=sealed-secrets-controller
```
