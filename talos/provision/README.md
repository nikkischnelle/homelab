# Talos setup

Image schematic ID: `ab8c9b20fed86ce7b716e87a3c5dc18175c132a736967fe3ad7f4dd981363540`

```yaml
customization:
    extraKernelArgs:
        - intel_iommu=on
        - iommu=pt
        - net.ifnames=0
    systemExtensions:
        officialExtensions:
            - siderolabs/i915
            - siderolabs/intel-ucode
            - siderolabs/realtek-firmware
            - siderolabs/thunderbolt
            - siderolabs/util-linux-tools
```


```bash
IMAGE_SCHEMATIC_ID=ab8c9b20fed86ce7b716e87a3c5dc18175c132a736967fe3ad7f4dd981363540
TALOS_VERSION=v1.12.2
CLUSTER_NAME=homelab
CLUSTER_ENDPOINT=https://10.20.20.100:6443

talosctl gen config $CLUSTER_NAME $CLUSTER_ENDPOINT --with-secrets secrets.yaml --install-image=factory.talos.dev/metal-installer-secureboot/$IMAGE_SCHEMATIC_ID:$TALOS_VERSION --config-patch @general-patch.yaml
```


Following https://docs.siderolabs.com/kubernetes-guides/cni/deploying-cilium#installation-using-helm I installed cilium during installation manually.

```bash
helm upgrade --install cilium cilium/cilium --namespace kube-system --values 00-basics/cilium-values.yaml
```


```bash
helm upgrade --install traefik traefik/traefik --namespace traefik --create-namespace --values 00-basics/traefik-values.yaml --set="metrics.prometheus.serviceMonitor.enabled=false"
```

```bash
helm upgrade --install argoc-cd argo/argo-cd --namespace argocd --create-namespace --values 00-basics/argocd-values.yaml
```
