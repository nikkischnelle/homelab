# Talos setup

Image schematic ID: `afc0cb54c112e68723defad26fead674d23755408b8da431563275028c8a6ee6`

```yaml
customization:
    extraKernelArgs:
        - intel_iommu=on
        - iommu=pt
    systemExtensions:
        officialExtensions:
            - siderolabs/i915
            - siderolabs/intel-ucode
            - siderolabs/realtek-firmware
            - siderolabs/thunderbolt
            - siderolabs/util-linux-tools
```

Following https://docs.siderolabs.com/kubernetes-guides/cni/deploying-cilium#installation-using-helm I installed cilium during installation manually.

```bash
helm upgrade --install cilium cilium/cilium --namespace kube-system --values 00-basics/cilium-values.yaml
```


```bash
helm upgrade --install traefik traefik/traefik --namespace traefik --create-namespace --values 00-basics/traefik-values.yaml

```
