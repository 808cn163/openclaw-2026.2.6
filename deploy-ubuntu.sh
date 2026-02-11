#!/usr/bin/env bash
set -euo pipefail

REPO="808cn163/openclaw-2026.2.6"
ASSET_NAME="openclaw-2026.2.6.tgz"
BASE_URL="https://github.com/${REPO}/releases/latest/download"
PKG_URL="${BASE_URL}/${ASSET_NAME}"
SHA_URL="${BASE_URL}/${ASSET_NAME}.sha256"

info() {
  printf '[openclaw-deploy] %s\n' "$*"
}

fail() {
  printf '[openclaw-deploy] ERROR: %s\n' "$*" >&2
  exit 1
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || fail "Missing required command: $1"
}

download_file() {
  local url="$1"
  local out="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --proto '=https' --tlsv1.2 --retry 3 --retry-delay 1 -o "$out" "$url"
    return
  fi
  if command -v wget >/dev/null 2>&1; then
    wget -q --https-only --secure-protocol=TLSv1_2 --tries=3 --timeout=20 -O "$out" "$url"
    return
  fi
  fail "Need curl or wget to download release assets"
}

node_major() {
  node -p "process.versions.node.split('.')[0]"
}

install_pkg() {
  local pkg="$1"
  if npm install -g "$pkg"; then
    return
  fi
  if command -v sudo >/dev/null 2>&1; then
    info "Retrying with sudo for global npm install..."
    sudo npm install -g "$pkg"
    return
  fi
  fail "npm global install failed and sudo is unavailable"
}

main() {
  need_cmd npm
  need_cmd node
  need_cmd mktemp
  need_cmd sha256sum

  local major
  major="$(node_major)"
  if (( major < 22 )); then
    fail "Node.js 22+ required. Current major version: ${major}"
  fi

  local tmpdir
  tmpdir="$(mktemp -d)"
  trap 'rm -rf "$tmpdir"' EXIT

  local pkg="${tmpdir}/${ASSET_NAME}"
  local sha="${tmpdir}/${ASSET_NAME}.sha256"

  info "Downloading ${PKG_URL}"
  download_file "$PKG_URL" "$pkg"

  if download_file "$SHA_URL" "$sha" 2>/dev/null; then
    info "Verifying SHA256 checksum"
    (
      cd "$tmpdir"
      sha256sum -c "${ASSET_NAME}.sha256"
    )
  else
    info "Checksum file not found; skip checksum verification"
  fi

  info "Installing package globally with npm"
  install_pkg "$pkg"

  info "Installed. Quick start:"
  cat <<'EOF'
openclaw --version
openclaw onboard --install-daemon
openclaw gateway --verbose
EOF
}

main "$@"
