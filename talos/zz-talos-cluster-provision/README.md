# Talos setup

Image schematic ID: `93539058746892a4e0cd9c49bd03cf4b7c1f605ba577ee2eca1c7d4ebe8b8a2d`

```yaml
customization:
    extraKernelArgs:
        - intel_iommu=on
        - iommu=pt
        - net.ifnames=0
    systemExtensions:
        officialExtensions:
            - siderolabs/gvisor
            - siderolabs/i915
            - siderolabs/intel-ucode
            - siderolabs/kata-containers
            - siderolabs/realtek-firmware
            - siderolabs/thunderbolt
            - siderolabs/util-linux-tools
```


```bash
IMAGE_SCHEMATIC_ID=93539058746892a4e0cd9c49bd03cf4b7c1f605ba577ee2eca1c7d4ebe8b8a2d
TALOS_VERSION=v1.12.2
CLUSTER_NAME=homelab
CLUSTER_ENDPOINT=https://10.20.20.100:6443

talosctl gen config $CLUSTER_NAME $CLUSTER_ENDPOINT --with-secrets secrets.yaml --install-image=factory.talos.dev/metal-installer-secureboot/$IMAGE_SCHEMATIC_ID:$TALOS_VERSION --config-patch @general-patch.yaml
```


Following https://docs.siderolabs.com/kubernetes-guides/cni/deploying-cilium#installation-using-helm I installed cilium during installation manually.

```bash
helm upgrade --install cilium cilium/cilium --namespace kube-system --values talos/infra/cilium/values.yaml
```


```bash
helm upgrade --install traefik traefik/traefik --namespace traefik --create-namespace --values talos/infra/traefik/values.yaml --set="metrics.prometheus.serviceMonitor.enabled=false"
```

```bash
helm upgrade --install argoc-cd argo/argo-cd --namespace argocd --create-namespace --values talos/infra/argocd/values.yaml
```
