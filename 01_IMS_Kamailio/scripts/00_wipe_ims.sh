#!/usr/bin/env bash
# Fully remove Kamailio IMS lab install from this host.
# Usage: sudo ./scripts/00_wipe_ims.sh [--deep]
set -euo pipefail

DEEP=0
[[ "${1:-}" == "--deep" ]] && DEEP=1

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo $0"
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "=== [IMS WIPE] Stopping services ==="
systemctl stop kamailio 2>/dev/null || true
systemctl disable kamailio 2>/dev/null || true
pkill -9 -x kamailio 2>/dev/null || true
systemctl stop named 2>/dev/null || systemctl stop bind9 2>/dev/null || true

echo "=== [IMS WIPE] Dropping Kamailio DB ==="
mysql -e "DROP DATABASE IF EXISTS kamailio;" 2>/dev/null || true
mysql -e "DROP USER IF EXISTS 'kamailio'@'localhost'; DROP USER IF EXISTS 'kamailio'@'127.0.0.1';" 2>/dev/null || true

echo "=== [IMS WIPE] Purging packages ==="
apt-get purge -y 'kamailio*' 2>/dev/null || true
apt-get autoremove -y || true

echo "=== [IMS WIPE] Removing configs ==="
rm -rf /etc/kamailio /var/run/kamailio /var/log/kamailio
rm -f /etc/bind/zones/ims.*.zone 2>/dev/null || true
# Remove zone stanza if present (best effort)
if [[ -f /etc/bind/named.conf.local ]]; then
  # leave named.conf.local; operator can clean manually if needed
  true
fi

if grep -q 'BEGIN LTE_UTRAN_EPC_IMS' /etc/hosts 2>/dev/null; then
  sed -i '/# BEGIN LTE_UTRAN_EPC_IMS/,/# END LTE_UTRAN_EPC_IMS/d' /etc/hosts
fi

if [[ "${DEEP}" -eq 1 ]]; then
  apt-get purge -y bind9 bind9utils 2>/dev/null || true
fi

echo "=== [IMS WIPE] Done ==="
echo "Reinstall with 01_IMS_Kamailio/scripts/01_… after setting IP 10.195.138.10/24"
