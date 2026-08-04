#!/usr/bin/env bash
# Install Open5GS from official PPA (Ubuntu 22.04) with source fallback notes
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "[EPC] Adding Open5GS PPA and installing packages..."
sudo apt-get update -y
sudo apt-get install -y software-properties-common

# Official Open5GS packages
if ! apt-cache show open5gs >/dev/null 2>&1; then
  sudo add-apt-repository -y ppa:open5gs/latest || true
  sudo apt-get update -y
fi

sudo apt-get install -y open5gs || {
  echo "[EPC][WARN] apt install open5gs failed — attempting meson source build helper..."
  sudo "$(dirname "$0")/helpers/build_open5gs_from_source.sh"
}

# WebUI optional
sudo apt-get install -y open5gs-webui || true

echo "[EPC] Open5GS binaries:"
command -v open5gs-mmed || ls /usr/bin/open5gs-* | head
open5gs-mmed --help 2>&1 | head -n 2 || true
echo "[EPC] Install step complete."
