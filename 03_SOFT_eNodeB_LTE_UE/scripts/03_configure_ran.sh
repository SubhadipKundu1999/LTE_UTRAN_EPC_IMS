#!/usr/bin/env bash
# Render srsenb / srsue configs from lab_network.env
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

OUT_ENB="/etc/srsran"
OUT_UE="/etc/srsran"
SRC_ENB="${ROOT}/03_SOFT_eNodeB_LTE_UE/configs/srsenb"
SRC_UE="${ROOT}/03_SOFT_eNodeB_LTE_UE/configs/srsue"

sudo mkdir -p "${OUT_ENB}" "${OUT_UE}" /var/log/srsran

render() {
  local src="$1" dst="$2"
  sed \
    -e "s|__EPC_HOST__|${EPC_HOST}|g" \
    -e "s|__RAN_HOST__|${RAN_HOST}|g" \
    -e "s|__IMS_HOST__|${IMS_HOST}|g" \
    -e "s|__MCC__|${MCC}|g" \
    -e "s|__MNC__|${MNC}|g" \
    -e "s|__TAC__|${TAC}|g" \
    -e "s|__ENB_ID__|${ENB_ID}|g" \
    -e "s|__CELL_ID__|${CELL_ID}|g" \
    -e "s|__IMSI__|${IMSI}|g" \
    -e "s|__KI__|${KI}|g" \
    -e "s|__OPC__|${OPC}|g" \
    -e "s|__APN_INTERNET__|${APN_INTERNET}|g" \
    -e "s|__APN_IMS__|${APN_IMS}|g" \
    -e "s|__IMS_DOMAIN__|${IMS_DOMAIN}|g" \
    -e "s|__RF_ZMQ_TX_PORT__|${RF_ZMQ_TX_PORT}|g" \
    -e "s|__RF_ZMQ_RX_PORT__|${RF_ZMQ_RX_PORT}|g" \
    "${src}" | sudo tee "${dst}" >/dev/null
  echo "[RAN] wrote ${dst}"
}

render "${SRC_ENB}/enb.conf" "${OUT_ENB}/enb.conf"
render "${SRC_ENB}/rr.conf" "${OUT_ENB}/rr.conf"
render "${SRC_ENB}/rb.conf" "${OUT_ENB}/rb.conf"
render "${SRC_ENB}/sib.conf" "${OUT_ENB}/sib.conf"
render "${SRC_UE}/ue.conf" "${OUT_UE}/ue.conf"

# Convenience copies in repo runtime dir
RUNTIME="${ROOT}/03_SOFT_eNodeB_LTE_UE/runtime"
mkdir -p "${RUNTIME}"
sudo cp -f "${OUT_ENB}/enb.conf" "${OUT_ENB}/rr.conf" "${OUT_ENB}/rb.conf" "${OUT_ENB}/sib.conf" "${RUNTIME}/" 2>/dev/null || true
sudo cp -f "${OUT_UE}/ue.conf" "${RUNTIME}/" 2>/dev/null || true

echo "[RAN] Configuration complete."
