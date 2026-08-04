#!/usr/bin/env bash
# Print which role scripts to run on this host
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

HOST_IP="${1:-}"
if [[ -z "${HOST_IP}" ]]; then
  HOST_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}' || true)
fi

echo "Lab network file: ${ROOT}/shared/ip_plan/lab_network.env"
echo "Detected/given host IP: ${HOST_IP:-unknown}"
echo

case "${HOST_IP}" in
  "${IMS_HOST}")
    echo ">>> This looks like MACHINE 1 — IMS (Kamailio)"
    echo "cd ${ROOT}/01_IMS_Kamailio && sudo ./scripts/01_install_deps.sh && ..."
    ;;
  "${EPC_HOST}")
    echo ">>> This looks like MACHINE 2 — EPC (Open5GS)"
    echo "cd ${ROOT}/02_LTE_EPC_Open5GS && sudo ./scripts/01_install_deps.sh && ..."
    ;;
  "${RAN_HOST}")
    echo ">>> This looks like MACHINE 3 — Soft eNB + UE"
    echo "cd ${ROOT}/03_SOFT_eNodeB_LTE_UE && sudo ./scripts/01_install_deps.sh && ..."
    ;;
  *)
    echo ">>> IP does not match lab plan. Assign static IP or pass role IP:"
    echo "    $0 ${IMS_HOST}   # IMS"
    echo "    $0 ${EPC_HOST}   # EPC"
    echo "    $0 ${RAN_HOST}   # RAN"
    ;;
esac

echo
echo "Full runbook: docs/INTEGRATION_3_MACHINES.md"
echo "Real LTE+MCX: docs/SPECIAL_NOTES_REAL_LTE_MCX.md"
