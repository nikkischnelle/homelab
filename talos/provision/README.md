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
helm upgrade --install cilium cilium/cilium --version 1.18.5 --namespace kube-system \
    --set ipam.mode=kubernetes \
    --set securityContext.capabilities.ciliumAgent="{CHOWN,KILL,NET_ADMIN,NET_RAW,IPC_LOCK,SYS_ADMIN,SYS_RESOURCE,DAC_OVERRIDE,FOWNER,SETGID,SETUID}" \
    --set securityContext.capabilities.cleanCiliumState="{NET_ADMIN,SYS_ADMIN,SYS_RESOURCE}" \
    --set cgroup.autoMount.enabled=false \
    --set cgroup.hostRoot=/sys/fs/cgroup \
    --set gatewayAPI.enabled=true \
    --set gatewayAPI.enableAlpn=true \
    --set gatewayAPI.enableAppProtocol=true \
    --set k8sClientRateLimit.qps=30 \
    --set k8sClientRateLimit.burst=40 \
    --set kubeProxyReplacement=true \
    --set k8sServiceHost=10.20.20.150 \
    --set k8sServicePort=6443 \
    --set externalIPs.enabled=true \
    --set l2announcements.enabled=true \
    --set l2announcements.leaseDuration=3s \
    --set l2announcements.leaseRenewDeadline=1s \
    --set l2announcements.leaseRetryPeriod=200ms \
    --set routingMode=tunnel \
    --set devices="eth+ thunderbolt+" \
    --set hubble.enabled=true \
    --set hubble.relay.enabled=true \
    --set hubble.ui.enabled=true
```


```bash
helm upgrade --install traefik traefik/traefik --version 38.0.1 --namespace traefik --create-namespace --values 00-basics/traefik-values.yaml

```
