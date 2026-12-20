# tailscale sidecar compose base

simple tailscale compose base

## resource use

```bash
# Workstation host w/active connections & traffic
CONTAINER ID   NAME           CPU %     MEM USAGE / LIMIT     MEM %     NET I/O           BLOCK I/O     PIDS
6303dd683466   tailscale      1.96%     39.24MiB / 62.47GiB   0.06%     6.31GB / 1.55GB   0B / 49.2kB   39
# Pi5 Serving Frigate
CONTAINER ID   NAME        CPU %     MEM USAGE / LIMIT     MEM %     NET I/O           BLOCK I/O         PIDS
02bd54b3e358   tailscale   4.20%     36.36MiB / 7.873GiB   0.45%     31GB / 55.4GB     2.01MB / 53.2kB   21
```

## deploy

1. copy directory to the host
2. `cp .env.example .env` and edit
3. `cp secrets/authkey.txt.example secrets/authkey.txt`

auth key: file wins over `TS_AUTHKEY` in `.env`. reusable tagged preauth keys are what to use for sidecars so recreating the container is not painful.


## networking

default is kernel TUN (`TS_USERSPACE=false`) with `privileged: true`. set `TS_USERSPACE=true` if you want userspace instead.

sample nginx is published on the host at `HOST_PORT` (8080 by default) because its ports live on the shared netns with the tailscale service. for tailnet-only, delete the `ports:` block under `tailscale` in `compose.yml`.

- **NOTE** - Run the following to properly configure kernel runtime.

```bash
# Enable IPv4 & IPv6 forwarding on the host
sudo tee /etc/sysctl.d/99-tailscale-net.conf << 'EOF'
net.ipv4.ip_forward = 1
net.ipv6.conf.all.forwarding = 1
EOF
sudo sysctl --system
sudo sysctl -n net.ipv6.conf.all.forwarding
sudo sysctl -n net.ipv4.ip_forward
# should print \n 1 \n 1
```

## state

bind mount `./ts-state` -> `/var/lib/tailscale`. keeps node identity across restarts. `TS_AUTH_ONCE=true` so it does not force login every start.

## env notes

Summary of Flags in the Suffix:
?ephemeral=false: Forces the node registered via OAuth to be persistent (non-ephemeral).
?preauthorized=true: Automatically approves the node without needing manual click-to-approve in the admin console.

## oath permissions

- MUST HAVE:

1. **Devices -> Core:** `Write`
2. **Keys -> Auth Keys:** `Write`
3. **Tags:** Select your tag (`tag:...`) under the OAuth

**NOTE**: for `headscale use`:

```sh
headscale preauthkeys create --user <user> --reusable --tags tag:container
```

set `HEADSCALE_URL` to the public headscale url. leave it empty for Tailscale SaaS.


&nbsp;

**466f724a616e6574**
