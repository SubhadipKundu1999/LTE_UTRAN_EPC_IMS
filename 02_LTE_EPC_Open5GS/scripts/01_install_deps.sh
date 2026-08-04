#!/usr/bin/env bash
# Dependencies for Open5GS on Ubuntu 22.04 LTS
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "[EPC] Installing dependencies..."
sudo apt-get update -y
sudo apt-get install -y \
  ca-certificates curl gnupg software-properties-common \
  python3-pip python3-setuptools python3-wheel \
  ninja-build build-essential flex bison git cmake meson \
  libsctp-dev libgnutls28-dev libgcrypt-dev libssl-dev \
  libidn11-dev libmongoc-dev libbson-dev libyaml-dev \
  libnghttp2-dev libmicrohttpd-dev libcurl4-gnutls-dev \
  libtalloc-dev libsystemd-dev \
  mongodb net-tools iproute2 iptables iptables-persistent \
  tcpdump wireshark-common jq

# Prefer MongoDB from Ubuntu if package name differs
sudo apt-get install -y mongodb || sudo apt-get install -y mongodb-server || true
sudo apt-get install -y mongodb-org || true

echo "[EPC] Enabling IPv4 forwarding..."
sudo sysctl -w net.ipv4.ip_forward=1
echo "net.ipv4.ip_forward=1" | sudo tee /etc/sysctl.d/99-open5gs-ipforward.conf >/dev/null

echo "[EPC] Dependencies ready."
