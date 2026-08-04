#!/usr/bin/env bash
# Render Open5GS YAML from lab_network.env into /etc/open5gs
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

SRC="${ROOT}/02_LTE_EPC_Open5GS/configs/open5gs"
DST="/etc/open5gs"
sudo mkdir -p "${DST}"

render() {
  local name="$1"
  sed \
    -e "s|__EPC_HOST__|${EPC_HOST}|g" \
    -e "s|__IMS_HOST__|${IMS_HOST}|g" \
    -e "s|__RAN_HOST__|${RAN_HOST}|g" \
    -e "s|__MCC__|${MCC}|g" \
    -e "s|__MNC__|${MNC}|g" \
    -e "s|__TAC__|${TAC}|g" \
    -e "s|__UE_POOL_INTERNET__|${UE_POOL_INTERNET}|g" \
    -e "s|__UE_POOL_IMS__|${UE_POOL_IMS}|g" \
    -e "s|__APN_INTERNET__|${APN_INTERNET}|g" \
    -e "s|__APN_IMS__|${APN_IMS}|g" \
    "${SRC}/${name}" | sudo tee "${DST}/${name}" >/dev/null
  echo "[EPC] wrote ${DST}/${name}"
}

for f in mme.yaml sgwc.yaml sgwu.yaml smf.yaml upf.yaml hss.yaml pcrf.yaml nrf.yaml; do
  if [[ -f "${SRC}/${f}" ]]; then
    render "${f}"
  fi
done

# Ensure MongoDB is up
sudo systemctl enable --now mongod 2>/dev/null || sudo systemctl enable --now mongodb 2>/dev/null || true

echo "[EPC] Configuration deployed. Review: ls ${DST}"
