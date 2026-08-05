#!/usr/bin/env bash
# Stop soft eNB/UE and remove lab configs (keeps /usr/local srsRAN build by default).
# Usage:
#   sudo ./scripts/00_wipe_ran.sh
#   sudo ./scripts/00_wipe_ran.sh --deep   # also remove /usr/local/src/srsRAN_4G and binaries
set -euo pipefail

DEEP=0
[[ "${1:-}" == "--deep" ]] && DEEP=1

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo $0"
  exit 1
fi

echo "=== [RAN WIPE] Stopping srsenb / srsue ==="
pkill -9 -x srsue 2>/dev/null || true
pkill -9 -x srsenb 2>/dev/null || true
systemctl stop srsenb 2>/dev/null || true
systemctl disable srsenb 2>/dev/null || true

echo "=== [RAN WIPE] Removing lab configs/logs ==="
rm -rf /etc/srsran /var/log/srsran /tmp/enb.pcap /tmp/ue.pcap /tmp/enb_s1ap.pcap /tmp/ue_nas.pcap
rm -f /etc/systemd/system/srsenb.service
systemctl daemon-reload || true

if grep -q 'BEGIN LTE_UTRAN_EPC_IMS' /etc/hosts 2>/dev/null; then
  sed -i '/# BEGIN LTE_UTRAN_EPC_IMS/,/# END LTE_UTRAN_EPC_IMS/d' /etc/hosts
fi

if [[ "${DEEP}" -eq 1 ]]; then
  echo "=== [RAN WIPE] Deep: removing srsRAN source/binaries ==="
  rm -rf /usr/local/src/srsRAN_4G
  rm -f /usr/local/bin/srsenb /usr/local/bin/srsue /usr/local/bin/srsepc 2>/dev/null || true
fi

echo "=== [RAN WIPE] Done ==="
echo "Reinstall with 03_SOFT_eNodeB_LTE_UE scripts after setting IP 10.195.138.30/24"
