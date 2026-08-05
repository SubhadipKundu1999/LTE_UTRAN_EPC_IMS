# 02 — LTE EPC (Open5GS) — Machine 2

Ubuntu **22.04 LTS** host that runs the 4G Evolved Packet Core.

## Role

| NF | Open5GS daemon | Lab bind |
|----|----------------|----------|
| HSS | `open5gs-hssd` | `${EPC_HOST}` + MongoDB |
| MME | `open5gs-mmed` | S1AP `${EPC_HOST}:36412` |
| SGW-C | `open5gs-sgwcd` | GTP-C |
| SGW-U / UPF | `open5gs-upfd` | GTP-U `${EPC_HOST}:2152` |
| SMF (PGW-C) | `open5gs-smfd` | PFCP / GTPC |
| PCRF | `open5gs-pcrfd` | Diameter |
| NRF / SCP | optional 5G helpers | kept for package completeness |

Default IP: **10.195.138.20**

## Why Open5GS

Open5GS provides a complete open-source EPC suitable for:

- Soft eNodeB (srsRAN) S1 attach
- Dual APN: `internet` (default data) + `ims` (VoLTE / SIP signalling)
- Subscriber provisioning via MongoDB (`open5gs-dbctl` / `mongosh`)
- P-CSCF address delivery in PCO toward the UE

## Prerequisites

- Ubuntu 22.04 LTS, static IP `10.195.138.20/24`
- Kernel IP forwarding enabled (script does this)
- Free SCTP support for S1AP (`libsctp`)

## Quick install

```bash
cd /opt/LTE_UTRAN_EPC_IMS
source shared/ip_plan/lab_network.env
sudo shared/scripts/sync_hosts.sh

cd 02_LTE_EPC_Open5GS
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_install_open5gs.sh
sudo ./scripts/03_configure_epc.sh
sudo ./scripts/04_provision_subscribers.sh
sudo ./scripts/05_start_epc.sh
sudo ./scripts/06_verify_epc.sh
```

## Wipe old install / start over

If you already installed a previous version (wrong IP, broken config):

```bash
cd 02_LTE_EPC_Open5GS
sudo ./scripts/00_wipe_epc.sh --deep
```

Then set host IP to `10.195.138.20/24` and re-run the install steps above.  
Full guide: [`docs/RESET_AND_REINSTALL.md`](../docs/RESET_AND_REINSTALL.md).

## APN / PDN design

| APN | UE pool | Purpose |
|-----|---------|---------|
| `internet` | `10.45.0.0/16` | default data bearer |
| `ims` | `10.46.0.0/16` | IMS / SIP towards P-CSCF |

P-CSCF PCO address pushed to UE: **`10.195.138.10`** (Machine 1).

## S1 towards Machine 3

```
srsENB (10.195.138.30)
   |  S1-MME (SCTP 36412)
   v
MME (10.195.138.20)
   |
  SGW/UPF GTP-U 2152
```

PLMN: **MCC 001 / MNC 01**, TAC **1** — must match eNB & USIM.

## Directory layout

```
02_LTE_EPC_Open5GS/
├── README.md
├── scripts/
├── configs/open5gs/     # rendered YAML templates
├── configs/systemd/
└── docs/
```

## NAT for internet APN (optional)

If UEs need reachability beyond the lab LAN:

```bash
sudo ./scripts/helpers/enable_ue_nat.sh
```

## Verify

```bash
sudo ./scripts/06_verify_epc.sh
# Expect: mme/sgwc/sgwu/smf/upf/hss running; S1AP listen; Mongo subscribers
```

## Integration checklist

- [ ] MME `gummei.plmn` = 001/01
- [ ] TAC = 1 listed in MME
- [ ] UPF/SGWU advertise GTP-U on `10.195.138.20`
- [ ] SMF has `internet` + `ims` sessions with P-CSCF
- [ ] Subscriber IMSI `001010000000001` with Ki/OPc matching soft UE
- [ ] Firewall allows SCTP 36412 and UDP 2152 from RAN host
