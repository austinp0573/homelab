# base fai iso

builds an ISO that installs a minimal Debian system without any input. workload variants build on this config.

more docs

- `xtras/variants/README.md`: add workload packages and scripts
- `xtras/variants/containerd/README.md`: containerd for container hosts and kubernetes nodes
- `xtras/variants/container-host/README.md`: nerdctl, rootful only or with rootless
- `xtras/variants/kubeadm/README.md`: a node ready for `kubeadm init` or `kubeadm join`
- `xtras/users-and-keys.md`: change users, groups, and ssh keys
- `xtras/shell.md`: change aliases, the prompt, the welcome message, and other shell settings
- `xtras/automatic-updates.md`: what gets updated automatically, and how to change it
- `xtras/disk-selection.md`: change which disk gets erased

## factory inputs

- keep `/srv/fai/config` as the target config space. preserve executable modes, especially for class scripts and hooks.
- keep `/etc/fai/fai.conf`, `/etc/fai/nfsroot.conf`, `/etc/fai/NFSROOT`, `/etc/fai/grub.cfg.personal`, and `/etc/fai/apt/` as factory inputs. the APT directory includes the override loaded before NFSROOT package acquisition.
- use the signed Debian and upstream FAI repositories on the build host. `/etc/fai/apt/` configures the installer, not the build host.
- leave generated NFSROOTs, TFTP output, ISO files, logs, backups, and package-manager `.dpkg-dist` files out of the config commit.

## export to git

the public SSH key for root and the sudo user and the disposable `changeme` hashes are git inputs. keep private keys and real password hashes out of Git.

on the factory, pack the config under `/tmp`. `tar -C /` keeps `etc/fai/` and `srv/fai/config/` relative in the archive and preserves executable modes.

```bash
export_dir=$(mktemp -d /tmp/fai-export.XXXXXX)
archive="$export_dir/fai-factory-config.tar.gz"

sudo tar -C / -czf - \
    etc/fai/fai.conf \
    etc/fai/nfsroot.conf \
    etc/fai/NFSROOT \
    etc/fai/grub.cfg.personal \
    etc/fai/apt \
    srv/fai/config \
    > "$archive"

tar -tzf "$archive"
printf '%s\n' "$archive"
```

on the workstation, copy the archive into the repo and extract it without overwriting existing files.

```bash
cd '<WORKSTATION-REPO (absolute path to the repo root)>'
scp '<FACTORY-SSH (ssh host alias)>:<ARCHIVE-PATH (absolute path printed on the factory)>' .
tar --keep-old-files -xzf fai-factory-config.tar.gz
git add -- etc/fai srv/fai/config
git --no-pager diff --cached --stat -- etc/fai srv/fai/config
```

commit the config, not the tarball. Git tracks the executable bit, not ownership or full UNIX modes.

## recreate the factory

steps

- upstream FAI repo setup with `extrepo` and build tool installation
- factory config restore and local credential setup
- NFSROOT and ISO build
- checksum verification and VM test

requirements

- fresh Debian `trixie` amd64 system with sudo access
- working DNS and internet access
- signed Debian APT sources on the build host (`etc/fai/apt/` for the installer only)
- factory config checkout

### 1. enable the upstream FAI repo and install build tools

```bash
sudo apt-get update
sudo apt-get install ca-certificates extrepo
sudo extrepo enable fai
sudo apt-get update
apt-cache policy fai-server
```

check that the FAI candidate is from the upstream repo, then install the build tools:

```bash
sudo apt-get install --no-install-recommends fai-server fai-client fai-doc debootstrap debian-archive-keyring xorriso squashfs-tools dosfstools mtools grub-common
dpkg-query -W fai-server fai-client fai-doc debootstrap debian-archive-keyring
```

### 2. restore the factory config and set local credentials

these commands overlay the package defaults without removing existing files. on a reused factory, start with an empty `/srv/fai/config` so files deleted from the repo are not carried forward. preserve the old NFSROOT after confirming it is not in use.

```bash
cd '<FACTORY-CHECKOUT (absolute path to the repo root on the factory)>'
sudo install -d -m 0755 /srv/fai/config
sudo cp -a --no-preserve=ownership etc/fai/. /etc/fai/
sudo cp -a --no-preserve=ownership srv/fai/config/. /srv/fai/config/
```

