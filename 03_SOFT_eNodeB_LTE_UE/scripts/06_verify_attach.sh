#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

fail=0
echo "=== Soft RAN attach verification ==="

if pgrep -x srsenb >/dev/null; then
  echo "[PASS] srsenb running"
else
  echo "[FAIL] srsenb not running"
  fail=$((fail + 1))
fi

if pgrep -x srsue >/dev/null; then
  echo "[PASS] srsue running"
else
  echo "[FAIL] srsue not running"
  fail=$((fail + 1))
fi

# Look for tun_srsue / tun_srsue1 interfaces
if ip -br link | grep -Eqi 'tun_srsue|srsue'; then
  echo "[PASS] UE TUN interface present"
  ip -br addr | grep -Ei 'tun_srsue|srsue' || true
else
  echo "[WARN] No UE TUN yet — attach may still be in progress"
fi

# S1 connectivity to MME
if timeout 2 bash -c "echo >/dev/tcp/${EPC_HOST}/36412" 2>/dev/null; then
  echo "[PASS] TCP probe MME ${EPC_HOST}:36412 (note: S1 uses SCTP)"
else
  echo "[INFO] TCP probe failed (expected for SCTP-only); check SCTP separately"
fi

if sudo grep -qiE 'RRC Connected|Network attach successful|IP.*10\.45' /var/log/srsran/ue.log 2>/dev/null; then
  echo "[PASS] UE log indicates attach/IP"
else
  echo "[WARN] Attach success string not found in ue.log yet"
fi

echo "=== done (failures=${fail}) ==="
exit "${fail}"
