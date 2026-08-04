#!/usr/bin/env bash
# Fallback: build Open5GS from source on Ubuntu 22.04
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

BUILD_DIR="/usr/local/src/open5gs"
sudo mkdir -p /usr/local/src
if [[ ! -d "${BUILD_DIR}/.git" ]]; then
  sudo git clone https://github.com/open5gs/open5gs.git "${BUILD_DIR}"
fi
cd "${BUILD_DIR}"
sudo meson build --prefix=/usr
sudo ninja -C build
sudo ninja -C build install
sudo ldconfig

# Install configs if missing
if [[ ! -d /etc/open5gs ]]; then
  sudo mkdir -p /etc/open5gs
  sudo cp -r "${BUILD_DIR}/configs/"*.yaml /etc/open5gs/ 2>/dev/null || \
    sudo cp -r "${BUILD_DIR}/build/configs/"*.yaml /etc/open5gs/ || true
fi

echo "[EPC] Source build installed to /usr"
