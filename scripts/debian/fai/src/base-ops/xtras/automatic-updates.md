# automatic updates

every install gets debian security fixes automatically. everything else waits for you.

- once a day, around 06:00 to 07:00 local time. if the machine was off, it runs after the next boot.
- only packages from the debian security repo. regular debian updates, backports, docker, and kubernetes packages are never touched.
- held packages are skipped.
- it never reboots. a new kernel is installed next to the running one and is used after the next reboot.
- if you edited a package's config file and the update changes that file too, the package is skipped and your file stays.

a service can still restart when its own package gets a fix.

## what you still do by hand

install the regular updates now and then, and reboot for a new kernel:

```bash
sudo apt-get update
sudo apt-get upgrade
sudo reboot
```

on a kubernetes node, drain it first.

## check it

```bash
systemctl list-timers 'apt-daily*'
sudo unattended-upgrade --dry-run --debug
sudo less /var/log/unattended-upgrades/unattended-upgrades.log
```

the log shows what was installed and what was skipped.

## change it

the settings are in `srv/fai/config/files/etc/apt/apt.conf.d/52unattended-upgrades-local/AUTOUPDATES`. debian's own `50unattended-upgrades` stays as shipped and lists every option. on an installed machine, edit `/etc/apt/apt.conf.d/52unattended-upgrades-local`.

to never update a package automatically, add this. it matches the start of the name, so `linux-image` covers every kernel:

```text
Unattended-Upgrade::Package-Blacklist {
    "linux-image";
};
```

to leave automatic updates out of the ISO, remove `AUTOUPDATES` from `class/50-host-classes` and rebuild the ISO. to turn them off on an installed machine:

```bash
sudo systemctl disable --now apt-daily-upgrade.timer
```
