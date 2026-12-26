# container host overlay

nerdctl, buildkit, and the cni plugins from the upstream nerdctl-full release. the additions are in `config/`, and paths here are relative to it. it needs the `containerd` overlay. build it with the steps in `xtras/variants/README.md`.

## choose rootful or both

set `INSTALL_MODE` at the top of `scripts/LAST/95-container-host` before building the ISO:

- `both`: rootful works right away, and each user can turn on rootless with the commands below
- `rootful`: only `sudo nerdctl`. the rootless packages and settings are left out

the nerdctl version is a variable at the top of `files/usr/local/bin/update-nerdctl.sh/LAST`.

## turn on rootless

log in over ssh as the user, not with `su` or `sudo -i`, and run these once:

```bash
sudo loginctl enable-linger "$USER" # keep containers running after logout and start them at boot
containerd-rootless-setuptool.sh install
CONTAINERD_NAMESPACE=default containerd-rootless-setuptool.sh install-buildkit-containerd
```

rootful and rootless keep separate images and containers.

## check it

```bash
sudo nerdctl run --rm hello-world
nerdctl run --rm hello-world
systemctl --user status containerd default-buildkit
```

## update nerdctl

```bash
sudo update-nerdctl.sh
```

containerd and runc are not touched, and running rootful containers stay up. if you use rootless, also restart it to run the new version:

```bash
systemctl --user restart containerd
```

this stops rootless containers. only those with a restart policy come back. do the same after apt updates `containerd.io`.

if the download failed during the install, the machine still boots with a login warning. run `sudo update-nerdctl.sh` to finish.

## rootless ports below 1024

these are blocked by default. to allow them for every user on the machine:

```bash
echo 'net.ipv4.ip_unprivileged_port_start = 0' | sudo tee /etc/sysctl.d/99-rootless-ports.conf
sudo sysctl --system
```

## on a kubernetes node

- nerdctl keeps its networks in `/etc/nerdctl/net.d`, so `/etc/cni/net.d` is left to the kubernetes cni
- nerdctl's default network is `10.4.0.0/24`. keep the pod and service ranges off it
- see the kubernetes containers with `sudo nerdctl -n k8s.io ps`
