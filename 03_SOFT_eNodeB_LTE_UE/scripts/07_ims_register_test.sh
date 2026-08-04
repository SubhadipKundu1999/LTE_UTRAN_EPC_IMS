#!/usr/bin/env bash
# Best-effort SIP OPTIONS/REGISTER smoke test toward P-CSCF
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
source "${ROOT}/shared/ip_plan/lab_network.env"

PCSCF="${IMS_HOST}"
DOMAIN="${IMS_DOMAIN}"
USER="${IMSI}"
PASS="ims_lab_pass"

echo "[RAN] IMS smoke test toward P-CSCF ${PCSCF}:5060 (domain=${DOMAIN})"

if command -v pjsua >/dev/null 2>&1; then
  timeout 20 pjsua --null-audio --max-calls=1 \
    --id="sip:${USER}@${DOMAIN}" \
    --registrar="sip:${PCSCF}:${PCSCF_PORT}" \
    --realm="*" \
    --username="${USER}" \
    --password="${PASS}" \
    --reg-timeout=10 \
    --duration=8 \
    2>&1 | tee /tmp/pjsua_ims.log || true
  grep -qiE 'registration success|200/OK' /tmp/pjsua_ims.log \
    && echo "[PASS] SIP REGISTER success" \
    || echo "[WARN] Check /tmp/pjsua_ims.log — may need IMS PDN route to ${PCSCF}"
else
  echo "[INFO] pjsua not installed. Sending UDP SIP OPTIONS probe..."
  python3 - <<PY
import socket
msg = """OPTIONS sip:pcscf.{domain} SIP/2.0\r
Via: SIP/2.0/UDP 127.0.0.1:5080;branch=z9hG4bK-lab\r
Max-Forwards: 70\r
To: <sip:pcscf.{domain}>\r
From: <sip:{user}@{domain}>;tag=lab\r
Call-ID: lab-options-001\r
CSeq: 1 OPTIONS\r
Contact: <sip:{user}@127.0.0.1:5080>\r
Content-Length: 0\r
\r
""".format(domain="${DOMAIN}", user="${USER}")
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(3)
try:
    s.sendto(msg.encode(), ("${PCSCF}", int("${PCSCF_PORT}")))
    data, _ = s.recvfrom(4096)
    print(data.decode(errors="replace").split("\r\n")[0])
    print("[PASS] Got SIP response from P-CSCF")
except Exception as e:
    print("[WARN] No SIP response:", e)
PY
fi
