#!/usr/bin/env bash
# Build dependencies for srsRAN 4G on Ubuntu 22.04
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "[RAN] Installing dependencies..."
sudo apt-get update -y
sudo apt-get install -y \
  build-essential cmake libfftw3-dev libmbedtls-dev libboost-program-options-dev \
  libconfig++-dev libsctp-dev libzmq3-dev libtool autoconf \
  git pkg-config libpcsclite-dev swig libuhd-dev uhd-host \
  python3-pip net-tools iproute2 tcpdump jq \
  libsoapysdr-dev soapysdr-tools

# Optional SIP test client
sudo apt-get install -y sip-tester || true
sudo apt-get install -y pjsua || sudo apt-get install -y pjsip-utils || true

echo "[RAN] Dependencies installed."
