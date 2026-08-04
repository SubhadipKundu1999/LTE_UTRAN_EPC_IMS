#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

MARKER_BEGIN="# BEGIN LTE_UTRAN_EPC_IMS"
MARKER_END="# END LTE_UTRAN_EPC_IMS"

HOSTS_BLOCK=$(cat <<EOF
${MARKER_BEGIN}
${IMS_HOST}  ${IMS_HOSTNAME} pcscf.${IMS_DOMAIN} icscf.${IMS_DOMAIN} scscf.${IMS_DOMAIN} ${IMS_DOMAIN}
${EPC_HOST}  ${EPC_HOSTNAME} mme.localdomain hss.localdomain pcrf.localdomain
${RAN_HOST}  ${RAN_HOSTNAME} enb.lab.local
${MARKER_END}
EOF
)

if grep -q "${MARKER_BEGIN}" /etc/hosts; then
  sudo sed -i "/${MARKER_BEGIN}/,/${MARKER_END}/d" /etc/hosts
fi

echo "${HOSTS_BLOCK}" | sudo tee -a /etc/hosts >/dev/null
echo "[OK] /etc/hosts updated for IMS=${IMS_HOST} EPC=${EPC_HOST} RAN=${RAN_HOST}"