for deployment, replace the `changeme` defaults in `FAI_ROOTPW` and `USERPW` with `sudo -e` on the factory copies. leave factory `LOGUSER` unset so FAI does not copy that account's SSH keys into the NFSROOT.

### 3. build the NFSROOT and ISO

build the installer filesystem at `/srv/fai/nfsroot` from `/etc/fai/`. `fai-cd` embeds the target config later. keep build paths free of spaces.

```bash
build_dir=$(mktemp -d "$HOME/fai-build.XXXXXX")
sudo /usr/sbin/fai-make-nfsroot -v -N # include the nonfree installer packages such as firmware
```

stop if `fai-make-nfsroot` fails. after a successful build, confirm that the local APT override replaced FAI's permissive defaults:

```bash
sudo chroot /srv/fai/nfsroot apt-config dump | grep -E '^(APT::Get::AllowUnauthenticated|Acquire::Allow(Insecure|Weak|DowngradeToInsecure)Repositories|Acquire::Check-Valid-Until) '
```

expect all five settings: `Check-Valid-Until` must be `true` and the four `Allow...` settings must be `false`.

package the NFSROOT, target config, and GRUB menu into a bootable ISO without an offline mirror. give your user ownership of the finished ISO.

```bash
cd "$build_dir"
iso=debian-13-amd64.iso
sudo /usr/sbin/fai-cd -M -g /etc/fai/grub.cfg.personal "$build_dir/$iso" # omit the offline mirror
sudo chown "$(id -u):$(id -g)" "$iso"
```

rebuild the NFSROOT after changing its packages, bootstrap, installer root password, or installer APT policy. rebuild only the ISO after changing the target config or GRUB menu.

### 4. verify the checksum and test in VMs

```bash
xorriso -indev "$iso" -report_el_torito plain -report_system_area plain
sha256sum "$iso" > "$iso.sha256"
sha256sum -c "$iso.sha256"
```

- the default menu entry starts after five seconds and erases a disk without asking. read `which disk gets erased` below before booting it on a real machine.
- the ISO has no offline package mirror. the installer needs wired DHCP, DNS, and access to the signed Debian repositories. the path is `installer` -> `DHCP network and DNS` -> `Debian APT repositories`.
- the install entry reboots automatically. before starting an install, boot the ISO or Ventoy as a one-time boot and put the target disk first in the normal boot order. installing GRUB makes the disk bootable and can register a UEFI boot entry, but does not guarantee it boots first. if the ISO boots again, it erases and reinstalls the disk.

### toggle the end-of-install reboot

in the install entry of `etc/fai/grub.cfg.personal`, set `FAI_FLAGS` to one of:

- `FAI_FLAGS="verbose,reboot"` to reboot automatically after FAI finishes. this is the default.
- `FAI_FLAGS="verbose"` to wait for Enter before unmounting and rebooting. leave the media connected at the prompt.

for one boot, press `e` on the GRUB install entry, edit `FAI_FLAGS` on the `linux` line, and press `Ctrl+X` to boot. to change the default, update the factory copy at `/etc/fai/grub.cfg.personal` and rebuild the ISO with `fai-cd` using the existing NFSROOT. the rescue entry is unchanged.

## which disk gets erased

- the installer never uses the Ventoy or USB disk. it also skips removable, read-only, and mounted disks.
- it erases the largest disk that is left. if a data disk is larger than the system disk, the data disk is the one erased, so disconnect it first.
- to look before installing, boot `Rescue system (no installation)`, press `Alt+F2` for a shell once it asks for `<RETURN>`, and run `lsblk -o NAME,SIZE,TRAN,RM,LABEL,MOUNTPOINT`. nothing is erased from that entry.
- the logic is in `srv/fai/config/hooks/partition.DEFAULT.sh`. `xtras/disk-selection.md` has small edits for common changes.

## after the install

### check for errors

if a package or script fails, the install carries on and reboots anyway. you get a warning at every login that points here:

```bash
sudo less /var/log/fai/localhost/last/error.log
```

`localhost` in that path is a link to the machine's own log directory, so it works for any hostname. `scripts.log`, `software.log`, and `status.log` are in the same place. clear the warning once it is dealt with:

