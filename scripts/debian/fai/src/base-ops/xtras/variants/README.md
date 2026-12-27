# add workload scripts to a variant

make a separate config space per workload so the tested base stays unchanged. `fai-cd -c` copies the variant config and scripts into a new ISO using the same NFSROOT. it does not run the scripts or modify the existing ISO.

when you boot the variant ISO, FAI installs the target packages, then runs the `scripts/` for the active classes in class order before cleanup and reboot. `LAST` is the final class. put one or more executable scripts in `scripts/LAST/` with distinct two-digit prefixes from `90` up, so they run after the base's `50-misc`. they run in filename order during installation, not at first boot. `containerd/`, `container-host/`, and `kubeadm/` in this directory are complete examples. each has a `README.md`, and a `config/` with the files that go into the ISO.

the script runs in the booted installer, where `/etc` is the installer's `/etc`. the new system is mounted at `/target` and has not booted. use the following for changes that should land on the installed disk:

- `$ROOTCMD command ...` runs one command inside the target. leave `$ROOTCMD` unquoted because it includes the command and its arguments.
- `"$FAI_ROOT/etc/..."` addresses the target directly from the installer. redirects such as `>` use the current shell's filesystem, so use `"$FAI_ROOT"` for redirects outside a chrooted shell.
- `$ROOTCMD /bin/bash -s <<'EOF'` runs a block inside the target with one chroot. commands and redirects inside the block see the target as `/`. quoted `'EOF'` leaves variables inside the block for the target shell to expand.

## packages from existing repositories

use the variant's `package_config/` for packages from repositories already configured for FAI. for example, put `haproxy` under `PACKAGES install-norec` in `package_config/LAST`, then use `scripts/LAST/92-haproxy` to add a drop-in and enable the service for first boot without starting it in the installer.

```bash
#!/bin/bash
set -e

$ROOTCMD install -d -m 0755 /etc/systemd/system/haproxy.service.d

cat > "$FAI_ROOT/etc/systemd/system/haproxy.service.d/restart.conf" <<'EOF'
[Service]
RestartSec=5s
EOF

$ROOTCMD /bin/bash -s <<'EOF'
set -e
dpkg-query -W haproxy
systemctl --root=/ enable haproxy.service
EOF
```

## packages from an additional repository

keep repository setup and its packages together in the variant. the path is `live installer` -> `APT in /target` -> `signed workload repository`. installation needs working wired DHCP and DNS and access to the repository.

- save the publisher's public signing key as `files/etc/apt/keyrings/workload-archive-keyring.asc/LAST`. use an ASCII-armored key for `.asc` and check its fingerprint against the publisher's documented fingerprint.
- save the publisher's repository definition as `files/etc/apt/sources.list.d/workload.sources/LAST`. scope trust to that source with `Signed-By: /etc/apt/keyrings/workload-archive-keyring.asc` in the `.sources` file.
- install those files and the package from a late script, for example `scripts/LAST/93-workload-repo`. do not list the package in `package_config/` if its repository is only configured at this late step.

```bash
#!/bin/bash
set -e

fcopy -M /etc/apt/keyrings/workload-archive-keyring.asc
fcopy -M /etc/apt/sources.list.d/workload.sources
$ROOTCMD apt-get update --error-on=any
$ROOTCMD apt-get install -y --no-install-recommends '<WORKLOAD-PACKAGE (package from the added repository)>'
```

## copy a script without running it

save a script you want available after login as `files/usr/local/bin/workload-check/LAST` in the variant. `LAST` is the class used to select that file, not its installed name. put the copy command in a late installer script such as `scripts/LAST/96-copy-workload-check`. this installs `/usr/local/bin/workload-check` with root ownership and executable permissions without running it.

```bash
#!/bin/bash
set -e

fcopy -m root,root,0755 /usr/local/bin/workload-check
```

## build the variant

keep only the workload additions in the overlay, with paths relative to the FAI config space, as in `container-host/config/`. each overlay does one job, and one ISO can use several:

- container host: `containerd` and `container-host`
- kubernetes node: `containerd` and `kubeadm`
- both: all three

two overlays must not contain the same file, because the last one copied wins. for example, only one can have `package_config/LAST`. scripts under `scripts/LAST/` must be executable. on the factory, with the base config and its NFSROOT already prepared, use the same `build_dir` as the base build in `README.md`:

```bash
variants='<VARIANTS (absolute path to base-ops/xtras/variants on the factory)>'
overlays=(containerd container-host) # add or change these per ISO
mkdir -p "$build_dir/xtras"
variant=$(mktemp -d "$build_dir/xtras/container-host.XXXXXX")
sudo cp -aT /srv/fai/config "$variant"
for overlay in "${overlays[@]}"; do
    sudo cp -a --no-preserve=ownership "$variants/$overlay/config/." "$variant/"
done
sudo /usr/sbin/fai-cd -M -g /etc/fai/grub.cfg.personal -c "$variant" "$build_dir/debian-container-host.iso"
```

for a single loose script rather than an overlay, use the following in place of the overlay copy:

```bash
sudo install -m 0755 '<LATE-SCRIPT (path to the prepared bash script)>' "$variant/scripts/LAST/95-container-host"
```

check `scripts.log` and `status.log` for installer script results. boot the installed disk and check that the workload works and the copied script is present. checksum and test the variant separately.
