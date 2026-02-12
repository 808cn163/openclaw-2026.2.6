#!/usr/bin/env bash
set -euo pipefail

SWAP_SIZE="2048M"
SWAP_FILE="/swapfile"
SYSCTL_FILE="/etc/sysctl.d/99-openclaw-lowmem.conf"
FSTAB_LINE="/swapfile none swap sw 0 0"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run as root: sudo bash scripts/setup-swap-2048m.sh" >&2
  exit 1
fi

swapoff -a || true
rm -f "${SWAP_FILE}"
fallocate -l "${SWAP_SIZE}" "${SWAP_FILE}"
chmod 600 "${SWAP_FILE}"
mkswap "${SWAP_FILE}"
swapon "${SWAP_FILE}"

grep -q '^/swapfile none swap sw 0 0$' /etc/fstab || \
  echo "${FSTAB_LINE}" >> /etc/fstab

cat > "${SYSCTL_FILE}" <<EOF
vm.swappiness=80
vm.vfs_cache_pressure=100
EOF

sysctl --system
swapon --show
free -h

