#!/usr/bin/env bash
# Debian 11/12/13 XFCE + XRDP installer
# Run as root: bash rdp-setup.sh

set -Eeuo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run as root: sudo bash $0"
  exit 1
fi

echo "======================================"
echo "       Debian XFCE + RDP Setup"
echo "======================================"
echo

read -r -p "Enter your VPS public IP address: " VPS_IP
if [[ -z "$VPS_IP" ]]; then
  echo "IP address cannot be empty."
  exit 1
fi

read -r -p "Enter the RDP username to create: " RDP_USER
if [[ ! "$RDP_USER" =~ ^[a-z_][a-z0-9_-]*[$]?$ ]]; then
  echo "Invalid username. Use lowercase letters, numbers, _ or -."
  exit 1
fi

if id "$RDP_USER" >/dev/null 2>&1; then
  echo "User '$RDP_USER' already exists."
  read -r -p "Use this existing account? (y/N): " USE_EXISTING
  [[ "$USE_EXISTING" =~ ^[Yy]$ ]] || exit 1
else
  adduser --disabled-password --gecos "" "$RDP_USER"
fi

echo
echo "Set the RDP password for $RDP_USER:"
passwd "$RDP_USER"

echo
echo "[1/5] Updating package lists..."
export DEBIAN_FRONTEND=noninteractive
apt-get update

echo "[2/5] Installing XRDP and XFCE..."
apt-get install -y xrdp xfce4 xfce4-goodies dbus-x11

echo "[3/5] Configuring XFCE for the RDP user..."
HOME_DIR="$(getent passwd "$RDP_USER" | cut -d: -f6)"
printf '%s\n' "startxfce4" > "$HOME_DIR/.xsession"
chown "$RDP_USER":"$RDP_USER" "$HOME_DIR/.xsession"
chmod 644 "$HOME_DIR/.xsession"

adduser xrdp ssl-cert >/dev/null 2>&1 || true

echo "[4/5] Enabling XRDP..."
systemctl enable --now xrdp

echo "[5/5] Configuring firewall (if UFW is installed)..."
if command -v ufw >/dev/null 2>&1; then
  ufw allow 3389/tcp || true
fi

echo
echo "======================================"
echo "          RDP SETUP COMPLETE"
echo "======================================"
echo "VPS IP:     $VPS_IP"
echo "RDP Port:   3389"
echo "Username:  $RDP_USER"
echo "Password:  The password you just created"
echo
echo "Connect from your RDP app using:"
echo "  $VPS_IP:3389"
echo
echo "Make sure TCP port 3389 is also allowed in your VPS provider's firewall/security rules."
echo "For security, use a strong password and do not share it."
