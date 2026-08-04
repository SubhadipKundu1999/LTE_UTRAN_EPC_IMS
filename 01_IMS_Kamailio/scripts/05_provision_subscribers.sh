#!/usr/bin/env bash
# Provision lab IMS subscribers (SIP digest / kamailio subscriber table)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

DOMAIN="${IMS_DOMAIN}"
PASS="ims_lab_pass"

add_sub() {
  local user="$1"
  echo "[IMS] Ensuring subscriber ${user}@${DOMAIN}"
  if command -v kamctl >/dev/null 2>&1; then
    sudo kamctl add "${user}@${DOMAIN}" "${PASS}" 2>/dev/null || \
      sudo kamctl passwd "${user}@${DOMAIN}" "${PASS}" 2>/dev/null || true
  fi
  # Direct SQL fallback (works even if kamctl auth differs)
  sudo mysql "${IMS_DB_NAME}" -e \
    "CREATE TABLE IF NOT EXISTS subscriber (
       id INT(10) UNSIGNED AUTO_INCREMENT PRIMARY KEY NOT NULL,
       username VARCHAR(64) NOT NULL DEFAULT '',
       domain VARCHAR(64) NOT NULL DEFAULT '',
       password VARCHAR(64) NOT NULL DEFAULT '',
       ha1 VARCHAR(128) NOT NULL DEFAULT '',
       ha1b VARCHAR(128) NOT NULL DEFAULT '',
       UNIQUE KEY account_idx (username, domain)
     );" 2>/dev/null || true

  local ha1
  ha1=$(echo -n "${user}:${DOMAIN}:${PASS}" | md5sum | awk '{print $1}')
  local ha1b
  ha1b=$(echo -n "${user}@${DOMAIN}:${DOMAIN}:${PASS}" | md5sum | awk '{print $1}')

  sudo mysql "${IMS_DB_NAME}" -e \
    "INSERT INTO subscriber (username, domain, password, ha1, ha1b)
     VALUES ('${user}', '${DOMAIN}', '${PASS}', '${ha1}', '${ha1b}')
     ON DUPLICATE KEY UPDATE password='${PASS}', ha1='${ha1}', ha1b='${ha1b}';" \
    || echo "[WARN] Could not insert ${user} — ensure DB schema exists"
}

# Public IDs aligned with IMSIs / MSISDNs used in Open5GS
add_sub "${IMSI}"
add_sub "${IMSI_2}"
add_sub "001010000000001"
add_sub "001010000000002"

echo "[IMS] Subscribers provisioned. Default password: ${PASS}"
echo "[IMS] SIP URI examples: sip:${IMSI}@${DOMAIN}"
