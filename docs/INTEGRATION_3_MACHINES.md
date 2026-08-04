# Integration guide — 3 machines (Ubuntu 22.04 LTS)

This document is the runbook for wiring **IMS + EPC + soft eNB/UE**.

## 0. Physical / network setup

1. Connect all three hosts to one switch (or one hypervisor virtual LAN).
2. Assign static addresses:

| Host | Role | IP | Netmask |
|------|------|-----|---------|
| Machine 1 | IMS (Kamailio) | `192.168.100.10` | `/24` |
| Machine 2 | EPC (Open5GS) | `192.168.100.20` | `/24` |
| Machine 3 | Soft eNB+UE | `192.168.100.30` | `/24` |

3. From each host: `ping` the other two.
4. Clone this repo to the same path on all hosts (example `/opt/LTE_UTRAN_EPC_IMS`).
5. Edit **one** shared file (same content on all clones):

```bash
sudo nano shared/ip_plan/lab_network.env
sudo shared/scripts/sync_hosts.sh
```

## 1. Bring up EPC (Machine 2)

EPC must be first: eNB cannot complete S1 without MME; UE cannot attach without HSS/SMF/UPF.

```bash
cd /opt/LTE_UTRAN_EPC_IMS/02_LTE_EPC_Open5GS
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_install_open5gs.sh
sudo ./scripts/03_configure_epc.sh
sudo ./scripts/04_provision_subscribers.sh
sudo ./scripts/05_start_epc.sh
sudo ./scripts/06_verify_epc.sh
```

**Validate**

```bash
systemctl is-active open5gs-mmed open5gs-smfd open5gs-hssd
ss -Slnp | grep 36412 || ss -lnp | grep 36412
# Mongo subscriber
mongosh --eval 'db.getSiblingDB("open5gs").subscribers.find({},{imsi:1}).toArray()'
```

Optional internet NAT for UE pool:

```bash
sudo ./scripts/helpers/enable_ue_nat.sh
```

## 2. Bring up IMS (Machine 1)

```bash
cd /opt/LTE_UTRAN_EPC_IMS/01_IMS_Kamailio
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_install_kamailio.sh
sudo ./scripts/03_configure_ims.sh
sudo ./scripts/04_setup_dns.sh
sudo ./scripts/05_provision_subscribers.sh
sudo ./scripts/06_start_ims.sh
sudo ./scripts/07_verify_ims.sh
```

**Validate**

```bash
ss -ulnp | grep -E '5060|4060|6060'
dig @192.168.100.10 NAPTR ims.mnc001.mcc001.3gppnetwork.org +short
```

Point EPC (already configured by templates) P-CSCF at `192.168.100.10`. If you changed IMS IP, re-run EPC `03_configure_epc.sh` and restart `open5gs-smfd`.

## 3. Bring up soft RAN (Machine 3)

Build once (long):

```bash
cd /opt/LTE_UTRAN_EPC_IMS/03_SOFT_eNodeB_LTE_UE
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_build_srsran.sh
sudo ./scripts/03_configure_ran.sh
```

Run eNB, then UE:

```bash
# Terminal A
sudo ./scripts/04_start_enb.sh
# Wait for: S1 Setup completed

# Terminal B
sudo ./scripts/05_start_ue.sh
```

**Validate attach**

```bash
sudo ./scripts/06_verify_attach.sh
ip addr show tun_srsue
# On EPC:
sudo journalctl -u open5gs-mmed -n 50 --no-pager
```

## 4. End-to-end IMS test

1. Confirm UE has connectivity toward `192.168.100.10` (IMS).  
   - If only internet APN is up, add route or bring IMS PDN / use PCO DNS.
2. From Machine 3:

```bash
./scripts/07_ims_register_test.sh
```

3. On Machine 1:

```bash
sudo sngrep
# or
sudo journalctl -u kamailio -f
```

Expect SIP REGISTER challenge + `200 OK`.

## 5. Interface map (what talks to what)

| From | To | Protocol | Purpose |
|------|----|----------|---------|
| srsENB | Open5GS MME | SCTP / S1AP :36412 | Signalling |
| srsENB | Open5GS UPF/SGWU | UDP / GTP-U :2152 | User plane |
| Open5GS SMF | UE (via NAS) | PCO | P-CSCF address |
| UE | Kamailio P-CSCF | SIP :5060 | IMS registration |
| P-CSCF | I-CSCF | SIP :4060 | REGISTER routing |
| I-CSCF | S-CSCF | SIP :6060 | Serving CSCF |
| S-CSCF | MariaDB | MySQL | Auth / location |
| Any | IMS BIND | DNS :53 | NAPTR/SRV |

## 6. Suggested acceptance test script

```text
[ ] ping .10 .20 .30 mutual
[ ] MME listening S1AP
[ ] eNB S1 Setup OK
[ ] UE attach OK + TUN IP
[ ] ping through internet APN
[ ] dig NAPTR IMS domain
[ ] SIP REGISTER 200 OK
[ ] (optional) SIP OPTIONS/INVITE between two IMSIs
```

## 7. Tear-down

```bash
# Machine 3
sudo pkill srsue; sudo pkill srsenb
# Machine 2
sudo systemctl stop 'open5gs-*'
# Machine 1
sudo systemctl stop kamailio bind9
```

## 8. Changing IPs later

1. Edit `shared/ip_plan/lab_network.env` on all machines (keep identical).
2. Re-run `sync_hosts.sh`.
3. Re-run each role’s `03_configure_*.sh` and restart services.
4. Do **not** half-update only one machine.
