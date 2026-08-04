#!/usr/bin/env bash
# Clone and build srsRAN_4G (eNB + UE) with ZMQ support
set -euo pipefail

SRC_DIR="/usr/local/src/srsRAN_4G"
PREFIX="/usr/local"

if [[ ! -d "${SRC_DIR}/.git" ]]; then
  sudo mkdir -p /usr/local/src
  sudo git clone https://github.com/srsran/srsRAN_4G.git "${SRC_DIR}"
fi

cd "${SRC_DIR}"
sudo git fetch --tags
# Prefer a stable-ish branch/tag; fall back to HEAD
sudo git checkout master 2>/dev/null || true

sudo rm -rf build
sudo mkdir build && cd build
sudo cmake \
  -DENABLE_WERROR=OFF \
  -DUSE_LTE_RATES=ON \
  -DENABLE_ZEROMQ=ON \
  -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
  ../

sudo make -j"$(nproc)"
sudo make install
sudo ldconfig

# Install default configs if missing
if [[ ! -d /root/.config/srsran ]] && [[ -d ../srsran ]]; then
  sudo mkdir -p /root/.config/srsran
fi

echo "[RAN] Installed:"
command -v srsenb
command -v srsue
srsenb --version 2>/dev/null || true
echo "[RAN] Build complete."
