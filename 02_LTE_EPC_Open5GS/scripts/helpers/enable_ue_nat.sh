#!/usr/bin/env bash
# NAT UE internet pool toward lab uplink interface
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

IFACE="${1:-}"
if [[ -z "${IFACE}" ]]; then
  IFACE=$(ip route | awk '/default/ {print $5; exit}')
fi
echo "[EPC] MASQUERADE ${UE_POOL_INTERNET} via ${IFACE}"
sudo iptables -t nat -C POSTROUTING -s "${UE_POOL_INTERNET}" ! -o ogstun -j MASQUERADE 2>/dev/null \
  || sudo iptables -t nat -A POSTROUTING -s "${UE_POOL_INTERNET}" -o "${IFACE}" -j MASQUERADE
sudo sysctl -w net.ipv4.ip_forward=1
echo "[EPC] NAT enabled."
