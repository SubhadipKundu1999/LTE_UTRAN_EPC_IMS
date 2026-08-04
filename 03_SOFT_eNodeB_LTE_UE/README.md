# 03 — Soft eNodeB + LTE UE (srsRAN) — Machine 3

Ubuntu **22.04 LTS** host that runs a **software eNodeB** and **software LTE UE** using [srsRAN 4G](https://github.com/srsran/srsRAN_4G) over **ZMQ virtual RF** (no SDR required for lab bring-up).

## Role

| Component | Binary | Purpose |
|-----------|--------|---------|
| Soft eNodeB | `srsenb` | S1 to Open5GS MME; radio toward UE |
| Soft UE | `srsue` | Attach, get internet + IMS PDN, SIP client path |

Default IP: **192.168.100.30**

## Architecture on this machine

```
┌─────────────────────────────────────────────┐
│  Machine 3 (RAN)                            │
│                                             │
│   srsUE  <── ZMQ RF ──>  srsENB             │
│    |                       |                │
│    | PDN IPs               | S1AP / GTP-U   │
│    v                       v                │
│  TUN (ue)            EPC 192.168.100.20     │
└─────────────────────────────────────────────┘
```

ZMQ ports (default): TX `2000` / RX `2001` (cross-connected between eNB and UE).

## Prerequisites

- Ubuntu 22.04 LTS, static IP `192.168.100.30/24`
- Build tools (script installs)
- EPC Machine 2 already running (MME + UPF)
- Matching PLMN **001/01**, TAC **1**, IMSI/Ki/OPc from `lab_network.env`

## Quick install

```bash
cd /opt/LTE_UTRAN_EPC_IMS
source shared/ip_plan/lab_network.env
sudo shared/scripts/sync_hosts.sh

cd 03_SOFT_eNodeB_LTE_UE
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_build_srsran.sh
sudo ./scripts/03_configure_ran.sh
sudo ./scripts/04_start_enb.sh          # terminal A
sudo ./scripts/05_start_ue.sh           # terminal B
sudo ./scripts/06_verify_attach.sh
```

## USIM values (must match Open5GS)

| Field | Value |
|-------|-------|
| IMSI | `001010000000001` |
| Ki | `465B5CE8B199B49FAA5F0A2EE238A6BC` |
| OPc | `E8ED289DEBA952E4283B54E88E6183CA` |
| APN | `internet` (+ `ims` via network) |

## After attach — IMS check

```bash
# On UE TUN, confirm PDN addresses
ip addr show
ping -c 2 8.8.8.8          # via internet APN if NAT enabled on EPC
# SIP REGISTER toward P-CSCF (example with pjsua / sip client)
# P-CSCF = 192.168.100.10  domain = ims.mnc001.mcc001.3gppnetwork.org
```

Helper:

```bash
./scripts/07_ims_register_test.sh
```

## Optional: real SDR

Configs include comments for UHD/bladeRF. For ZMQ lab mode leave `device_name = zmq`.

## Directory layout

```
03_SOFT_eNodeB_LTE_UE/
├── README.md
├── scripts/
├── configs/srsenb/
├── configs/srsue/
└── docs/
```

## Integration checklist

- [ ] eNB `mme_addr = 192.168.100.20`
- [ ] eNB `mcc/mnc/tac` match MME
- [ ] UE USIM matches HSS subscriber
- [ ] SCTP 36412 open EPC←RAN
- [ ] After RRC connected: check MME UE context / `journalctl -u open5gs-mmed`
