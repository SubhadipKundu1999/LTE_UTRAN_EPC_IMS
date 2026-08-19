# 01 — IMS (Kamailio) — Machine 1

Ubuntu **22.04 LTS** host that runs the IMS core for the lab VoLTE path.

## Role

| Component | Software | Bind |
|-----------|----------|------|
| P-CSCF | Kamailio | `${IMS_HOST}:5060` (SIP UDP/TCP) |
| I-CSCF | Kamailio | `${IMS_HOST}:4060` |
| S-CSCF | Kamailio | `${IMS_HOST}:6060` |
| Subscriber DB | MariaDB / MySQL | `127.0.0.1` |
| DNS (NAPTR/SRV) | BIND9 | `${IMS_HOST}:53` |

Default IP from `shared/ip_plan/lab_network.env`: **10.195.138.10**

**New to Kamailio or IMS?** Study path (SIP → cfg language → P/I/S-CSCF → this lab’s REGISTER flow): [`../04_KAMAILIO_LEARNING/README.md`](../04_KAMAILIO_LEARNING/README.md).

## Why Kamailio for IMS

Kamailio is a production-grade SIP / IMS CSCF stack. In this lab it provides:

1. **P-CSCF** — first SIP hop from the UE after IMS PDN attach (APN `ims`)
2. **I-CSCF** — interrogating CSCF for registration routing
3. **S-CSCF** — serving CSCF for registration and session control

Together with Open5GS (internet + ims APNs) and soft UE, this enables SIP REGISTER / INVITE over the LTE bearer.

## Prerequisites

- Fresh Ubuntu 22.04 LTS
- Static IP `10.195.138.10/24` (or edit `lab_network.env`)
- Root / sudo
- Lab LAN reachability to EPC (`10.195.138.20`) and RAN (`10.195.138.30`)

## Quick install

```bash
cd /opt
sudo git clone <THIS_REPO_URL> LTE_UTRAN_EPC_IMS
cd LTE_UTRAN_EPC_IMS
source shared/ip_plan/lab_network.env
sudo shared/scripts/sync_hosts.sh

cd 01_IMS_Kamailio
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_install_kamailio.sh
sudo ./scripts/03_configure_ims.sh
sudo ./scripts/04_setup_dns.sh
sudo ./scripts/05_provision_subscribers.sh
sudo ./scripts/06_start_ims.sh
sudo ./scripts/07_verify_ims.sh
```

## Directory layout

```
01_IMS_Kamailio/
├── README.md
├── scripts/          # install / configure / start / verify
├── configs/
│   ├── kamailio/     # P/I/S-CSCF cfg templates
│   ├── dns/          # BIND zone for IMS domain
│   └── systemd/      # unit overrides / helpers
└── docs/
```

## SIP / IMS signalling path (lab)

```
UE (soft) --[IMS PDN 10.46.0.0/16]--> P-CSCF:5060
                                      |
                                   I-CSCF:4060
                                      |
                                   S-CSCF:6060
                                      |
                                   MariaDB (auth)
```

UE discovers P-CSCF via:

1. P-CSCF address pushed in PCO during IMS PDN setup (Open5GS SMF/PGW), **or**
2. DNS NAPTR/SRV on `${IMS_DOMAIN}`

This lab configures **both** (PCO on EPC + DNS on IMS).

## Ports to open (ufw example)

```bash
sudo ufw allow from 10.195.138.0/24 to any port 5060 proto udp
sudo ufw allow from 10.195.138.0/24 to any port 5060 proto tcp
sudo ufw allow from 10.195.138.0/24 to any port 4060 proto udp
sudo ufw allow from 10.195.138.0/24 to any port 6060 proto udp
sudo ufw allow from 10.195.138.0/24 to any port 53
```

## Verify

```bash
sudo ./scripts/07_verify_ims.sh
# Expect: kamailio processes listening on 5060/4060/6060, DNS answers for IMS domain
```

## Integration with Machine 2 (EPC)

Open5GS must advertise:

- APN `ims` with UE pool `10.46.0.0/16`
- P-CSCF address `10.195.138.10` in Protocol Configuration Options (PCO)

See `02_LTE_EPC_Open5GS` and root `README.md`.

## Notes / limitations (lab)

- Single-host CSCF (all three roles on one IP, different ports) — fine for lab, not HA.
- Digest / IMS AKA simplified for soft-UE bring-up; harden before production.
- RTP / media path for voice requires media plane (RTPEngine / freeSWITCH) — optional extension; SIP signalling works without it for REGISTER tests.
- For **real LTE + MCX** cut-over, see `docs/SPECIAL_NOTES_REAL_LTE_MCX.md` at repo root.
