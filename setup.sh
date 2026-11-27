#!/usr/bin/env bash
# Hoody setup — mesin kedua wowo (Ubuntu, free tier 2 CPU / 3 GB RAM / 20 GB)
# JANGAN jalankan script ini di VM utama wowo — hanya di komputer Hoody baru.
# Idempotent: aman dijalankan ulang; tiap langkah skip kalau sudah terpasang.
# Cara pakai: salin file ini ke komputer Hoody, lalu:  bash setup.sh
set -euo pipefail

log() { echo "[hoody-setup] $*"; }

need() { command -v "$1" >/dev/null 2>&1; }

# --- 1. Paket dasar (apt) -----------------------------------------------
log "apt update + paket dasar..."
sudo apt-get update -qq
sudo apt-get install -y -qq \
  git curl wget unzip \
  python3 python3-venv python3-pip \
  build-essential pkg-config \
  jq ripgrep fd-find \
  > /tmp/hoody-setup-apt.log 2>&1 || {
    log "apt install ada yang gagal — cek /tmp/hoody-setup-apt.log"
    exit 1
  }
log "paket dasar OK"

# --- 2. Node.js 20 (nodesource) ------------------------------------------
if need node; then
  log "node sudah ada: $(node --version)"
else
  log "instal Node.js 20..."
  curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash - >/dev/null 2>&1
  sudo apt-get install -y -qq nodejs >/tmp/hoody-setup-node.log 2>&1
  log "node OK: $(node --version)"
fi

# --- 3. Go (tarball resmi, ke /usr/local/go) ------------------------------
if need go; then
  log "go sudah ada: $(go version)"
else
  GO_VER="1.23.4"
  log "instal Go $GO_VER..."
  cd /tmp
  curl -fsSL -o go.tgz "https://go.dev/dl/go${GO_VER}.linux-amd64.tar.gz"
  sudo tar -C /usr/local -xzf go.tgz
  rm -f go.tgz
  export PATH="/usr/local/go/bin:$PATH"
  log "go OK: $(go version)"
fi
export PATH="/usr/local/go/bin:$HOME/go/bin:$HOME/.local/bin:$PATH"

# --- 4. Direktori kerja ----------------------------------------------------
mkdir -p "$HOME/workspace/tools" "$HOME/.local/bin"
log "direktori kerja OK: $HOME/workspace/tools"

# --- 5. Tool Go inti (skip kalau sudah ada) --------------------------------
for tool in github.com/ffuf/ffuf/v2@latest; do
  bin="$(basename "$tool" | cut -d/ -f1)"
  # ffuf binary namanya ffuf; paket di atas menghasilkan $HOME/go/bin/ffuf
  if need ffuf; then
    log "ffuf sudah ada: $(ffuf -V 2>&1 | head -1)"
  else
    log "instal ffuf via go..."
    GOFLAGS=-mod=mod go install github.com/ffuf/ffuf/v2@latest \
      >/tmp/hoody-setup-ffuf.log 2>&1 || log "ffuf gagal — cek log, lanjut"
  fi
done

# --- 6. Python tool inti (venv sendiri) ------------------------------------
if [ ! -d "$HOME/workspace/tools/z3-venv" ]; then
  log "buat venv z3..."
  python3 -m venv "$HOME/workspace/tools/z3-venv"
  "$HOME/workspace/tools/z3-venv/bin/pip" install -q --no-cache-dir z3-solver \
    >/tmp/hoody-setup-z3.log 2>&1 || log "z3 gagal — cek log, lanjut"
else
  log "z3-venv sudah ada"
fi

# --- 7. Verifikasi -----------------------------------------------------------
log "verifikasi tool:"
for t in git python3 node npm go jq rg fd; do
  if need "$t"; then echo "  OK   $t: $($t --version 2>&1 | head -1)"; else echo "  MISS $t"; fi
done
need ffuf && echo "  OK   ffuf" || echo "  MISS ffuf (opsional)"
[ -x "$HOME/workspace/tools/z3-venv/bin/python" ] && echo "  OK   z3-venv" || echo "  MISS z3-venv (opsional)"

log "SELESAI. Mesin Hoody siap dipakai wowo."
log "Langkah berikut: kabari wowo (chat WhatsApp) — wowo yang lanjut set up koneksi + cron."
