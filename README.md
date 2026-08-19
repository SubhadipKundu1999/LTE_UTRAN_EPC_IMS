# LTE UTRAN + EPC + IMS Lab

Three-machine open-source **LTE + IMS** lab for **Ubuntu 22.04 LTS**.

| Machine | Sub-repo | Software | Default IP |
|---------|----------|----------|------------|
| **1 — IMS** | [`01_IMS_Kamailio`](01_IMS_Kamailio/) | Kamailio P/I/S-CSCF + MariaDB + BIND9 | `10.195.138.10` |
| **2 — EPC** | [`02_LTE_EPC_Open5GS`](02_LTE_EPC_Open5GS/) | Open5GS (MME/HSS/SGW/PGW/PCRF) | `10.195.138.20` |
| **3 — RAN** | [`03_SOFT_eNodeB_LTE_UE`](03_SOFT_eNodeB_LTE_UE/) | srsRAN 4G soft eNB + soft UE (ZMQ RF) | `10.195.138.30` |

Shared IP/PLMN/USIM values live in [`shared/ip_plan/lab_network.env`](shared/ip_plan/lab_network.env).

**After you validate this lab**, see **[`docs/SPECIAL_NOTES_REAL_LTE_MCX.md`](docs/SPECIAL_NOTES_REAL_LTE_MCX.md)** for connecting the **same Kamailio IMS** to a **real UE / real eNodeB / real EPC / MCX** network.

---

## Architecture

```
                         LAB LAN 10.195.138.0/24
     ┌───────────────────────────┬───────────────────────────┐
     │                           │                           │
     ▼                           ▼                           ▼
┌─────────────┐           ┌─────────────┐           ┌─────────────────┐
│ Machine 1   │           │ Machine 2   │           │ Machine 3       │
│ IMS         │           │ LTE EPC     │           │ Soft RAN        │
│             │   P-CSCF  │             │   S1AP    │                 │
│ Kamailio    │◄─PCO/DNS──│ Open5GS     │◄──────────│ srsENB          │
│ P/I/S-CSCF  │   SIP     │ MME HSS     │   GTP-U   │    ▲            │
│ MariaDB     │           │ SGW SMF UPF │           │    │ ZMQ RF      │
│ BIND9       │           │ PCRF        │           │    ▼            │
│ .10         │           │ .20         │           │ srsUE  (.30)    │
└─────────────┘           └─────────────┘           └─────────────────┘
```

### Control / user plane paths

1. **Attach (NAS/S1)**  
   `srsUE → srsENB → MME (S1AP) → HSS` then `SGW/UPF` assign PDN.

2. **Data (internet APN)**  
   UE `10.45.0.0/16` ↔ UPF GTP-U ↔ optional NAT to WAN.

3. **IMS / VoLTE signalling**  
   UE gets **IMS APN** `10.46.0.0/16` + **P-CSCF = 10.195.138.10** in PCO  
   → SIP REGISTER/INVITE to Kamailio P-CSCF → I-CSCF → S-CSCF.

```
UE --(IMS PDN)--> P-CSCF:5060 --> I-CSCF:4060 --> S-CSCF:6060
                                      (auth / location in MariaDB)
```

---

## Repository layout

```
LTE_UTRAN_EPC_IMS/
├── README.md                          ← this file
├── docs/
│   ├── INTEGRATION_3_MACHINES.md      ← step-by-step bring-up
│   ├── SPECIAL_NOTES_REAL_LTE_MCX.md  ← real gear + MCX cut-over
│   └── TROUBLESHOOTING.md
├── shared/
│   ├── ip_plan/lab_network.env        ← edit once
│   └── scripts/
├── 01_IMS_Kamailio/                   ← Machine 1
├── 02_LTE_EPC_Open5GS/                ← Machine 2
├── 03_SOFT_eNodeB_LTE_UE/             ← Machine 3
└── 04_KAMAILIO_LEARNING/              ← Kamailio + IMS course (markdown)
```

Each numbered `01`–`03` folder is a **self-contained sub-project** (own README, install scripts, configs). Clone the whole repo on all three machines; run only the scripts for that machine’s role.

**Learn Kamailio / IMS (beginner → LTE VoLTE):** start at [`04_KAMAILIO_LEARNING/README.md`](04_KAMAILIO_LEARNING/README.md). Lessons use this lab’s IPs, ports, and `kamailio-lab.cfg`.

