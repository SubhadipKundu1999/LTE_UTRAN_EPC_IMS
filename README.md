# Two-PC LTE Lab: srsRAN (ZMQ) + Open5GS EPC + Kamailio IMS

Practical, step-by-step tutorial to build a **two physical PC** LTE + IMS lab using:

- [herlesupreeth/docker_open5gs](https://github.com/herlesupreeth/docker_open5gs) — Open5GS EPC + Kamailio IMS (Docker Compose)
- [srsRAN_4G](https://github.com/srsran/srsRAN_4G) — soft eNodeB + soft UE over **ZMQ** (no SDR)

This is **not** a copy of the upstream README. It adapts that repository specifically for a **split-host** topology and explains *why* each change is required.

> **Upstream credit:** configuration filenames, Docker service names, `.env` variables, compose files, and default subscriber crypto values below are taken from `docker_open5gs`. Where something cannot be confirmed from the repository, this tutorial states: **This must be verified before continuing.**

---

## Table of contents

1. [Final architecture](#1-final-architecture)
2. [Network topology](#2-network-topology)
3. [IP addressing plan](#3-ip-addressing-plan)
4. [Prerequisites](#4-prerequisites)
5. [PC-1 preparation](#5-pc-1-preparation)
6. [PC-2 preparation](#6-pc-2-preparation)
7. [Clone the docker_open5gs repository](#7-clone-the-docker_open5gs-repository)
8. [Required Docker images](#8-required-docker-images)
9. [Building the Docker images](#9-building-the-docker-images)
10. [Open5GS EPC configuration](#10-open5gs-epc-configuration)
11. [Subscriber configuration](#11-subscriber-configuration)
12. [APN configuration](#12-apn-configuration)
13. [IMS APN configuration](#13-ims-apn-configuration)
14. [Kamailio IMS configuration](#14-kamailio-ims-configuration)
15. [DNS configuration required for IMS](#15-dns-configuration-required-for-ims)
16. [PC-1 srsRAN installation](#16-pc-1-srsran-installation)
17. [ZMQ installation/configuration](#17-zmq-installationconfiguration)
18. [srsRAN eNodeB configuration](#18-srsran-enodeb-configuration)
19. [srsRAN UE configuration](#19-srsran-ue-configuration)
20. [Connecting eNodeB on PC-1 to MME on PC-2](#20-connecting-enodeb-on-pc-1-to-mme-on-pc-2)
21. [Connecting UE → eNodeB → EPC](#21-connecting-ue--enodeb--epc)
22. [Testing LTE attach](#22-testing-lte-attach)
23. [Testing Internet/data connectivity](#23-testing-internetdata-connectivity)
24. [IMS registration](#24-ims-registration)
25. [Testing SIP/VoLTE](#25-testing-sipvolte)
26. [Packet capture and troubleshooting](#26-packet-capture-and-troubleshooting)
27. [Common errors and fixes](#27-common-errors-and-fixes)
28. [Complete startup sequence](#28-complete-startup-sequence)
29. [Complete shutdown sequence](#29-complete-shutdown-sequence)
30. [Final verification checklist](#30-final-verification-checklist)

---

## Your fixed lab IPs

| Role | Host | Physical LAN IP |
|------|------|-----------------|
| **PC-2** — Open5GS EPC + Kamailio IMS (Docker) | EPC/IMS host | `10.195.138.20` |
| **PC-1** — srsRAN eNodeB + srsRAN UE (ZMQ) | RAN/UE host | `10.195.138.30` |

If your NICs use different addresses, substitute everywhere — but keep the same roles.

---

## 1. Final architecture

```
PC-1 (10.195.138.30)                         PC-2 (10.195.138.20)
┌─────────────────────────────┐              ┌──────────────────────────────────────┐
│  srsUE  (soft UE)           │              │  Docker Compose: 4g-volte-deploy.yaml │
│     ↕ ZMQ (IQ samples)      │              │                                      │
│  srsENB (soft eNodeB)       │   S1AP/SCTP  │  MME ── HSS (Open5GS)                │
│     │                       │─────────────▶│  SGWC / SGWU                         │
│     │ GTP-U (UDP/2152)      │   over LAN   │  SMF (PGW-C) / UPF (PGW-U) / PCRF    │
│     └───────────────────────┼─────────────▶│  WebUI / MongoDB                     │
│                             │              │           │                          │
│  No SDR — RF via ZeroMQ     │              │           │ Gx / Rx / IMS APN         │
│                             │              │           ▼                          │
│                             │              │  Kamailio P-CSCF → I-CSCF → S-CSCF   │
│                             │              │  pyHSS (IMS HSS / Diameter Cx)       │
│                             │              │  MySQL + BIND9 (IMS DNS) + rtpengine │
└─────────────────────────────┘              └──────────────────────────────────────┘
```

### Control / user plane paths

1. **Attach (NAS over S1AP)**  
   `srsUE --(ZMQ)--> srsENB --(SCTP/36412)--> MME --(Diameter)--> Open5GS HSS`

2. **Data (internet APN)**  
   `UE TUN --(GTP-U)--> eNB --(GTP-U to SGWU_ADVERTISE_IP)--> SGWU → UPF(ogstun) → NAT → Internet`

3. **IMS / VoLTE signalling**  
   `UE IMS PDN --(GTP-U)--> eNB --> SGWU → UPF(ogstun2) → P-CSCF → I-CSCF → S-CSCF`  
   S-CSCF authenticates via **Diameter Cx** to **pyHSS**.

### Same-host assumptions in upstream `docker_open5gs` (critical)

The default single-host design assumes **eNB + EPC + IMS share one Docker network** (`docker_open5gs_default`, `172.22.0.0/24`).

| Assumption | Why it breaks on two PCs | Fix in this tutorial |
|------------|--------------------------|----------------------|
| `MME_IP=172.22.0.9` reachable from eNB | Docker-internal; **not** reachable from PC-1 | Publish SCTP `36412` on PC-2; set eNB `mme_addr` / `.env` `MME_IP` to `10.195.138.20` |
| `SGWU_ADVERTISE_IP=172.22.0.6` | eNB would send GTP-U into an unreachable Docker IP | Set `SGWU_ADVERTISE_IP=10.195.138.20` and publish UDP `2152` |
| `srsenb_zmq.yaml` joins `docker_open5gs_default` | That network exists only on PC-2 | On PC-1 use `network_mode: host` (or native srsRAN) |
| ZMQ `SRS_ENB_IP` / `SRS_UE_IP` are Docker IPs | Fine only when both containers share one bridge | On PC-1 set both to host-reachable addresses (here `10.195.138.30`) |
| MME/SGWU port mappings commented out | Needed only for external RAN | Uncomment in `4g-volte-deploy.yaml` on PC-2 |

Upstream documents this under **Multihost setup configuration → 4G deployment** in its README. This tutorial expands that path for **ZMQ eNB+UE on a second PC**.

---

## 2. Network topology

```
                    LAB LAN  10.195.138.0/24
         ┌──────────────────────┴──────────────────────┐
         │                                             │
         ▼                                             ▼
  PC-1  10.195.138.30                           PC-2  10.195.138.20
  ┌─────────────────────┐                       ┌─────────────────────────────┐
  │ host network        │                       │ Docker bridge               │
  │                     │   S1AP :36412/sctp    │ docker_open5gs_default      │
  │ srsenb ◄──ZMQ──► ue │──────────────────────▶│ 172.22.0.0/24               │
  │ bind  .30           │   GTP-U :2152/udp     │ MME .9  published → host    │
  │                     │──────────────────────▶│ SGWU .6 advertised as .20   │
  └─────────────────────┘                       │ P-CSCF .21 (IMS APN path)   │
                                                └─────────────────────────────┘
```

### How the eNodeB reaches the MME across two machines

Docker container IP `172.22.0.9` (**MME_IP**) is **not** automatically reachable from PC-1.

Required path:

1. On PC-2, Docker publishes host port **`36412/sctp` → mme container**.
2. On PC-1, eNB sets `mme_addr = 10.195.138.20` (PC-2 LAN IP).
3. SCTP handshake: `10.195.138.30 → 10.195.138.20:36412` → DNAT into `172.22.0.9:36412`.

GTP-U return path:

1. SGWU advertises **`SGWU_ADVERTISE_IP=10.195.138.20`** (not `172.22.0.6`).
2. PC-2 publishes **`2152/udp`**.
3. eNB binds GTP on `10.195.138.30` so SGWU can send downlink GTP-U back to PC-1.

**Do not** point the eNB at `172.22.0.9` unless you have built a custom L2/L3 path into the Docker bridge (not covered here; not what upstream multihost recommends).

---

## 3. IP addressing plan

### Physical hosts

| Name | Address | Notes |
|------|---------|-------|
| Lab LAN | `10.195.138.0/24` | Both PCs must ping each other |
| PC-2 EPC+IMS | `10.195.138.20` | `DOCKER_HOST_IP` on PC-2 |
| PC-1 RAN+UE | `10.195.138.30` | `DOCKER_HOST_IP` / `SRS_ENB_IP` on PC-1 |

### Docker network (PC-2 only) — from upstream `.env`

| Component | Variable | Address | Reachable from PC-1? |
|-----------|----------|---------|----------------------|
| Docker subnet | `TEST_NETWORK` | `172.22.0.0/24` | **No** (internal) |
| MongoDB | `MONGO_IP` | `172.22.0.2` | No |
| Open5GS HSS | `HSS_IP` | `172.22.0.3` | No |
| PCRF | `PCRF_IP` | `172.22.0.4` | No |
| SGWC | `SGWC_IP` | `172.22.0.5` | No |
| SGWU | `SGWU_IP` | `172.22.0.6` | No directly |
| SGWU advertise | `SGWU_ADVERTISE_IP` | **`10.195.138.20`** | **Yes** (via published `2152/udp`) |
| SMF | `SMF_IP` | `172.22.0.7` | No |
| UPF | `UPF_IP` | `172.22.0.8` | No |
| MME | `MME_IP` (inside compose) | `172.22.0.9` | Via published **`36412/sctp`** on `.20` |
| IMS DNS | `DNS_IP` | `172.22.0.15` | No (used inside IMS containers) |
| MySQL | `MYSQL_IP` | `172.22.0.17` | No |
| pyHSS | `PYHSS_IP` | `172.22.0.18` | Web UI via host `:8080` |
| I-CSCF | `ICSCF_IP` | `172.22.0.19` | Via IMS APN / internal DNS |
| S-CSCF | `SCSCF_IP` | `172.22.0.20` | Via IMS APN / internal DNS |
| P-CSCF | `PCSCF_IP` | `172.22.0.21` | Via **IMS APN** user plane (not raw LAN) |
| WebUI | `WEBUI_IP` | `172.22.0.26` | Browser: `http://10.195.138.20:9999` |

### UE / RAN addresses

| Plane | Variable / meaning | Address |
|-------|--------------------|---------|
| eNodeB S1AP/GTP bind | `SRS_ENB_IP` | `10.195.138.30` |
| UE ZMQ peer | `SRS_UE_IP` | `10.195.138.30` (host mode; ports differ) |
| MME address used by eNB | `MME_IP` **on PC-1 `.env`** | `10.195.138.20` |
| ZMQ eNB TX / UE RX | TCP | `tcp://10.195.138.30:2000` |
| ZMQ UE TX / eNB RX | TCP | `tcp://10.195.138.30:2001` |
| UE internet PDN pool | `UE_IPV4_INTERNET` | `192.168.100.0/24` (gateway `.1`) |
| UE IMS PDN pool | `UE_IPV4_IMS` | `192.168.101.0/24` (gateway `.1`) |
| Example UE internet IP | assigned by SMF/UPF | typically `192.168.100.2+` |
| Example UE IMS IP | assigned by SMF/UPF | typically `192.168.101.2+` |

### PLMN / identity (must match everywhere)

| Parameter | Value (upstream `.env` defaults) |
|-----------|----------------------------------|
| MCC / MNC / TAC | `001` / `01` / `1` |
| IMSI | `001011234567895` (`UE1_IMSI`) |
| K / Ki | `8baf473f2f8fd09487cccbd7097c6862` (`UE1_KI`) |
| OP (used by srsUE config) | `11111111111111111111111111111111` (`UE1_OP`) |
| OPc (equivalent; used in many HSS examples) | `8E27B6AF0E692E750F32667A3B14605D` |
| AMF | `8000` (`UE1_AMF`) |
| Example MSISDN (README) | `9076543210` |
| IMS domain | `ims.mnc001.mcc001.3gppnetwork.org` |

> **OP vs OPc:** `srslte/ue_zmq.conf` substitutes `op = UE1_OP`. Open5GS WebUI / pyHSS examples often store **OPc**. With the `.env` K+OP above, derived OPc is `8E27B6AF0E692E750F32667A3B14605D` (matches upstream README examples). Provision **either** OP or that OPc — not a mismatched pair.

---

## 4. Prerequisites

### Both PCs

- Ubuntu **22.04+** (upstream tested setup)
- `sudo`, git, static (or reserved DHCP) LAN IPs as above
- Both PCs can `ping` each other
- Prefer disabling conflicting local MME/SIP services on the same ports

### PC-2 (EPC + IMS)

- Docker CE **≥ 22.0.5**
- Docker Compose plugin **≥ 2.14**
- CPU governor performance recommended (upstream)
- IP forwarding enabled
- Enough disk for images (multi‑GB)

### PC-1 (RAN + UE)

- Either:
  - **Option A (recommended for learning):** native `srsRAN_4G` + `libzmq` (sections 16–19), **or**
  - **Option B:** Docker image `docker_srslte` with `srsenb_zmq.yaml` / `srsue_zmq.yaml` in **host network mode**
- No SDR required for this lab

### Install common packages

**Run on:** PC-1 and PC-2  
**Directory:** any

```bash
sudo apt update
sudo apt install -y git curl wget ca-certificates gnupg lsb-release \
  iproute2 iputils-ping net-tools sctp-tools tcpdump tshark sngrep
```

**Purpose:** baseline tooling for networking and later packet captures (`sctp-tools` provides `checksctp` / useful SCTP utilities).

---

## 5. PC-1 preparation

**Run on:** PC-1  
**Directory:** any

```bash
ip addr
ip route
ping -c 3 10.195.138.20
```

**Purpose:** confirm LAN IP is `10.195.138.30` and PC-2 is reachable.

```bash
sudo sysctl -w net.ipv4.ip_forward=1
echo 'net.ipv4.ip_forward=1' | sudo tee /etc/sysctl.d/99-lte-lab.conf
```

**Purpose:** forwarding helps if you later route UE TUN traffic or use Docker host networking edge cases.

Optional firewall (UFW):

```bash
sudo ufw allow from 10.195.138.20 to any port 2152 proto udp
sudo ufw status
```

**Purpose:** allow downlink GTP-U from SGWU on PC-2 to eNB on PC-1.

---

## 6. PC-2 preparation

**Run on:** PC-2  
**Directory:** any

```bash
ip addr
ip route
ping -c 3 10.195.138.30
```

**Purpose:** confirm LAN IP is `10.195.138.20` and PC-1 is reachable.

### Install Docker (PC-2)

**Run on:** PC-2

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker "$USER"
```

**Purpose:** install Docker CE. **Log out and back in** (or reboot) so `docker` works without sudo.

Verify:

```bash
docker version
docker compose version
```

**Expected result:** Client/Server versions print; Compose v2 plugin available.

### Kernel / firewall prep (PC-2)

```bash
sudo sysctl -w net.ipv4.ip_forward=1
echo 'net.ipv4.ip_forward=1' | sudo tee /etc/sysctl.d/99-lte-lab.conf
sudo ufw disable   # upstream build instructions do this; or open ports below carefully
sudo cpupower frequency-set -g performance || true
```

**Purpose:** containers must forward UE traffic; UFW often breaks SCTP/GTP publishing; performance governor matches upstream guidance.

If you keep UFW enabled instead:

```bash
sudo ufw allow from 10.195.138.30 proto sctp to any port 36412
sudo ufw allow from 10.195.138.30 to any port 2152 proto udp
sudo ufw allow 9999/tcp
sudo ufw allow 8080/tcp
```

**Purpose:** S1AP, GTP-U, Open5GS WebUI, pyHSS Swagger.

---

## 7. Clone the docker_open5gs repository

### On PC-2 (required)

**Run on:** PC-2  
**Directory:** `/opt` (or your preferred path)

```bash
cd /opt
sudo git clone https://github.com/herlesupreeth/docker_open5gs.git
sudo chown -R "$USER":"$USER" docker_open5gs
cd /opt/docker_open5gs
```

**Purpose:** this tree contains `4g-volte-deploy.yaml`, `.env`, Open5GS configs, Kamailio IMS, DNS, and srsRAN compose files.

### On PC-1 (required if using Docker RAN; also useful for config reference)

**Run on:** PC-1  
**Directory:** `/opt`

```bash
cd /opt
sudo git clone https://github.com/herlesupreeth/docker_open5gs.git
sudo chown -R "$USER":"$USER" docker_open5gs
cd /opt/docker_open5gs
```

**Purpose:** reuse the same `.env` keys and `srslte/*.conf` templates even if you run srsRAN natively.

---

## 8. Required Docker images

For **this** two-PC 4G VoLTE lab you need:

| Image | Used for | Host |
|-------|----------|------|
| `docker_open5gs` | MME, HSS, SGWC/SGWU, SMF, UPF, PCRF, WebUI | PC-2 |
| `docker_kamailio` | P-CSCF, I-CSCF, S-CSCF, SMSC | PC-2 |
| `docker_pyhss` | IMS HSS (Cx) | PC-2 |
| `docker_mysql` | IMS databases | PC-2 |
| `docker_dns` | BIND9 IMS/EPC zones | PC-2 |
| `docker_rtpengine` | RTP media relay | PC-2 |
| `docker_osmohlr` / `docker_osmomsc` | SMS over SGs path in `4g-volte-deploy.yaml` | PC-2 |
| `mongo:6.0` | Open5GS subscriber DB | PC-2 |
| `docker_metrics` / Grafana (optional) | metrics in compose file | PC-2 |
| `docker_srslte` | srsENB + srsUE (if Option B) | PC-1 |

Compose file for EPC+IMS: **`4g-volte-deploy.yaml`**.

---

## 9. Building the Docker images

You may **pull pre-built images** (faster) or **build from source**.

### 9.1 Pull pre-built images (PC-2)

**Run on:** PC-2  
**Directory:** `/opt/docker_open5gs`

```bash
docker pull ghcr.io/herlesupreeth/docker_open5gs:master
docker tag  ghcr.io/herlesupreeth/docker_open5gs:master docker_open5gs

docker pull ghcr.io/herlesupreeth/docker_kamailio:master
docker tag  ghcr.io/herlesupreeth/docker_kamailio:master docker_kamailio

docker pull ghcr.io/herlesupreeth/docker_pyhss:master
docker tag  ghcr.io/herlesupreeth/docker_pyhss:master docker_pyhss

docker pull ghcr.io/herlesupreeth/docker_mysql:master
docker tag  ghcr.io/herlesupreeth/docker_mysql:master docker_mysql

docker pull ghcr.io/herlesupreeth/docker_osmohlr:master
docker tag  ghcr.io/herlesupreeth/docker_osmohlr:master docker_osmohlr

docker pull ghcr.io/herlesupreeth/docker_osmomsc:master
docker tag  ghcr.io/herlesupreeth/docker_osmomsc:master docker_osmomsc

docker pull ghcr.io/herlesupreeth/docker_grafana:master
docker tag  ghcr.io/herlesupreeth/docker_grafana:master docker_grafana

docker pull ghcr.io/herlesupreeth/docker_metrics:master
docker tag  ghcr.io/herlesupreeth/docker_metrics:master docker_metrics
```

**Purpose:** tag images exactly as compose files expect (`image: docker_open5gs`, etc.).

DNS/rtpengine are often **built** by compose (`build: ./dns`, `build: ./rtpengine`). Build them with:

```bash
docker compose -f 4g-volte-deploy.yaml build dns rtpengine mysql pyhss osmohlr osmomsc metrics
```

### 9.2 Or build from source (PC-2)

**Run on:** PC-2  
**Directory:** `/opt/docker_open5gs`

```bash
cd /opt/docker_open5gs/base
docker build --no-cache --force-rm -t docker_open5gs .

cd /opt/docker_open5gs/ims_base
docker build --no-cache --force-rm -t docker_kamailio .

cd /opt/docker_open5gs
set -a
source .env
set +a
docker compose -f 4g-volte-deploy.yaml build
```

**Purpose:** compile Open5GS and Kamailio base images, then build remaining services defined in the VoLTE compose file.

### 9.3 RAN image (only if Option B on PC-1)

**Run on:** PC-1

```bash
docker pull ghcr.io/herlesupreeth/docker_srslte:master
docker tag  ghcr.io/herlesupreeth/docker_srslte:master docker_srslte
```

Or build:

```bash
cd /opt/docker_open5gs/srslte
docker build --no-cache --force-rm -t docker_srslte .
```

---

## 10. Open5GS EPC configuration

All Open5GS runtime YAML files under `mme/`, `sgwu/`, `smf/`, etc. use **placeholders** replaced by `*_init.sh` from `.env`. You normally edit **`.env`** and **compose port mappings**, not every YAML by hand.

### 10.1 Edit `.env` on PC-2

**File path:** `/opt/docker_open5gs/.env`

| Parameter | Original (repo default) | Required value (this lab) | Reason |
|-----------|-------------------------|---------------------------|--------|
| `DOCKER_HOST_IP` | `192.168.1.223` | `10.195.138.20` | Host LAN IP of EPC+IMS; WebUI/docs URLs |
| `SGWU_ADVERTISE_IP` | `172.22.0.6` | `10.195.138.20` | eNB on PC-1 must send GTP-U to a **LAN-reachable** address |
| `MCC` / `MNC` / `TAC` | `001` / `01` / `1` | keep | Must match eNB/UE |
| `UE_IPV4_INTERNET` | `192.168.100.0/24` | keep (or any free range) | UE internet APN pool |
| `UE_IPV4_IMS` | `192.168.101.0/24` | keep (or any free range) | UE IMS APN pool |
| `MME_IP` | `172.22.0.9` | **keep `172.22.0.9` on PC-2** | Container address inside Docker network |
| `TEST_NETWORK` | `172.22.0.0/24` | keep | Docker bridge subnet |

**Run on:** PC-2  
**Directory:** `/opt/docker_open5gs`

```bash
cd /opt/docker_open5gs
sed -i 's/^DOCKER_HOST_IP=.*/DOCKER_HOST_IP=10.195.138.20/' .env
sed -i 's/^SGWU_ADVERTISE_IP=.*/SGWU_ADVERTISE_IP=10.195.138.20/' .env
grep -E '^(DOCKER_HOST_IP|SGWU_ADVERTISE_IP|MCC|MNC|TAC|MME_IP|SGWU_IP|UE_IPV4_)' .env
```

**Purpose:** apply multihost EPC settings recommended by upstream; verify values.

### 10.2 Publish S1AP and GTP-U on PC-2

**File path:** `/opt/docker_open5gs/4g-volte-deploy.yaml`

**MME — original (commented):**

```yaml
    # ports:
    #   - "36412:36412/sctp"
```

**Required:**

```yaml
    ports:
      - "36412:36412/sctp"
```

**Reason:** PC-1 eNB must reach MME S1AP on the **host** IP.

**SGWU — original (commented):**

```yaml
    # ports:
    #   - "2152:2152/udp"
```

**Required:**

```yaml
    ports:
      - "2152:2152/udp"
```

**Reason:** PC-1 eNB must send/receive GTP-U to/from SGWU via the host IP advertised in `SGWU_ADVERTISE_IP`.

**Run on:** PC-2  
**Directory:** `/opt/docker_open5gs`

```bash
# Uncomment the published ports (idempotent-ish with care — review the file after)
python3 - <<'PY'
from pathlib import Path
p = Path('4g-volte-deploy.yaml')
t = p.read_text()
t = t.replace('    # ports:\n    #   - "36412:36412/sctp"',
              '    ports:\n      - "36412:36412/sctp"', 1)
t = t.replace('    # ports:\n    #   - "2152:2152/udp"',
              '    ports:\n      - "2152:2152/udp"', 1)
p.write_text(t)
print('Updated 4g-volte-deploy.yaml — verify mme/sgwu ports sections!')
PY
grep -n '36412\|2152' 4g-volte-deploy.yaml | head -40
```

**Purpose:** enable the exact multihost port publishing upstream describes. **Manually open the file and confirm** only the `mme` and `sgwu` sections changed.

### 10.3 Important MME / SGWU template blocks (for understanding)

**File:** `mme/mme.yaml` (placeholders replaced at container start):

```yaml
mme:
    s1ap:
      server:
        - dev: MME_IF          # becomes container default IF
    gtpc:
      client:
        sgwc:
          - address: SGWC_IP   # 172.22.0.5
        smf:
          - address: SMF_IP    # 172.22.0.7
    gummei:
      - plmn_id:
          mcc: MCC             # 001
          mnc: MNC             # 01
    tai:
      - plmn_id:
          mcc: MCC
          mnc: MNC
        tac: TAC               # 1
```

**File:** `sgwu/sgwu.yaml`:

```yaml
sgwu:
    gtpu:
      server:
        - address: SGWU_IP                 # bind inside Docker: 172.22.0.6
          advertise: SGWU_ADVERTISE_IP     # MUST be 10.195.138.20 for multihost
```

You do **not** change these YAML placeholders manually if `.env` + init scripts are correct.

### 10.4 Start EPC + IMS on PC-2

**Run on:** PC-2  
**Directory:** `/opt/docker_open5gs`

```bash
cd /opt/docker_open5gs
docker compose -f 4g-volte-deploy.yaml up -d
docker compose -f 4g-volte-deploy.yaml ps
docker ps
```

**Purpose:** start MongoDB, Open5GS EPC, Kamailio IMS, pyHSS, DNS, etc.

**Expected result:** containers `mme`, `hss`, `sgwc`, `sgwu`, `smf`, `upf`, `pcrf`, `pcscf`, `icscf`, `scscf`, `pyhss`, `dns`, `mysql`, `webui`, … are `Up`.

**If it fails, check…**

```bash
docker compose -f 4g-volte-deploy.yaml logs --tail=100 mme
docker compose -f 4g-volte-deploy.yaml logs --tail=100 sgwu
ss -lntup | grep -E '9999|8080|2152'
ss -ln | grep 36412 || sudo ss -ln | grep 36412
```

> **SCTP listen check:** `ss` may show SCTP separately. Also: `sudo tcpdump -ni any sctp port 36412` while starting the eNB later.

---

## 11. Subscriber configuration

You must provision the **same** IMSI/K/OP(OPc) in:

1. Open5GS HSS (LTE attach) — via WebUI or `open5gs-dbctl`
2. srsUE USIM section
3. pyHSS (IMS) — for VoLTE registration
4. OsmoHLR (optional, SMS over SGs in this compose)

### 11.1 One complete example subscriber (works across srsUE → Open5GS → Kamailio/pyHSS)

| Field | Value | Where it must match |
|-------|-------|---------------------|
| IMSI | `001011234567895` | srsUE `imsi`, Open5GS HSS, pyHSS AUC/subscriber |
| MCC / MNC | `001` / `01` | `.env`, eNB, MME TAI/GUMMEI |
| K | `8baf473f2f8fd09487cccbd7097c6862` | srsUE `k`, Open5GS, pyHSS |
| OP | `11111111111111111111111111111111` | srsUE `op` (`.env` `UE1_OP`) |
| OPc | `8E27B6AF0E692E750F32667A3B14605D` | Open5GS/pyHSS if provisioning OPc instead of OP |
| AMF | `8000` | Open5GS / pyHSS |
| MSISDN | `9076543210` | Open5GS (optional), pyHSS, OsmoHLR |
| APN | `internet` | srsUE `[nas] apn`, Open5GS subscriber APN list |
| IMS APN | `ims` | Open5GS + pyHSS APN list |
| IMS private ID | `001011234567895@ims.mnc001.mcc001.3gppnetwork.org` | pyHSS / S-CSCF |
| IMS public ID | `sip:9076543210@ims.mnc001.mcc001.3gppnetwork.org` | pyHSS IMS subscriber |
| S-CSCF | `sip:scscf.ims.mnc001.mcc001.3gppnetwork.org:6060` | pyHSS `ims_subscriber` |

> Upstream README provisioning examples sometimes use IMSI `001010123456790`. Prefer **`UE1_IMSI` from `.env`** (`001011234567895`) so Docker srsUE substitution matches without editing `ue_zmq.conf` by hand.

### 11.2 Provision Open5GS HSS (WebUI)

**Run on:** any machine with a browser  
Open: `http://10.195.138.20:9999`

```
Username: admin
Password: 1423
```

Add subscriber:

- IMSI: `001011234567895`
- MSISDN: `9076543210`
- AMF: `8000`
- K: `8baf473f2f8fd09487cccbd7097c6862`
- OPC: `8E27B6AF0E692E750F32667A3B14605D`  
  *(or enter OP `1111…` if the UI field is OP — do not mix incorrect OPc)*

### 11.3 Or provision via CLI

**Run on:** PC-2  
**Directory:** `/opt/docker_open5gs`

```bash
docker exec -it webui misc/db/open5gs-dbctl add_ue_with_apn \
  001011234567895 \
  8baf473f2f8fd09487cccbd7097c6862 \
  8E27B6AF0E692E750F32667A3B14605D \
  internet

docker exec -it webui misc/db/open5gs-dbctl update_apn \
  001011234567895 ims 0
```

**Purpose:** create UE with internet APN, then add IMS APN.  
**This must be verified before continuing** if your image’s `open5gs-dbctl` subcommands differ — run:

```bash
docker exec -it webui misc/db/open5gs-dbctl 2>&1 | head -50
```

### 11.4 OsmoHLR (SMS path; recommended for full compose)

**Run on:** PC-2

```bash
telnet 172.22.0.32 4258
```

Inside OsmoHLR:

```
enable
subscriber imsi 001011234567895 create
subscriber imsi 001011234567895 update msisdn 9076543210
```

**Purpose:** map IMSI↔MSISDN for the Osmocom SMS components included in `4g-volte-deploy.yaml`.

---

## 12. APN configuration

### Internet APN (`internet`)

Defined in:

- **SMF** `smf/smf_4g.yaml` → `dnn: internet` with `UE_IPV4_INTERNET`
- **UPF** `upf/upf.yaml` → same subnet on `ogstun` (`UPF_INTERNET_APN_IF_NAME`)
- **Subscriber** profile (section 11)
- **srsUE** `[nas] apn = internet`

SMF also sets DNS servers from `SMF_DNS1` / `SMF_DNS2` (defaults `8.8.8.8` / `8.8.4.4`).

UPF init enables NAT for the internet pool (except traffic to `PCSCF_IP`) via `upf/tun_if.py`.

---

## 13. IMS APN configuration

### IMS APN (`ims`)

| Piece | Repository mechanism |
|-------|----------------------|
| DNN/APN name | `ims` in `smf_4g.yaml` / `upf.yaml` |
| UE pool | `UE_IPV4_IMS` → default `192.168.101.0/24` |
| TUN | `ogstun2` (`UPF_IMS_APN_IF_NAME`) |
| NAT | **disabled** for IMS TUN (`--nat_rule 'no'`) so UE can reach P-CSCF `172.22.0.21` |
| P-CSCF discovery | SMF PCO list `p-cscf: [ PCSCF_IP ]` in `smf_4g.yaml` |

Relevant SMF block (`smf/smf_4g.yaml`):

```yaml
    session:
      - subnet: UE_IPV4_INTERNET_APN_SUBNET
        dnn: internet
      - subnet: UE_IPV4_IMS_SUBNET
        dnn: ims
    dns:
      - SMF_DNS1
      - SMF_DNS2
    p-cscf:
      - PCSCF_IP
```

**Meaning for this lab:** after an IMS PDN is established, the UE should learn **P-CSCF = `172.22.0.21`**. SIP then rides the **IMS APN user plane** into the Docker network — the UE does **not** need a LAN route to `172.22.0.21`.

---

## 14. Kamailio IMS configuration

### IMS path

```
UE → eNB → EPC (IMS APN) → P-CSCF → I-CSCF → S-CSCF
                              │                  │
                              │ Rx (PCRF)        │ Cx (pyHSS)
                              ▼                  ▼
                            PCRF               pyHSS
```

### Services in `4g-volte-deploy.yaml`

| CSCF role | Compose service | Container | SIP ports | Diameter bind vars |
|-----------|-----------------|-----------|-----------|--------------------|
| P-CSCF | `pcscf` | `pcscf` | `5060/udp,tcp` | `PCSCF_BIND_PORT=3871` |
| I-CSCF | `icscf` | `icscf` | `4060/udp,tcp` | `ICSCF_BIND_PORT=3869` |
| S-CSCF | `scscf` | `scscf` | `6060/udp,tcp` | `SCSCF_BIND_PORT=3870` |
| IMS HSS | `pyhss` | `pyhss` | REST `:8080` | `PYHSS_BIND_PORT=3875` |

Configs live under `pcscf/`, `icscf/`, `scscf/` and are templated by `*_init.sh` using `.env` (IPs + `IMS_DOMAIN`).

Example P-CSCF listen (`pcscf/pcscf.cfg`):

```
listen=udp:PCSCF_IP:5060
listen=tcp:PCSCF_IP:5060
alias=pcscf.IMS_DOMAIN
```

For MCC=001 MNC=01 → `pcscf.ims.mnc001.mcc001.3gppnetwork.org`.

**Usually you do not rewrite Kamailio configs for this two-PC lab** if EPC+IMS stay co-located on PC-2 (recommended). The multihost problem is **RAN↔MME/SGWU**, not splitting IMS across hosts.

### Provision IMS subscriber in pyHSS

**Run on:** browser → `http://10.195.138.20:8080/docs/`

Follow upstream README order:

1. **Create APNs** `internet` and `ims` (once).
2. **Create AUC** with IMSI/K/OPc/AMF.
3. **Create SUBSCRIBER** linking AUC + APN IDs + MSISDN.
4. **Create IMS SUBSCRIBER** with S-CSCF pointing at your realm.

Example IMS subscriber payload (adjust IDs from prior responses):

```json
{
  "imsi": "001011234567895",
  "msisdn": "9076543210",
  "sh_profile": "string",
  "scscf_peer": "scscf.ims.mnc001.mcc001.3gppnetwork.org",
  "msisdn_list": "[9076543210]",
  "ifc_path": "default_ifc.xml",
  "scscf": "sip:scscf.ims.mnc001.mcc001.3gppnetwork.org:6060",
  "scscf_realm": "ims.mnc001.mcc001.3gppnetwork.org"
}
```

**Purpose:** S-CSCF can retrieve authentication vectors / user data over Diameter Cx from pyHSS during SIP REGISTER.

---

## 15. DNS configuration required for IMS

**Service:** `dns` container (`docker_dns`)  
**Templates:** `dns/ims_zone`, `dns/epc_zone`, `dns/named.conf`  
**Init:** `dns/dns_init.sh` substitutes `IMS_DOMAIN`, `PCSCF_IP`, `ICSCF_IP`, `SCSCF_IP`, …

Published records (conceptually):

| Name | Type | Target |
|------|------|--------|
| `pcscf.ims.mnc001.mcc001.3gppnetwork.org` | A | `PCSCF_IP` (`172.22.0.21`) |
| `icscf…` | A | `ICSCF_IP` |
| `scscf…` | A | `SCSCF_IP` |
| NAPTR/SRV | SIP | ports 5060 / 4060 / 6060 |

Kamailio containers start with `dns: ${DNS_IP}` so CSCF resolution stays inside Docker.

**Verify on PC-2:**

```bash
docker exec -it dns dig @127.0.0.1 pcscf.ims.mnc001.mcc001.3gppnetwork.org +short
docker exec -it dns dig @127.0.0.1 NAPTR ims.mnc001.mcc001.3gppnetwork.org +short
```

**Expected result:** `172.22.0.21` and NAPTR/SRV data.

---

## 16. PC-1 srsRAN installation

Two supported approaches.

### Option A — Native srsRAN_4G (matches sections 17–19 closely)

**Run on:** PC-1

```bash
sudo apt update
sudo apt install -y cmake make gcc g++ pkg-config libfftw3-dev \
  libmbedtls-dev libboost-program-options-dev libconfig++-dev libsctp-dev \
  libzmq3-dev libboost-system-dev libboost-thread-dev libboost-test-dev \
  net-tools iproute2 git
```

**Purpose:** build dependencies; **`libzmq3-dev` is mandatory** for ZMQ RF.

```bash
cd /opt
sudo git clone https://github.com/srsran/srsRAN_4G.git
sudo chown -R "$USER":"$USER" srsRAN_4G
cd /opt/srsRAN_4G
mkdir build && cd build
cmake ..
make -j"$(nproc)"
sudo make install
sudo ldconfig
```

**Purpose:** install `srsenb` and `srsue`.

**Expected result:**

```bash
srsenb --help | head
srsue --help | head
```

### Option B — Docker `docker_srslte` on PC-1

Use images from section 9.3 and compose files `srsenb_zmq.yaml` / `srsue_zmq.yaml` with host networking (section 20).

---

## 17. ZMQ installation/configuration

ZMQ replaces the radio: eNB TX IQ samples ↔ UE RX and UE TX ↔ eNB RX over TCP.

From upstream `srslte/enb_zmq.conf` / `ue_zmq.conf` after substitution:

| Role | device_args |
|------|-------------|
| eNB | `tx_port=tcp://SRS_ENB_IP:2000,rx_port=tcp://SRS_UE_IP:2001,...` |
| UE | `tx_port=tcp://SRS_UE_IP:2001,rx_port=tcp://SRS_ENB_IP:2000,...` |

For this lab (both on PC-1 host network):

```
eNB: tx tcp://10.195.138.30:2000 , rx tcp://10.195.138.30:2001
UE:  tx tcp://10.195.138.30:2001 , rx tcp://10.195.138.30:2000
```

**Verify library on PC-1:**

```bash
dpkg -l | grep -i zmq
ldconfig -p | grep zmq
```

**Purpose:** ensure ZeroMQ is present before starting srsenb/srsue.

---

## 18. srsRAN eNodeB configuration

### 18.1 If using native srsRAN — create config directory

**Run on:** PC-1

```bash
sudo mkdir -p /etc/srsran
# Copy helper configs from the cloned docker_open5gs templates
sudo cp /opt/docker_open5gs/srslte/enb_zmq.conf /etc/srsran/enb.conf
sudo cp /opt/docker_open5gs/srslte/rb_enb_zmq.conf /etc/srsran/rb.conf
sudo cp /opt/docker_open5gs/srslte/rr_enb_zmq.conf /etc/srsran/rr.conf
sudo cp /opt/docker_open5gs/srslte/sib_enb_zmq.conf /etc/srsran/sib.conf
```

### 18.2 Parameters you must change

**File path:** `/etc/srsran/enb.conf` (from `srslte/enb_zmq.conf`)

| Parameter | Template / default meaning | Required value | Reason |
|-----------|----------------------------|----------------|--------|
| `mcc` | `MCC` | `001` | PLMN |
| `mnc` | `MNC` | `01` | PLMN |
| `mme_addr` | `MME_IP` | **`10.195.138.20`** | Multihost: MME via PC-2 LAN + published SCTP |
| `gtp_bind_addr` | `SRS_ENB_IP` | **`10.195.138.30`** | GTP-U source/bind on RAN host |
| `s1c_bind_addr` | `SRS_ENB_IP` | **`10.195.138.30`** | S1AP bind on RAN host |
| `device_name` | `zmq` | `zmq` | No SDR |
| ZMQ `device_args` | Docker IPs | use `.30` ports `2000/2001` | Local ZMQ on PC-1 |

**Required `[enb]` + `[rf]` block for this lab:**

```ini
[enb]
enb_id = 0x19B
mcc = 001
mnc = 01
mme_addr = 10.195.138.20
gtp_bind_addr = 10.195.138.30
s1c_bind_addr = 10.195.138.30
s1c_bind_port = 0
n_prb = 50

[rf]
tx_gain = 80
rx_gain = 40
device_name = zmq
device_args = fail_on_disconnect=true,tx_port=tcp://10.195.138.30:2000,rx_port=tcp://10.195.138.30:2001,id=enb,base_srate=23.04e6
```

**File:** `/etc/srsran/rr.conf` — ensure `tac = 1` (template has `tac = TAC`).

```bash
sudo sed -i 's/tac = TAC/tac = 1/' /etc/srsran/rr.conf
```

**Reason:** TAC must match MME `tai.tac` / `.env` `TAC=1`.

### 18.3 If using Docker eNB on PC-1

**File:** `/opt/docker_open5gs/.env` **on PC-1**

| Parameter | Required value | Reason |
|-----------|----------------|--------|
| `DOCKER_HOST_IP` | `10.195.138.30` | This host |
| `MME_IP` | `10.195.138.20` | Reach MME via LAN (init script writes this into enb.conf) |
| `SRS_ENB_IP` | `10.195.138.30` | S1/GTP + ZMQ bind |
| `SRS_UE_IP` | `10.195.138.30` | ZMQ peer |
| `MCC`/`MNC`/`TAC` | `001`/`01`/`1` | Match EPC |

**File:** `srsenb_zmq.yaml` — replace networks section with host mode (upstream multihost pattern for `srsenb.yaml`):

**Original:**

```yaml
    networks:
      default:
        ipv4_address: ${SRS_ENB_IP}
networks:
  default:
    external: true
    name: docker_open5gs_default
```

**Required on PC-1:**

```yaml
    network_mode: host
```

(remove the external `docker_open5gs_default` dependency — that bridge exists on PC-2, not PC-1).

---

## 19. srsRAN UE configuration

### Native UE config

**Run on:** PC-1

```bash
sudo cp /opt/docker_open5gs/srslte/ue_zmq.conf /etc/srsran/ue.conf
```

**File path:** `/etc/srsran/ue.conf`

| Parameter | Required value | Reason |
|-----------|----------------|--------|
| `device_name` | `zmq` | Match eNB |
| `device_args` | `tx_port=tcp://10.195.138.30:2001,rx_port=tcp://10.195.138.30:2000,id=ue,base_srate=23.04e6` | Pair with eNB ZMQ ports |
| `dl_earfcn` | `3150` | Match `rr.conf` cell |
| `op` | `11111111111111111111111111111111` | Must match HSS OP/OPc pair |
| `k` | `8baf473f2f8fd09487cccbd7097c6862` | Must match HSS |
| `imsi` | `001011234567895` | Must match HSS |
| `apn` | `internet` | Default data APN |

**Required blocks:**

```ini
[rf]
freq_offset = 0
tx_gain = 80
device_name = zmq
device_args = tx_port=tcp://10.195.138.30:2001,rx_port=tcp://10.195.138.30:2000,id=ue,base_srate=23.04e6

[rat.eutra]
dl_earfcn = 3150

[usim]
mode = soft
algo = milenage
op  = 11111111111111111111111111111111
k    = 8baf473f2f8fd09487cccbd7097c6862
imsi = 001011234567895
imei = 353490069873319

[nas]
apn = internet
apn_protocol = ipv4
```

### Docker UE on PC-1

Apply the same `.env` as section 18.3 and set `network_mode: host` in `srsue_zmq.yaml` (same rationale as eNB).

---

## 20. Connecting eNodeB on PC-1 to MME on PC-2

### Pre-flight on PC-2

```bash
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml ps mme sgwu
ping -c 2 10.195.138.30
```

### Start eNB (native)

**Run on:** PC-1  
**Directory:** `/etc/srsran`

```bash
cd /etc/srsran
sudo srsenb /etc/srsran/enb.conf
```

**Purpose:** bring up soft eNB; initiate S1 Setup toward `10.195.138.20`.

### Start eNB (Docker Option B)

**Run on:** PC-1  
**Directory:** `/opt/docker_open5gs`

```bash
docker compose -f srsenb_zmq.yaml up -d && docker container attach srsenb_zmq
```

### Expected eNB / MME result

- eNB log: **`S1 Setup completed`** (wording may be `S1 Setup Response` / completed association)
- MME log: eNB connection accepted

```bash
# PC-2
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml logs -f mme
```

### If S1 fails, check…

1. `ping 10.195.138.20` from PC-1  
2. MME port publish really active in `4g-volte-deploy.yaml`  
3. eNB `mme_addr` is **`.20`**, not `172.22.0.9`  
4. PLMN/TAC match (`.env` vs `enb.conf` / `rr.conf`)  
5. Capture: `sudo tcpdump -ni any sctp port 36412` on **both** PCs  

---

## 21. Connecting UE → eNodeB → EPC

Order matters: **MME up → eNB S1 up → then UE**.

### Start UE (native)

**Run on:** PC-1 — **second terminal**

```bash
sudo srsue /etc/srsran/ue.conf
```

### Start UE (Docker)

```bash
docker compose -f srsue_zmq.yaml up -d && docker container attach srsue_zmq
```

### What happens

1. ZMQ radio link carries PBCH/PDSCH/PUSCH IQ  
2. UE camps, RA, NAS Attach  
3. MME authenticates via Open5GS HSS  
4. Default bearer created; SGWU GTP-U session to eNB  
5. UE TUN (`tun_srsue`) gets an address from `192.168.100.0/24`

---

## 22. Testing LTE attach

**On PC-1 UE console/logs, expect:**

- `Network attach successful` (or equivalent srsUE success message)
- IP address in `192.168.100.0/24`

```bash
ip addr show tun_srsue
ip route
```

**On PC-2:**

```bash
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml logs --tail=200 mme | grep -iE 'attach|imsi|auth|accept'
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml logs --tail=100 hss
```

**If attach fails, check…**

| Symptom | Likely cause |
|---------|--------------|
| UE never syncs | ZMQ ports/IP mismatch; eNB not running |
| Auth failure | IMSI/K/OP-OPc mismatch vs HSS |
| Attach reject (PLMN/TAC) | MCC/MNC/TAC mismatch |
| No IP | SMF/UPF/APN not provisioned; check `smf`/`upf` logs |
| S1 OK but no GTP | `SGWU_ADVERTISE_IP` still Docker-internal; UDP 2152 not published |

---

## 23. Testing Internet/data connectivity

**Run on:** PC-1 (namespace / host where `tun_srsue` exists)

```bash
ping -I tun_srsue -c 4 8.8.8.8
ping -I tun_srsue -c 4 192.168.100.1
```

**Purpose:** `.1` is the APN gateway inside UPF; `8.8.8.8` tests NAT out of PC-2.

**On PC-2 UPF:**

```bash
docker exec -it upf ip addr show ogstun
docker exec -it upf iptables -t nat -L -n | head
```

**If internet ping fails but attach works…**

- Confirm `ip_forward=1` on PC-2  
- Confirm UPF NAT rules exist  
- Capture GTP-U: `sudo tcpdump -ni any udp port 2152` on both PCs  
- Check PC-2 default route / DNS from UPF namespace  

---

## 24. IMS registration

### Control-plane reality check (soft UE)

`docker_open5gs` + Kamailio IMS is proven with **COTS VoLTE UEs** (and related VoWiFi flows). **srsUE does not include a full IMS/SIP stack.**

For this lab:

1. Ensure subscriber has **IMS APN** in Open5GS + pyHSS (sections 11–14).  
2. SMF will advertise **P-CSCF `172.22.0.21`** via PCO when an IMS PDN is established.  
3. **This must be verified before continuing:** whether your srsUE build requests a second PDN (`ims`) automatically. Stock `ue_zmq.conf` sets only `apn = internet`.

Practical soft-UE approaches:

- **A.** Use a **COTS VoLTE phone** with a programmed SIM matching the subscriber (best for real IMS REGISTER).  
- **B.** After you have an IMS PDN / routable path to P-CSCF, run an external SIP client (e.g. `pjsua`) **from the UE network namespace** toward `172.22.0.21:5060`.  
- **C.** Temporary experiment: set UE `apn = ims` to force IMS pool addressing — useful for routing tests, not a full VoLTE UE emulation.

### Expected IMS REGISTER flow

```
UE SIP REGISTER
  → P-CSCF (pcscf:5060)
  → I-CSCF (4060) discovers S-CSCF
  → S-CSCF (6060) Diameter Cx to pyHSS
  → 401 challenge / AKAv1-MD5 (or configured scheme)
  → UE REGISTER with credentials
  → 200 OK
```

**Monitor on PC-2:**

```bash
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml logs -f pcscf
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml logs -f scscf
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml logs -f pyhss
docker exec -it pcscf sngrep || sudo sngrep
```

---

## 25. Testing SIP/VoLTE

Once two IMS endpoints are registered (typically two COTS UEs, or UE + test client):

1. Place a SIP INVITE call between public identities.  
2. Confirm RTP/ media via `rtpengine` container logs.  
3. Confirm dedicated bearers / Rx interaction in `pcrf` / `pcscf` logs (**This must be verified** against your exact UE capabilities).

Minimal signalling probe (does **not** replace AKA REGISTER):

**Run on:** PC-2

```bash
docker exec -it pcscf ss -lunup | grep 5060
```

**Expected result:** Kamailio listening on `172.22.0.21:5060`.

---

## 26. Packet capture and troubleshooting

### Inventory

```bash
# Either PC
docker ps
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml ps   # PC-2
ip addr
ip route
ss -lntup
ping -c 2 10.195.138.20   # from PC-1
ping -c 2 10.195.138.30   # from PC-2
```

### SCTP / S1AP

```bash
# Both PCs
sudo tcpdump -ni any sctp port 36412 -w /tmp/s1ap.pcap
# or
sudo tshark -i any -f 'sctp port 36412' -V | head
```

**Expected:** INIT/INIT-ACK/COOKIE and later S1AP payload after association.

### GTP-U

```bash
sudo tcpdump -ni any udp port 2152 -w /tmp/gtpu.pcap
```

**Expected:** traffic between `10.195.138.30` and `10.195.138.20`.

### GTP-C (MME/SMF/SGW path — on PC-2 docker network)

```bash
docker exec -it mme tcpdump -ni eth0 udp port 2123 -c 20
```

### Diameter (PC-2)

```bash
docker exec -it hss ss -lntp | grep 3868 || true
docker logs pyhss 2>&1 | tail -100
```

### SIP / IMS

```bash
sudo sngrep
# or inside pcscf container if sngrep exists there
docker compose -f /opt/docker_open5gs/4g-volte-deploy.yaml logs -f pcscf icscf scscf
```

### Stage expectations

| Stage | Expected result | If it fails, check… |
|-------|-----------------|---------------------|
| Docker up | all services healthy | `docker compose logs`, disk, `.env` syntax |
| S1 Setup | eNB connected | published `36412`, `mme_addr`, firewall, PLMN |
| Attach | UE IP on `tun_srsue` | HSS keys, APN, SMF/UPF logs |
| Data | ping `8.8.8.8` via TUN | GTP-U advertise IP, NAT, forwarding |
| IMS REGISTER | `200 OK` | pyHSS IMS sub, P-CSCF PCO, IMS PDN, DNS inside IMS |
| VoLTE call | INVITE/200 + media | rtpengine, bearers, codec/IPsec UE quirks |

---

## 27. Common errors and fixes

| Error / symptom | Fix |
|-----------------|-----|
| eNB → MME timeout to `172.22.0.9` | You left single-host addressing. Set eNB `mme_addr=10.195.138.20` and publish SCTP. |
| GTP-U toward `172.22.0.6` | Set `SGWU_ADVERTISE_IP=10.195.138.20` and publish `2152/udp`. |
| `network docker_open5gs_default not found` on PC-1 | Expected — do not attach RAN containers to PC-2’s bridge. Use `network_mode: host` or native srsRAN. |
| Auth reject | Align IMSI/K/OP-OPc; remember UE uses **OP** while HSS examples often use **OPc**. |
| ZMQ `fail_on_disconnect` / bind errors | Start eNB before UE; ensure ports `2000/2001` free; matching IPs. |
| WebUI not opening | `http://10.195.138.20:9999` — confirm `webui` port `9999:9999`. |
| IMS DNS works in containers but not on LAN | Normal — IMS DNS is Docker-internal; UE uses PCO P-CSCF IP over IMS APN. |
| SCTP silently dropped | Disable UFW or allow SCTP; some middleboxes break SCTP — use a clean L2 LAN. |

---

## 28. Complete startup sequence

### PC-2 — EPC → IMS → verify

```bash
cd /opt/docker_open5gs
docker compose -f 4g-volte-deploy.yaml up -d
docker compose -f 4g-volte-deploy.yaml ps
curl -I http://127.0.0.1:9999 || true
curl -I http://127.0.0.1:8080/docs/ || true
```

**Success signals:**

- `mme`, `sgwu`, `smf`, `upf`, `hss`, `pcscf`, `icscf`, `scscf`, `pyhss`, `dns` are Up  
- WebUI and pyHSS docs respond  
- Subscribers already provisioned (section 11 / 14)

### PC-1 — eNodeB → UE

```bash
# Terminal A
sudo srsenb /etc/srsran/enb.conf
# wait for S1 Setup completed

# Terminal B
sudo srsue /etc/srsran/ue.conf
```

**Success signals:**

- eNB: S1 association / setup completed  
- UE: attach successful + `tun_srsue` address in `192.168.100.0/24`  
- `ping -I tun_srsue 8.8.8.8` works (if WAN available on PC-2)

### Docker RAN variant on PC-1

```bash
docker compose -f srsenb_zmq.yaml up -d && docker container attach srsenb_zmq
# other terminal
docker compose -f srsue_zmq.yaml up -d && docker container attach srsue_zmq
```

---

## 29. Complete shutdown sequence

### PC-1 first (UE, then eNB)

```bash
# If native: Ctrl+C in srsue, then srsenb
# If Docker:
cd /opt/docker_open5gs
docker compose -f srsue_zmq.yaml down
docker compose -f srsenb_zmq.yaml down
```

### PC-2

```bash
cd /opt/docker_open5gs
docker compose -f 4g-volte-deploy.yaml down
# To also remove volumes (DESTROYS subscriber DB / MySQL IMS data):
# docker compose -f 4g-volte-deploy.yaml down -v
```

---

## 30. Final verification checklist

- [ ] PC-1 `10.195.138.30` ↔ PC-2 `10.195.138.20` ping OK  
- [ ] PC-2 `.env`: `DOCKER_HOST_IP=10.195.138.20`, `SGWU_ADVERTISE_IP=10.195.138.20`  
- [ ] PC-2 `4g-volte-deploy.yaml`: MME `36412/sctp` and SGWU `2152/udp` published  
- [ ] PC-2 `docker compose … ps` shows EPC + IMS healthy  
- [ ] Open5GS subscriber IMSI/K/OPc (+ `internet` & `ims` APNs)  
- [ ] pyHSS AUC + subscriber + IMS subscriber (for VoLTE)  
- [ ] PC-1 eNB `mme_addr=10.195.138.20`, binds `10.195.138.30`  
- [ ] ZMQ ports `2000/2001` paired correctly  
- [ ] UE IMSI/K/OP match HSS  
- [ ] S1 Setup completed  
- [ ] Attach successful + UE IP in `192.168.100.0/24`  
- [ ] Data ping via `tun_srsue`  
- [ ] (VoLTE) IMS PDN + SIP REGISTER `200 OK` via P-CSCF/I-CSCF/S-CSCF/pyHSS  

---

## Quick reference — who runs what

| Step | Host | Command / action |
|------|------|------------------|
| Start core | PC-2 | `docker compose -f 4g-volte-deploy.yaml up -d` |
| Provision LTE sub | PC-2 | WebUI `:9999` or `open5gs-dbctl` |
| Provision IMS sub | PC-2 | pyHSS `:8080/docs/` |
| Start eNB | PC-1 | `sudo srsenb /etc/srsran/enb.conf` |
| Start UE | PC-1 | `sudo srsue /etc/srsran/ue.conf` |
| Capture S1 | both | `tcpdump sctp port 36412` |
| Capture GTP | both | `tcpdump udp port 2152` |
| Capture SIP | PC-2 | `sngrep` / `logs pcscf` |

---

## Related docs in this repository

- Previous three-machine bare-metal lab notes: [`docs/THREE_MACHINE_BARE_METAL.md`](docs/THREE_MACHINE_BARE_METAL.md)
- Real LTE / MCX cut-over notes (if present): [`docs/SPECIAL_NOTES_REAL_LTE_MCX.md`](docs/SPECIAL_NOTES_REAL_LTE_MCX.md)

---

## License / credits

- Upstream lab orchestration: [herlesupreeth/docker_open5gs](https://github.com/herlesupreeth/docker_open5gs)
- [Open5GS](https://open5gs.org/), [Kamailio](https://www.kamailio.org/), [pyHSS](https://github.com/nickvsnetworking/pyhss), [srsRAN_4G](https://github.com/srsran/srsRAN_4G)

Upstream projects retain their own licenses. This tutorial only documents a two-PC deployment pattern using that stack.
