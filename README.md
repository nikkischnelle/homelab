# Homelab
Most of this is delpoyed with ArgoCD.
Secrets are deployed with kubectl beforehand, because I use envsubst to replace variables in the yaml files.
```bash
envsubst < secrets.yaml | kubectl apply -f -
```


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
DIR=kubernetes/manual/argocd_ingress
export CA_CERT=$(cat ca.crt | base64 -w0)
export CA_KEY=$(cat ca.key | base64 -w0)
envsubst < $DIR/ca-secret.yml | kubectl apply -f -
kubectl apply -f $DIR/clusterissuer.yml
kubectl apply -f $DIR/middleware.yml
kubectl apply -f $DIR/argocd_certificate.yml
kubectl apply -f $DIR/argocd_ingress.yml
```
