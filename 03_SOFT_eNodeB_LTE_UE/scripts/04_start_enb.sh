#!/usr/bin/env bash
# Start soft eNodeB (foreground — use tmux/screen in lab)
set -euo pipefail

CFG="${1:-/etc/srsran/enb.conf}"
LOG="/var/log/srsran/enb.log"
sudo mkdir -p /var/log/srsran

echo "[RAN] Starting srsenb with ${CFG}"
echo "[RAN] Ensure Open5GS MME is up before S1 setup."
exec sudo srsenb "${CFG}" 2>&1 | tee "${LOG}"
