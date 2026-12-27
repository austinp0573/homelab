# provision users, groups, and ssh keys

paths in this file are relative to `srv/fai/config/`. after changing account or key provisioning, rebuild the ISO with the existing NFSROOT. these changes apply at install time, not to machines already installed.

## change the base sudo user

edit `username` in `class/PERSONAL.var` to change which account the base provisions. `scripts/PERSONAL/10-users` creates that one account with a home directory and adds it to `sudo`. set its `USERPW` password hash only in the private factory config, not in Git. editing `username` changes the base account selection, it does not add a second user.

## add another user and groups

add an executable script such as `scripts/LAST/97-extra-user` in the base or a variant. for an account that should only exist on selected installs, put the script under `scripts/<ACCOUNT-CLASS (class active only on those installs)>/` instead and enable that class. this example adds a key-only account without sudo and assumes the matching public key file described below is present.

```bash
#!/bin/bash
set -e

account='<ACCOUNT (new unix login name)>'
homedir="/home/$account"

if ! $ROOTCMD getent passwd "$account" >/dev/null; then
    $ROOTCMD useradd --create-home --user-group --home-dir "$homedir" --shell /bin/bash "$account"
fi

$ROOTCMD install -d -m 0700 -o "$account" -g "$account" "$homedir/.ssh"
fcopy -m root,root,0600 "$homedir/.ssh/authorized_keys"
$ROOTCMD chown "$account:$account" "$homedir/.ssh/authorized_keys"
```

add supplementary groups after the account exists. put these lines in the same installer script, or in a late script for the existing base user with `account` set to that username. omit `groupadd` for a group that an installed package already creates. `--append` preserves existing memberships. add `sudo` only if the user needs administrative access. the default sudo policy also requires a usable password.

```bash
group='<GROUP (supplementary group name)>'
$ROOTCMD groupadd --force "$group"
$ROOTCMD usermod --append --groups "$group" "$account"
```

## add global or scoped ssh keys

use public keys only, one per line, in the file for the intended account. global means all installs in that config space, not all accounts on those machines.

- base sudo user, global: add keys to `files/user-ssh-key/PERSONAL`. the current user script always reads this exact file. another class-named file in this directory will not scope its keys.
- root, global: add keys to `files/root-ssh-key/PERSONAL`.
- root, scoped: put the complete key list in `files/root-ssh-key/<KEY-CLASS (active host or workload class)>` and make that class higher priority than `PERSONAL`. the root script takes the last matching class, not a merge. include any global root keys in the scoped file if they should keep working on those installs.
- additional user: for the example above, put the global fallback in `files/home/<ACCOUNT (new unix login name)>/.ssh/authorized_keys/DEFAULT`. put a complete override in the same directory named for the higher-priority class, such as `files/home/<ACCOUNT (new unix login name)>/.ssh/authorized_keys/<KEY-CLASS (active host or workload class)>`. `fcopy` selects one matching file. if the account is scoped and has no `DEFAULT` file, include a key file for the class that runs its account script.
- base sudo user, scoped: use the same class-aware `fcopy` pattern after `scripts/PERSONAL/10-users` has run. gate the copy with `ifclass` so other installs keep their regular keys. copy to that user's existing `authorized_keys`, with mode `0600` and the user's ownership. this replaces the list installed by `PERSONAL`, so include every key the scoped install should accept.

for a key that should only authenticate from a particular client network, prefix its line with `from="<SOURCE-CIDR (allowed client subnet)>"`. that OpenSSH restriction is separate from choosing which installs receive the key. after boot, check the user's memberships with `id` and verify SSH login with the matching key.
