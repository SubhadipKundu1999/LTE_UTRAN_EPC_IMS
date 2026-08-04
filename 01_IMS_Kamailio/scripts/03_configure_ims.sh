#!/usr/bin/env bash
# Configure MariaDB schema + deploy P/I/S-CSCF configs from templates
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

CFG_SRC="${ROOT}/01_IMS_Kamailio/configs/kamailio"
CFG_DST="/etc/kamailio"
RUNTIME="/var/run/kamailio"

echo "[IMS] Creating runtime directories..."
sudo mkdir -p "${CFG_DST}" "${RUNTIME}" /var/log/kamailio
sudo chown -R kamailio:kamailio "${RUNTIME}" 2>/dev/null || true

echo "[IMS] Creating MariaDB user/database..."
sudo mysql -e "CREATE DATABASE IF NOT EXISTS ${IMS_DB_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;"
sudo mysql -e "CREATE USER IF NOT EXISTS '${IMS_DB_USER}'@'localhost' IDENTIFIED BY '${IMS_DB_PASS}';"
sudo mysql -e "CREATE USER IF NOT EXISTS '${IMS_DB_USER}'@'127.0.0.1' IDENTIFIED BY '${IMS_DB_PASS}';"
sudo mysql -e "GRANT ALL PRIVILEGES ON ${IMS_DB_NAME}.* TO '${IMS_DB_USER}'@'localhost';"
sudo mysql -e "GRANT ALL PRIVILEGES ON ${IMS_DB_NAME}.* TO '${IMS_DB_USER}'@'127.0.0.1';"
sudo mysql -e "FLUSH PRIVILEGES;"

if [[ -f /usr/share/kamailio/mysql/kamailio-db-en.sql ]] || command -v kamdbctl >/dev/null; then
  echo "[IMS] Loading Kamailio DB schema via kamdbctl if available..."
  if [[ -f /etc/kamailio/kamctlrc ]]; then
    sudo sed -i "s|^#\?DBENGINE=.*|DBENGINE=MYSQL|" /etc/kamailio/kamctlrc || true
    sudo sed -i "s|^#\?DBHOST=.*|DBHOST=${IMS_DB_HOST}|" /etc/kamailio/kamctlrc || true
    sudo sed -i "s|^#\?DBNAME=.*|DBNAME=${IMS_DB_NAME}|" /etc/kamailio/kamctlrc || true
    sudo sed -i "s|^#\?DBRWUSER=.*|DBRWUSER=${IMS_DB_USER}|" /etc/kamailio/kamctlrc || true
    sudo sed -i "s|^#\?DBRWPW=.*|DBRWPW=${IMS_DB_PASS}|" /etc/kamailio/kamctlrc || true
  fi
  # Non-interactive create; ignore if already present
  sudo kamdbctl create <<< "y" || true
fi

render() {
  local src="$1" dst="$2"
  sed \
    -e "s|__IMS_HOST__|${IMS_HOST}|g" \
    -e "s|__IMS_DOMAIN__|${IMS_DOMAIN}|g" \
    -e "s|__PCSCF_IP__|${PCSCF_IP}|g" \
    -e "s|__PCSCF_PORT__|${PCSCF_PORT}|g" \
    -e "s|__ICSCF_IP__|${ICSCF_IP}|g" \
    -e "s|__ICSCF_PORT__|${ICSCF_PORT}|g" \
    -e "s|__SCSCF_IP__|${SCSCF_IP}|g" \
    -e "s|__SCSCF_PORT__|${SCSCF_PORT}|g" \
    -e "s|__IMS_DB_HOST__|${IMS_DB_HOST}|g" \
    -e "s|__IMS_DB_USER__|${IMS_DB_USER}|g" \
    -e "s|__IMS_DB_PASS__|${IMS_DB_PASS}|g" \
    -e "s|__IMS_DB_NAME__|${IMS_DB_NAME}|g" \
    "${src}" | sudo tee "${dst}" >/dev/null
}

echo "[IMS] Deploying Kamailio configs..."
render "${CFG_SRC}/pcscf.cfg" "${CFG_DST}/pcscf.cfg"
render "${CFG_SRC}/icscf.cfg" "${CFG_DST}/icscf.cfg"
render "${CFG_SRC}/scscf.cfg" "${CFG_DST}/scscf.cfg"
render "${CFG_SRC}/kamailio-lab.cfg" "${CFG_DST}/kamailio.cfg"

# Helper include with defines
sudo tee "${CFG_DST}/lab-defines.cfg" >/dev/null <<EOF
#!define WITH_MYSQL
#!define WITH_AUTH
#!define WITH_USRLOCDB
#!define DBURL "mysql://${IMS_DB_USER}:${IMS_DB_PASS}@${IMS_DB_HOST}/${IMS_DB_NAME}"
#!define IMS_DOMAIN "${IMS_DOMAIN}"
#!define PCSCF_IP "${PCSCF_IP}"
#!define PCSCF_PORT ${PCSCF_PORT}
#!define ICSCF_IP "${ICSCF_IP}"
#!define ICSCF_PORT ${ICSCF_PORT}
#!define SCSCF_IP "${SCSCF_IP}"
#!define SCSCF_PORT ${SCSCF_PORT}
EOF

echo "[IMS] Configuration deployed under ${CFG_DST}"
