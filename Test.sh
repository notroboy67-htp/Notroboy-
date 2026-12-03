
#!/usr/bin/env bash
set -Eeuo pipefail

APP_DIR="${1:-$PWD}"
cd "$APP_DIR"

echo "======================================"
echo "       NRB PANEL - PROOT EDITION"
echo "======================================"

if [[ ! -f nrb.py ]]; then
    echo "ERROR: nrb.py not found in $APP_DIR"
    echo "Place this installer beside nrb.py."
    exit 1
fi

if [[ ! -f /etc/os-release ]]; then
    echo "ERROR: Cannot identify Linux distribution."
    exit 1
fi

. /etc/os-release
case "${ID:-}" in
    ubuntu|debian) ;;
    *)
        echo "ERROR: Ubuntu or Debian is required."
        exit 1
        ;;
esac

BACKUP="backups/nrb-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP"
cp -a nrb.py "$BACKUP/"
[[ ! -d templates ]] || cp -a templates "$BACKUP/"
[[ ! -d static ]] || cp -a static "$BACKUP/"
[[ ! -f requirements.txt ]] || cp -a requirements.txt "$BACKUP/"

echo "[1/5] Installing system dependencies..."
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y python3 python3-venv python3-pip \
    python3-dev build-essential curl git proot debootstrap \
    ca-certificates

echo "[2/5] Creating Python environment..."
python3 -m venv .venv
.venv/bin/python -m pip install --upgrade pip wheel

if [[ -f requirements.txt ]]; then
    echo "[3/5] Installing project requirements..."
    .venv/bin/python -m pip install -r requirements.txt
else
    echo "[3/5] Installing basic NRB requirements..."
    .venv/bin/python -m pip install \
        Flask Flask-Login Flask-SocketIO psutil requests
fi

echo "[4/5] Checking Python syntax..."
.venv/bin/python -m py_compile nrb.py

echo "[5/5] Checking PRoot..."
command -v proot
proot --version || true

echo
echo "======================================"
echo "NRB backup: $BACKUP"
echo "Python syntax: OK"
echo "Dependencies: installed"
echo "======================================"
echo
echo "Next: inspect and configure the PRoot application."
echo "Start manually with:"
echo "  .venv/bin/python nrb.py"
