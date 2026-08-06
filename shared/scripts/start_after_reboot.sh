#!/usr/bin/env bash
# Print (or follow) post-reboot start order for this host.
# Usage:
#   ./shared/scripts/start_after_reboot.sh          # detect by IP
#   ./shared/scripts/start_after_reboot.sh epc       # force role: ims|epc|ran
#   ./shared/scripts/start_after_reboot.sh epc --run # actually start services
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

ROLE="${1:-}"
RUN=0
[[ "${2:-}" == "--run" || "${1:-}" == "--run" ]] && RUN=1
[[ "${1:-}" == "--run" ]] && ROLE=""

detect_role() {
  local ip
  ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}' || true)
  case "${ip}" in
    "${IMS_HOST}") echo ims ;;
    "${EPC_HOST}") echo epc ;;
    "${RAN_HOST}") echo ran ;;
    *) echo unknown ;;
  esac
}

[[ -z "${ROLE}" || "${ROLE}" == "--run" ]] && ROLE="$(detect_role)"

echo "=============================================="
echo " Post-reboot start helper"
echo " Repo: ${ROOT}"
echo " Role: ${ROLE}"
echo " Full guide: docs/START_ALL_NODES_AFTER_REBOOT.txt"
echo "=============================================="
echo
echo "GLOBAL ORDER:  1) EPC (.20)  2) IMS (.10)  3) RAN (.30)"
echo

start_epc() {
  echo "[EPC] Starting Open5GS..."
  sudo "${ROOT}/02_LTE_EPC_Open5GS/scripts/05_start_epc.sh"
  sudo "${ROOT}/02_LTE_EPC_Open5GS/scripts/06_verify_epc.sh" || true
}

start_ims() {
  echo "[IMS] Starting MariaDB, DNS, Kamailio..."
  sudo systemctl start mariadb || true
  sudo systemctl start named 2>/dev/null || sudo systemctl start bind9 || true
  sudo "${ROOT}/01_IMS_Kamailio/scripts/06_start_ims.sh"
  sudo "${ROOT}/01_IMS_Kamailio/scripts/07_verify_ims.sh" || true
}

print_ran() {
  cat <<EOF
[RAN] Soft eNB/UE must be started in TWO terminals (not auto):

  cd ${ROOT}/03_SOFT_eNodeB_LTE_UE
  # Terminal 1:
  sudo ./scripts/04_start_enb.sh
  # Wait for: S1 Setup completed
  # Terminal 2:
  sudo ./scripts/05_start_ue.sh
  # Then:
  sudo ./scripts/06_verify_attach.sh
EOF
}

case "${ROLE}" in
  epc|EPC|2)
    if [[ "${RUN}" -eq 1 ]]; then start_epc; else
      echo "Commands for THIS EPC host:"
      echo "  cd ${ROOT}/02_LTE_EPC_Open5GS && sudo ./scripts/05_start_epc.sh"
      echo "  sudo ./scripts/06_verify_epc.sh"
      echo "Add --run to execute now."
    fi
    ;;
  ims|IMS|1)
    if [[ "${RUN}" -eq 1 ]]; then start_ims; else
      echo "Commands for THIS IMS host:"
      echo "  sudo systemctl start mariadb"
      echo "  sudo systemctl start named || sudo systemctl start bind9"
      echo "  cd ${ROOT}/01_IMS_Kamailio && sudo ./scripts/06_start_ims.sh"
      echo "Add --run to execute now."
    fi
    ;;
  ran|RAN|3)
    print_ran
    ;;
  *)
    echo "Could not detect role IP. Pass: ims | epc | ran"
    echo "Expected IPs: IMS=${IMS_HOST} EPC=${EPC_HOST} RAN=${RAN_HOST}"
    exit 1
    ;;
esac
