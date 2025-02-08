# Homelab
Most of this is delpoyed with ArgoCD.
Secrets are deployed with kubectl beforehand, because I use envsubst to replace variables in the yaml files.
```bash
source secrets.env
envsubst < secrets.yml | kubectl apply -f -
```
