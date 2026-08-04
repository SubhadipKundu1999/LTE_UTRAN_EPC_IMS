#!/usr/bin/env bash
# Install Kamailio from Ubuntu packages (22.04) + IMS-oriented modules
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

echo "[IMS] Installing Kamailio packages..."
sudo apt-get update -y
sudo apt-get install -y \
  kamailio kamailio-mysql-modules kamailio-extra-modules \
  kamailio-tls-modules kamailio-websocket-modules \
  kamailio-presence-modules kamailio-xml-modules \
  kamailio-utils-modules kamailio-lua-modules

kamailio -v || true
echo "[IMS] Kamailio installed: $(command -v kamailio)"
