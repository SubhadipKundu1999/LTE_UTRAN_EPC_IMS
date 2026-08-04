#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

fail=0
echo "=== EPC verification ==="

for s in open5gs-mmed open5gs-smfd open5gs-hssd; do
  if systemctl is-active --quiet "${s}" 2>/dev/null; then
    echo "[PASS] ${s} active"
  else
    echo "[FAIL] ${s} not active"
    fail=$((fail + 1))
  fi
done

if ss -lnp 2>/dev/null | grep -q 36412 || ss -Slnp 2>/dev/null | grep -q 36412; then
  echo "[PASS] S1AP port 36412 listening"
else
  echo "[FAIL] S1AP 36412 not listening"
  fail=$((fail + 1))
fi

if sysctl -n net.ipv4.ip_forward | grep -q 1; then
  echo "[PASS] IPv4 forwarding enabled"
else
  echo "[FAIL] IPv4 forwarding disabled"
  fail=$((fail + 1))
fi

COUNT=0
if command -v mongosh >/dev/null; then
  COUNT=$(mongosh --quiet --eval 'db.getSiblingDB("open5gs").subscribers.countDocuments()' 2>/dev/null || echo 0)
elif command -v mongo >/dev/null; then
  COUNT=$(mongo --quiet --eval 'db.getSiblingDB("open5gs").subscribers.count()' 2>/dev/null || echo 0)
fi
if [[ "${COUNT}" =~ ^[1-9] ]]; then
  echo "[PASS] Mongo subscribers count=${COUNT}"
else
  echo "[WARN] subscribers count=${COUNT}"
fi

grep -q "${EPC_HOST}" /etc/open5gs/mme.yaml 2>/dev/null && echo "[PASS] mme.yaml contains ${EPC_HOST}" || echo "[WARN] check mme.yaml bind"

echo "=== done (failures=${fail}) ==="
exit "${fail}"
