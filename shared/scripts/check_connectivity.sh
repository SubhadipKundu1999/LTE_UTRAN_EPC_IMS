#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

pass=0
fail=0

check_ping() {
  local name="$1" ip="$2"
  if ping -c 1 -W 2 "${ip}" >/dev/null 2>&1; then
    echo "[PASS] ping ${name} (${ip})"
    pass=$((pass + 1))
  else
    echo "[FAIL] ping ${name} (${ip})"
    fail=$((fail + 1))
  fi
}

check_tcp() {
  local name="$1" ip="$2" port="$3"
  if timeout 2 bash -c "echo >/dev/tcp/${ip}/${port}" 2>/dev/null; then
    echo "[PASS] tcp ${name} ${ip}:${port}"
    pass=$((pass + 1))
  else
    echo "[FAIL] tcp ${name} ${ip}:${port}"
    fail=$((fail + 1))
  fi
}

echo "=== Lab connectivity from $(hostname) ==="
check_ping "IMS" "${IMS_HOST}"
check_ping "EPC" "${EPC_HOST}"
check_ping "RAN" "${RAN_HOST}"

# Optional service ports (fail soft if node not installed yet)
check_tcp "IMS SIP/P-CSCF" "${IMS_HOST}" "${PCSCF_PORT}" || true
check_tcp "EPC MongoDB" "${EPC_HOST}" "27017" || true

echo "=== Summary: ${pass} passed, ${fail} failed ==="
[[ "${fail}" -eq 0 ]]
