#!/usr/bin/env bash
set -euo pipefail

# default to current upstream release; override via env at invocation time
BUILDKIT_VERSION="${BUILDKIT_VERSION:-v0.35.2}"
ARCH="$(dpkg --print-architecture)"

INSTALL_PREFIX="/usr/local"
SYSTEMD_DIR="/etc/systemd/system"
TARBALL="buildkit-${BUILDKIT_VERSION}.linux-${ARCH}.tar.gz"
RELEASE_URL="https://github.com/moby/buildkit/releases/download/${BUILDKIT_VERSION}/${TARBALL}"
RAW_BASE_URL="https://raw.githubusercontent.com/moby/buildkit/refs/tags/${BUILDKIT_VERSION}/examples/systemd/system"

if [[ "${EUID}" -ne 0 ]]; then
  echo "error: run this script with sudo or as root" >&2
  exit 1
fi

for cmd in curl tar dpkg systemctl; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "error: required command not found: ${cmd}" >&2
    exit 1
  fi
done

if ! command -v runc >/dev/null 2>&1 && ! command -v crun >/dev/null 2>&1; then
  echo "warning: neither runc nor crun found in PATH; default oci worker will fail to start" >&2
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "downloading buildkit ${BUILDKIT_VERSION} for linux-${ARCH}"
curl -fsSL -o "${TMP_DIR}/${TARBALL}" "${RELEASE_URL}"
curl -fsSL -o "${TMP_DIR}/buildkit.service" "${RAW_BASE_URL}/buildkit.service"
curl -fsSL -o "${TMP_DIR}/buildkit.socket" "${RAW_BASE_URL}/buildkit.socket"

# stop existing daemon before replacing binaries to avoid text file busy errors
if systemctl is-active --quiet buildkit.service; then
  systemctl stop buildkit.service
fi

tar -xzf "${TMP_DIR}/${TARBALL}" -C "${INSTALL_PREFIX}" --no-same-owner

install -m 0644 "${TMP_DIR}/buildkit.service" "${SYSTEMD_DIR}/buildkit.service"
install -m 0644 "${TMP_DIR}/buildkit.socket" "${SYSTEMD_DIR}/buildkit.socket"

systemctl daemon-reload
systemctl enable --now buildkit.socket
systemctl restart buildkit.service

echo "installed buildkit ${BUILDKIT_VERSION}"
buildkitd --version
