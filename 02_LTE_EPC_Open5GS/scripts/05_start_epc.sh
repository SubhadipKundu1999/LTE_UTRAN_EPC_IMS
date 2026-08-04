#!/usr/bin/env bash
set -euo pipefail

SERVICES=(
  open5gs-nrfd
  open5gs-scpd
  open5gs-hssd
  open5gs-mmed
  open5gs-sgwcd
  open5gs-smfd
  open5gs-upfd
  open5gs-sgwud
  open5gs-pcrfd
)

echo "[EPC] Starting Open5GS services..."
for s in "${SERVICES[@]}"; do
  if systemctl list-unit-files | grep -q "^${s}.service"; then
    sudo systemctl enable "${s}" >/dev/null 2>&1 || true
    sudo systemctl restart "${s}" && echo "  started ${s}" || echo "  [WARN] ${s} failed"
  else
    echo "  [skip] ${s} not installed"
  fi
done

# Some packaging uses open5gs-sgwu vs open5gs-sgwud
for alt in open5gs-sgwu open5gs-upf; do
  if systemctl list-unit-files | grep -q "^${alt}.service"; then
    sudo systemctl enable --now "${alt}" || true
  fi
done

sleep 2
echo "[EPC] Service status:"
systemctl --no-pager --type=service 'open5gs-*' 2>/dev/null | head -n 40 || true
echo "[EPC] S1AP / GTP sockets:"
ss -Slnp 2>/dev/null | grep 36412 || ss -lnp | grep 36412 || true
ss -ulnp | grep 2152 || true
