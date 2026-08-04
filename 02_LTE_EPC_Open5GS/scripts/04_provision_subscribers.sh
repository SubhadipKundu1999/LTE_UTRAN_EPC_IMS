#!/usr/bin/env bash
# Provision Open5GS subscribers (IMSI / Ki / OPc / APNs)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

DBCTL="$(command -v open5gs-dbctl || true)"
if [[ -z "${DBCTL}" ]]; then
  # common install locations
  for c in /usr/bin/open5gs-dbctl /usr/local/bin/open5gs-dbctl \
           "${ROOT}/02_LTE_EPC_Open5GS/scripts/helpers/open5gs-dbctl"; do
    [[ -x "$c" ]] && DBCTL="$c" && break
  done
fi

add_ue() {
  local imsi="$1" ki="$2" opc="$3" msisdn="$4"
  echo "[EPC] Provisioning IMSI=${imsi}"
  if [[ -n "${DBCTL}" ]]; then
    sudo "${DBCTL}" add_ue_with_apn "${imsi}" "${ki}" "${opc}" "${APN_INTERNET}" || \
      sudo "${DBCTL}" add "${imsi}" "${ki}" "${opc}" || true
    # Ensure IMS APN slice / session if helper supports it
    sudo "${DBCTL}" type "${imsi}" 1 2>/dev/null || true
  fi

  # MongoDB direct upsert (works across Open5GS versions with open5gs DB)
  local js
  js=$(cat <<EOF
db = db.getSiblingDB("open5gs");
db.subscribers.updateOne(
  { imsi: "${imsi}" },
  { \$set: {
      imsi: "${imsi}",
      msisdn: ["${msisdn}"],
      security: { k: "${ki}", amf: "8000", op: null, opc: "${opc}" },
      ambr: { downlink: { value: 1, unit: 3 }, uplink: { value: 1, unit: 3 } },
      slice: [{
        sst: 1,
        default_indicator: true,
        session: [
          {
            name: "${APN_INTERNET}",
            type: 3,
            qos: { index: 9, arp: { priority_level: 8, pre_emption_capability: 1, pre_emption_vulnerability: 1 } },
            ambr: { downlink: { value: 1, unit: 3 }, uplink: { value: 1, unit: 3 } }
          },
          {
            name: "${APN_IMS}",
            type: 3,
            qos: { index: 5, arp: { priority_level: 1, pre_emption_capability: 1, pre_emption_vulnerability: 1 } },
            ambr: { downlink: { value: 1, unit: 3 }, uplink: { value: 1, unit: 3 } }
          }
        ]
      }]
    }},
  { upsert: true }
);
print("upserted ${imsi}");
EOF
)

  if command -v mongosh >/dev/null 2>&1; then
    mongosh --quiet --eval "${js}" || true
  elif command -v mongo >/dev/null 2>&1; then
    mongo --quiet --eval "${js}" || true
  else
    echo "[WARN] Neither mongosh nor mongo client found"
  fi
}

add_ue "${IMSI}" "${KI}" "${OPC}" "${MSISDN}"
add_ue "${IMSI_2}" "${KI_2}" "${OPC_2}" "${MSISDN_2}"

echo "[EPC] Subscribers ready."
echo "      IMSI=${IMSI} Ki=${KI} OPc=${OPC}"
echo "      APNs: ${APN_INTERNET}, ${APN_IMS}"