---

## Prerequisites (all machines)

- Ubuntu **22.04 LTS**
- `sudo`, git, network cable/switch so `.10` / `.20` / `.30` can ping each other
- Prefer **static IPs** on the lab NIC
- Disable conflicting services (another MME, another SIP proxy on same ports)

Edit before anything else:

```bash
sudo nano shared/ip_plan/lab_network.env
```

Then on **every** machine:

```bash
cd /opt
sudo git clone <YOUR_REPO_URL> LTE_UTRAN_EPC_IMS
cd LTE_UTRAN_EPC_IMS
source shared/ip_plan/lab_network.env
sudo shared/scripts/sync_hosts.sh
```

---

## Integration process (bring-up order)

Full detail: [`docs/INTEGRATION_3_MACHINES.md`](docs/INTEGRATION_3_MACHINES.md).

### 1) Machine 2 — EPC first

```bash
cd 02_LTE_EPC_Open5GS
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_install_open5gs.sh
sudo ./scripts/03_configure_epc.sh
sudo ./scripts/04_provision_subscribers.sh
sudo ./scripts/05_start_epc.sh
sudo ./scripts/06_verify_epc.sh
```

Confirm S1AP listen on `10.195.138.20:36412` and subscribers in MongoDB.

### 2) Machine 1 — IMS

```bash
cd 01_IMS_Kamailio
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_install_kamailio.sh
sudo ./scripts/03_configure_ims.sh
sudo ./scripts/04_setup_dns.sh
sudo ./scripts/05_provision_subscribers.sh
sudo ./scripts/06_start_ims.sh
sudo ./scripts/07_verify_ims.sh
```

Confirm SIP on `5060/4060/6060` and DNS NAPTR for the IMS domain.

### 3) Machine 3 — soft eNB + UE

```bash
cd 03_SOFT_eNodeB_LTE_UE
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_build_srsran.sh
sudo ./scripts/03_configure_ran.sh
# terminal A
sudo ./scripts/04_start_enb.sh
# terminal B (after S1 Setup Completed)
sudo ./scripts/05_start_ue.sh
sudo ./scripts/06_verify_attach.sh
./scripts/07_ims_register_test.sh
```

### Success criteria

| Step | Expected |
|------|----------|
| S1 | eNB log: `S1 Setup completed` |
| Attach | UE: `Network attach successful`, TUN IP in `10.45.0.0/16` |
| Data | `ping 8.8.8.8` (if NAT enabled on EPC) |
| IMS | SIP REGISTER → `200 OK` from Kamailio; `sngrep` shows flow |

---

## Lab identity cheat-sheet

| Parameter | Value |
|-----------|-------|
| PLMN | MCC `001` MNC `01` |
| TAC | `1` |
| IMSI | `001010000000001` |
| Ki / OPc | see `lab_network.env` |
| APN internet / ims | `internet` / `ims` |
| IMS domain | `ims.mnc001.mcc001.3gppnetwork.org` |
| P-CSCF | `10.195.138.10:5060` |
| SIP password (lab) | `ims_lab_pass` |

---

## Firewall (minimal)

**EPC**

```bash
sudo ufw allow from 10.195.138.30 proto sctp to any port 36412
sudo ufw allow from 10.195.138.30 to any port 2152 proto udp
```

**IMS**

```bash
sudo ufw allow from 10.195.138.0/24 to any port 5060,4060,6060 proto udp
sudo ufw allow from 10.195.138.0/24 to any port 53
```

---

## Real LTE + MCX (next phase)

Do **not** mix real eNB into this soft lab until soft path is green.

When ready to reuse **this IMS** against production-like LTE + MCX:

→ **[`docs/SPECIAL_NOTES_REAL_LTE_MCX.md`](docs/SPECIAL_NOTES_REAL_LTE_MCX.md)**

Covers Rx/Gx, P-CSCF discovery, IPsec/IMS-AKA, MCX (MCPTT/MCData/MCVideo) SIP/HTTP interfaces, and cut-over checklist.

---

## License / credits

- [Open5GS](https://open5gs.org/)
- [Kamailio](https://www.kamailio.org/)
- [srsRAN Project / srsRAN 4G](https://www.srslte.com/)

This repository provides **integration scaffolding and lab configs** for Ubuntu 22.04. Upstream projects retain their own licenses.
