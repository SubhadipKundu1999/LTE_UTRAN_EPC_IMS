#!/usr/bin/env bash
# Configure BIND9 for IMS domain NAPTR/SRV discovery
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

ZONE_DIR="/etc/bind/zones"
ZONE_FILE="${ZONE_DIR}/${IMS_DOMAIN}.zone"

echo "[IMS] Installing DNS zone for ${IMS_DOMAIN}..."
sudo mkdir -p "${ZONE_DIR}"

sudo tee "${ZONE_FILE}" >/dev/null <<EOF
\$TTL 60
@   IN SOA  ns1.${IMS_DOMAIN}. admin.${IMS_DOMAIN}. (
        2026080401 ; serial
        3600       ; refresh
        600        ; retry
        86400      ; expire
        60 )       ; minimum
    IN NS   ns1.${IMS_DOMAIN}.
ns1 IN A    ${IMS_HOST}

; IMS domain A records
@       IN A    ${IMS_HOST}
pcscf   IN A    ${PCSCF_IP}
icscf   IN A    ${ICSCF_IP}
scscf   IN A    ${SCSCF_IP}

; NAPTR / SRV for IMS CSCF discovery (3GPP TS 23.003 / 24.229 style)
@ IN NAPTR 10 100 "s" "SIP+D2U" "" _sip._udp.${IMS_DOMAIN}.
@ IN NAPTR 20 100 "s" "SIP+D2T" "" _sip._tcp.${IMS_DOMAIN}.

_sip._udp   IN SRV 0 0 ${PCSCF_PORT} pcscf.${IMS_DOMAIN}.
_sip._tcp   IN SRV 0 0 ${PCSCF_PORT} pcscf.${IMS_DOMAIN}.

_sip._udp.pcscf IN SRV 0 0 ${PCSCF_PORT} pcscf.${IMS_DOMAIN}.
_sip._udp.icscf IN SRV 0 0 ${ICSCF_PORT} icscf.${IMS_DOMAIN}.
_sip._udp.scscf IN SRV 0 0 ${SCSCF_PORT} scscf.${IMS_DOMAIN}.
EOF

# named.conf.local snippet
if ! grep -q "${IMS_DOMAIN}" /etc/bind/named.conf.local 2>/dev/null; then
  sudo tee -a /etc/bind/named.conf.local >/dev/null <<EOF

zone "${IMS_DOMAIN}" {
    type master;
    file "${ZONE_FILE}";
};
EOF
fi

# Listen on IMS host IP + localhost
sudo tee /etc/bind/named.conf.options >/dev/null <<EOF
options {
    directory "/var/cache/bind";
    listen-on port 53 { 127.0.0.1; ${IMS_HOST}; };
    allow-query { any; };
    recursion yes;
    forwarders { 8.8.8.8; 1.1.1.1; };
    dnssec-validation no;
};
EOF

sudo named-checkconf
sudo named-checkzone "${IMS_DOMAIN}" "${ZONE_FILE}"
sudo systemctl enable --now named || sudo systemctl enable --now bind9
sudo systemctl restart named 2>/dev/null || sudo systemctl restart bind9

echo "[IMS] DNS ready. Test: dig @${IMS_HOST} NAPTR ${IMS_DOMAIN}"
