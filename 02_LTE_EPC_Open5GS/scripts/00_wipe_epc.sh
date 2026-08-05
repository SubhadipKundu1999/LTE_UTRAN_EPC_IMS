#!/usr/bin/env bash
# Fully remove Open5GS lab install from this EPC host (Ubuntu 22.04).
# Usage:
#   sudo ./scripts/00_wipe_epc.sh           # stop + purge packages + configs
#   sudo ./scripts/00_wipe_epc.sh --keep-mongo   # keep MongoDB server, drop open5gs DB only
#   sudo ./scripts/00_wipe_epc.sh --deep         # also remove source builds under /usr/local/src/open5gs
set -euo pipefail

KEEP_MONGO=0
DEEP=0
for arg in "$@"; do
  case "${arg}" in
    --keep-mongo) KEEP_MONGO=1 ;;
    --deep) DEEP=1 ;;
    -h|--help)
      sed -n '2,8p' "$0"
      exit 0
      ;;
  esac
done

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo $0 $*"
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "=== [EPC WIPE] Stopping Open5GS services ==="
mapfile -t UNITS < <(systemctl list-unit-files 'open5gs*' --no-legend 2>/dev/null | awk '{print $1}' || true)
for u in "${UNITS[@]:-}"; do
  [[ -z "${u}" ]] && continue
  systemctl stop "${u}" 2>/dev/null || true
  systemctl disable "${u}" 2>/dev/null || true
done
# Catch running processes even if units missing
pkill -9 -f 'open5gs-' 2>/dev/null || true

echo "=== [EPC WIPE] Dropping Open5GS MongoDB database ==="
if command -v mongosh >/dev/null 2>&1; then
  mongosh --quiet --eval 'db.getSiblingDB("open5gs").dropDatabase()' || true
elif command -v mongo >/dev/null 2>&1; then
  mongo --quiet --eval 'db.getSiblingDB("open5gs").dropDatabase()' || true
else
  echo "[INFO] mongo/mongosh not found — skip DB drop"
fi

echo "=== [EPC WIPE] Removing Open5GS packages ==="
apt-get purge -y 'open5gs*' 2>/dev/null || true
apt-get autoremove -y || true

echo "=== [EPC WIPE] Removing configs / logs / runtime ==="
rm -rf /etc/open5gs
rm -rf /var/log/open5gs
rm -rf /var/run/open5gs
rm -f /etc/sysctl.d/99-open5gs-ipforward.conf
# freeDiameter leftovers often installed with Open5GS
rm -rf /etc/freeDiameter
rm -f /etc/systemd/system/open5gs-*.service
systemctl daemon-reload || true

# Remove lab hosts block if present
if grep -q 'BEGIN LTE_UTRAN_EPC_IMS' /etc/hosts 2>/dev/null; then
  sed -i '/# BEGIN LTE_UTRAN_EPC_IMS/,/# END LTE_UTRAN_EPC_IMS/d' /etc/hosts
  echo "[EPC WIPE] Removed LTE_UTRAN_EPC_IMS block from /etc/hosts"
fi

# Best-effort NAT cleanup for UE pools
iptables -t nat -D POSTROUTING -s 10.45.0.0/16 -j MASQUERADE 2>/dev/null || true
iptables -t nat -D POSTROUTING -s 10.46.0.0/16 -j MASQUERADE 2>/dev/null || true

if [[ "${KEEP_MONGO}" -eq 0 ]]; then
  echo "=== [EPC WIPE] Stopping/removing MongoDB (use --keep-mongo to skip) ==="
  systemctl stop mongod 2>/dev/null || systemctl stop mongodb 2>/dev/null || true
  apt-get purge -y mongodb mongodb-server mongodb-org mongodb-org-* 2>/dev/null || true
  apt-get autoremove -y || true
else
  echo "=== [EPC WIPE] Keeping MongoDB packages (--keep-mongo) ==="
fi

if [[ "${DEEP}" -eq 1 ]]; then
  echo "=== [EPC WIPE] Deep clean: source build artifacts ==="
  rm -rf /usr/local/src/open5gs
  rm -f /usr/bin/open5gs-* /usr/local/bin/open5gs-* 2>/dev/null || true
  rm -f /usr/lib/x86_64-linux-gnu/libogscrypt.so* 2>/dev/null || true
  ldconfig 2>/dev/null || true
fi

echo
echo "=== [EPC WIPE] Done ==="
echo "Leftover checks (should be empty / inactive):"
systemctl list-units 'open5gs*' --all --no-pager 2>/dev/null | head -n 20 || true
command -v open5gs-mmed && echo "[WARN] open5gs-mmed still on PATH" || echo "[OK] open5gs-mmed gone"
[[ -d /etc/open5gs ]] && echo "[WARN] /etc/open5gs still exists" || echo "[OK] /etc/open5gs removed"
echo
echo "Next: set host IP to 10.195.138.20/24, pull latest repo, then reinstall:"
echo "  cd /opt/LTE_UTRAN_EPC_IMS && git pull"
echo "  source shared/ip_plan/lab_network.env"
echo "  sudo shared/scripts/sync_hosts.sh"
echo "  cd 02_LTE_EPC_Open5GS"
echo "  sudo ./scripts/01_install_deps.sh"
echo "  sudo ./scripts/02_install_open5gs.sh"
echo "  sudo ./scripts/03_configure_epc.sh"
echo "  sudo ./scripts/04_provision_subscribers.sh"
echo "  sudo ./scripts/05_start_epc.sh"
echo "  sudo ./scripts/06_verify_epc.sh"
