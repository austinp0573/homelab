# kubeadm overlay

a node that is ready for `kubeadm init` or `kubeadm join`. the additions are in `config/`, and paths here are relative to it. it needs the `containerd` overlay. build it with the steps in `xtras/variants/README.md`.

- the variables are at the top of `scripts/LAST/97-kubeadm`. `KUBERNETES_VERSION` sets both the packages and the apt repo
- installs `kubeadm`, `kubelet`, `kubectl`, and the packages longhorn needs. set `INSTALL_LONGHORN_PACKAGES=no` to leave the longhorn ones out
- the same ISO works for control plane and worker nodes
- no cluster secrets are in the ISO. running `kubeadm` and installing the cni are up to you
- `kubelet` restarts every few seconds until the node is in a cluster. that is normal

## check it

```bash
sudo kubeadm init phase preflight
sudo crictl info
apt-mark showhold
```

`crictl info` says the network is not ready until a cni is installed.

## updates

`containerd.io`, `kubeadm`, `kubelet`, and `kubectl` are held, so `apt-get upgrade` skips them. update kubernetes and containerd separately, so a problem has one cause.

for kubernetes, follow your kubeadm upgrade steps. for containerd, do one drained node at a time:

```bash
sudo apt-get update
sudo apt-mark unhold containerd.io
sudo apt-get install --only-upgrade containerd.io
sudo apt-mark hold containerd.io
```

then check that the node is `Ready` and uncordon it.
