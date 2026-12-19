#!/bin/bash

# packages:
# fastfetch htop vim-nox bat apt-transport-https git curl jq lsof net-tools qemu-guest-agent rsync tealdeer wget rsync software-properties-common systat tcpdump tmux unzip ripgrep whois yq-go

tee /etc/sysctl.d//99-ipv4-forward.conf << 'EOF'
net.ipv4.ip_forward = 1
EOF

tee /etc/profile.d/10-alias.sh << 'EOF'
alias grep='grep -n --color=always'
alias gs='git status -uall'
alias l='ls -lArth --color=always'
alias ls='ls --color=auto'
alias tree='tree -a -h --du -I .git'
export BAT_PAGING=never
alias bat=batcat
alias free='free -h'
EOF

tee /etc/profile.d/30-welcome.sh << 'EOF'
# only for interactive shells
case $- in
    *i*) ;;
    *) return ;;
esac
clear
echo ""
command -v fastfetch >/dev/null 2>&1 && fastfetch
echo ""
echo "welcome to $HOSTNAME $(whoami) - DATE: $(date)"
if [ -s /etc/motd ]; then
    echo ""
    cat /etc/motd
fi
echo ""
EOF

printf "" > /etc/motd

sysctl --system

systemctl daemon-reload
systemctl enable --now qemu-guest-agent

# Add Docker's official GPG key:
apt-get update
apt-get install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

# Add the repository to Apt sources:
tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

apt-get update

apt-get install -y containerd.io

apt-get purge -y unattended-upgrades

TARGET_USER="austin"
runuser -l "${TARGET_USER}" -c 'tldr --update'

rsync -aivhP --chown=austin:austin /root/.ssh /home/austin/

TEMP_DIR="$(mktemp -d)"

curl -LO https://github.com/PaulJuliusMartinez/jless/releases/download/v0.9.0/jless-v0.9.0-x86_64-unknown-linux-gnu.zip --output-dir "$TEMP_DIR"

unzip "$TEMP_DIR/jless-v0.9.0-x86_64-unknown-linux-gnu.zip"

install -m 0755 -o root -g root "$TEMP_DIR/jless" /usr/local/bin

rm -rf "$TEMP_DIR"