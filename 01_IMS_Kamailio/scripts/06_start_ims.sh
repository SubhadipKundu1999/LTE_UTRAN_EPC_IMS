#!/usr/bin/env bash
# Start lab IMS: single Kamailio instance with multi-port CSCF roles
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CFG="/etc/kamailio/kamailio.cfg"

echo "[IMS] Checking config..."
sudo kamailio -f "${CFG}" -c

echo "[IMS] Restarting kamailio service..."
# Prefer systemd unit; fall back to kamailio -f
if systemctl list-unit-files | grep -q '^kamailio\.service'; then
  sudo systemctl enable kamailio
  sudo systemctl restart kamailio
  sleep 2
  systemctl --no-pager --full status kamailio || true
else
  sudo pkill -x kamailio || true
  sudo kamailio -f "${CFG}" -DD -E -m 64 -M 8
fi

echo "[IMS] Listening sockets:"
ss -ulnp | grep -E '5060|4060|6060' || netstat -ulnp 2>/dev/null | grep -E '5060|4060|6060' || true
echo "[IMS] Started."