```bash
sudo truncate -s 0 /etc/motd
```

notes

- `error.log` can list harmless messages. the login warning only appears for real package or script failures.
- if the kernel, bootloader, network, or ssh packages failed, the machine may not boot or be reachable. use the rescue entry or reinstall.

### hostname

the normal path is a DHCP reservation with a hostname, made before the install. a machine that comes up as `localhost` did not get one. add the reservation, then set the name on the machine:

```bash
sudo hostnamectl set-hostname '<HOSTNAME (unique short name)>'
```

use `sudo nmtui` if it needs a static ip. to set the name for one install without a reservation, press `e` on the GRUB install entry and append `hostname=<HOSTNAME (unique short name)>` to the `linux` line.

### toggle ssh password login

ssh is key-only by default. console login with the password always works.

- for one install, press `e` on the GRUB install entry and append `ADDCLASSES=SSH_PASSWORD` to the `linux` line.
- for a test ISO, add it to the `linux` line in `/etc/fai/grub.cfg.personal` and rebuild the ISO.
- on a running system, change `no` to `yes` in `/etc/ssh/sshd_config.d/10-password-login.conf`, then reload ssh:

```bash
sudo systemctl reload ssh
```

## choose target packages

FAI determines the active classes before installing packages. it combines the files in `/srv/fai/config/package_config/` whose names match those classes. for example, `PERSONAL` activates `package_config/PERSONAL`. a file does nothing just because it exists, and adding a class does not replace the base lists.

`PACKAGES install-norec` starts a block that installs the listed packages and their required dependencies without recommends. a class after the action makes that block conditional too. for example, `PACKAGES install-norec GRUB_EFI` inside `package_config/DEBIAN` requires both `DEBIAN` and `GRUB_EFI` to be active.

### what the base selects

- all installs: `package_config/DEBIAN` has the core system and common admin tools. `package_config/PERSONAL` has personal tools, including `yq-go` from `trixie-backports`.
- VM installs: `package_config/VM` adds `qemu-guest-agent`. bare-metal installs: `package_config/BAREMETAL` adds hardware tools, firmware, and CPU microcode. its wifi block is commented out. `class/50-host-classes` sets the common and hardware classes. for a VM with hardware passthrough, add only the firmware it needs to that variant.
- bootloader: `class/60-misc` assigns `GRUB_PC` or `GRUB_EFI`, selecting the corresponding block in `package_config/DEBIAN`.
- automatic security updates: `AUTOUPDATES` is on for every install, set in `class/50-host-classes`.
- optional: `MEMTEST`, `LVM`, and `LUKS` select blocks in `package_config/DEBIAN` and are not active by default.

### change the selection

- edit an active list to change every install that uses it. for example, add or remove a package in `package_config/PERSONAL` to change your common tools.
- create a file named for a new class to make an opt-in list. for example, put this in `package_config/CONTAINER_HOST` and activate `CONTAINER_HOST` only for that workload:

```text
PACKAGES install-norec
containerd
```

- for one install, press `e` on the GRUB install entry and append `ADDCLASSES=MEMTEST` to the `linux` line. press `Ctrl+X` to boot. this works with lists already embedded in the ISO and does not change it.
- for a repeatable menu choice, copy the install entry in `/etc/fai/grub.cfg.personal`, give it a distinct title and `--id`, and append the desired `ADDCLASSES=` argument to its `linux` line.
- for automatic selection, edit `class/50-host-classes` or add an executable numbered class script that prints class names. for example, put this in `class/55-memtest` to enable `MEMTEST` only on bare metal:

```bash
#!/bin/bash

if ifclass BAREMETAL; then
    echo MEMTEST
fi
```

rebuild only the ISO after changing a target package list, class script, or GRUB entry. `/etc/fai/NFSROOT` is a separate package list for the installer itself. after an install, `/var/lib/fai/FAI_CLASSES` on the installed system shows the selected classes.

notes

- a class can select more than packages. `LVM` also selects a disk layout. if intentionally switching layouts, define `LVM` before `class/85-efi-classes` runs so it can select `LVM_EFI` on UEFI. GRUB's `ADDCLASSES` is applied after those class scripts.
- `LUKS` adds encryption tooling. it does not encrypt the disk without a corresponding disk layout.
