# containerd overlay

containerd and runc from docker's apt repo (`containerd.io`), for container hosts and kubernetes nodes. the other overlays need this one, so nothing else installs containerd. the additions are in `config/`, and paths here are relative to it. build it with the steps in `xtras/variants/README.md`.

- the variables are at the top of `scripts/LAST/93-containerd`
- `/etc/containerd/config.toml` turns on the systemd cgroup driver. everything else is the containerd default
- ip forwarding is on

## update it

on a container host, it updates with everything else:

```bash
sudo apt-get update
sudo apt-get upgrade
```

running rootful containers stay up. on a kubernetes node the package is held, see `xtras/variants/kubeadm/README.md`.

if apt asks about `/etc/containerd/config.toml`, keep the installed version. docker's version turns kubernetes support off.
