#!/usr/bin/env bash
# Install base packages for Kamailio IMS on Ubuntu 22.04 LTS
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

echo "[IMS] Updating apt and installing dependencies..."
sudo apt-get update -y
sudo apt-get install -y \
  build-essential git curl wget gnupg2 ca-certificates \
  mariadb-server mariadb-client libmariadb-dev \
  default-libmysqlclient-dev \
  bison flex \
  libssl-dev libcurl4-openssl-dev libxml2-dev \
  libpcre3-dev libjansson-dev libhiredis-dev \
  libunistring-dev libmnl-dev \
  pkg-config python3 python3-pip \
  bind9 bind9utils dnsutils \
  sngrep tcpdump net-tools iproute2 \
  jq sqlite3

echo "[IMS] Ensuring MariaDB is running..."
sudo systemctl enable --now mariadb

echo "[IMS] Dependencies installed."
