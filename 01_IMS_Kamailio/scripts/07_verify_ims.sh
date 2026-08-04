#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

echo "=== IMS verification ==="
fail=0

check_port() {
  local p="$1"
  if ss -ulnp 2>/dev/null | grep -q ":${p} " || ss -tlnp 2>/dev/null | grep -q ":${p} "; then
    echo "[PASS] port ${p} listening"
  else
    echo "[FAIL] port ${p} not listening"
    fail=$((fail + 1))
  fi
}

check_port "${PCSCF_PORT}"
check_port "${ICSCF_PORT}"
check_port "${SCSCF_PORT}"

if dig @"${IMS_HOST}" NAPTR "${IMS_DOMAIN}" +short | grep -qi SIP; then
  echo "[PASS] DNS NAPTR for ${IMS_DOMAIN}"
else
  echo "[FAIL] DNS NAPTR for ${IMS_DOMAIN}"
  fail=$((fail + 1))
fi

if dig @"${IMS_HOST}" A "pcscf.${IMS_DOMAIN}" +short | grep -q "${PCSCF_IP}"; then
  echo "[PASS] DNS A pcscf.${IMS_DOMAIN} -> ${PCSCF_IP}"
else
  echo "[FAIL] DNS A pcscf"
  fail=$((fail + 1))
fi

if sudo mysql -N -e "SELECT COUNT(*) FROM ${IMS_DB_NAME}.subscriber;" 2>/dev/null | grep -Eq '^[1-9]'; then
  echo "[PASS] subscribers present in DB"
else
  echo "[WARN] subscriber table empty or missing"
fi

echo "=== done (failures=${fail}) ==="
exit "${fail}"
