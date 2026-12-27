# aliases and login shell settings

every install gets the files in `srv/fai/config/files/etc/profile.d/`. they apply to all users, including root, at login.

- `10-alias.sh`: aliases
- `30-welcome.sh`: the welcome message, and the warning if the install had errors

each one is a directory, and the file inside it is named for the class that gets it. `PERSONAL` means every install.

## add an alias

add a line to `files/etc/profile.d/10-alias.sh/PERSONAL`:

```bash
alias k=kubectl
```

## add something else

for functions, variables, or anything else, make a new file. `scripts/PERSONAL/20-shell` copies everything in the directory, so no script needs to change. for example, `files/etc/profile.d/20-editor.sh/PERSONAL`:

```bash
export EDITOR=vim
```

the name must end in `.sh`. files run in name order.

## change the prompt

the prompt is separate, because debian's `~/.bashrc` would override one set in `/etc/profile.d/`. edit `PS1` in `files/install-prompt/PERSONAL`. `scripts/PERSONAL/30-prompt` runs that script during the install, for root, the sudo user, and any user added later.

`--server` in `30-prompt` always shows the `=` prefix. use `--local` to show it only over ssh.

to set or update the prompt on a machine that is already installed, copy the script there and run it:

```bash
sudo bash '<PROMPT-SCRIPT (path to the copied file)>' --server
```

## add it to some machines only

put the file in an overlay instead, with `LAST` as the class. for example, to get a kubectl alias only on kubernetes nodes, make `xtras/variants/kubeadm/config/files/etc/profile.d/20-kubectl.sh/LAST`. use a new name, because a file with the same name replaces the one from the base.

rebuild the ISO after a change. the NFSROOT stays the same.