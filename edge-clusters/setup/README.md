# Edge cluster setup

1. Set up VPS
2. Create user with passwordless sudo access
3. apply k0sctl.yaml
4. merge kubeconfig
5. `kubectl --context $CLUSTER apply -f ./argocd-token`
6. get serviceaccount secret contents into `homelab/talos/infra/external-clusters/$CLUSTER/argocd-serviceaccount-secret.yaml`
7. seal the secret
