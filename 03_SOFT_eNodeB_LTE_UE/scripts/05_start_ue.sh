#!/usr/bin/env bash
# Start soft UE (foreground). Start AFTER eNB is running.
set -euo pipefail

CFG="${1:-/etc/srsran/ue.conf}"
LOG="/var/log/srsran/ue.log"
sudo mkdir -p /var/log/srsran

echo "[RAN] Starting srsue with ${CFG}"
echo "[RAN] Expect RRC Connected then attach to Open5GS."
exec sudo srsue "${CFG}" 2>&1 | tee "${LOG}"
