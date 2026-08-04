# AGENTS.md

## Cursor Cloud specific instructions

### Product overview

This repo is an **LTE UTRAN + EPC + IMS lab** (Open5GS + Kamailio + srsRAN 4G). The full integration scaffolding lives on branch `cursor/ims-epc-soft-ue-lab-127d`; `main` may only contain a stub README until that branch is merged.

| Role | Directory | Stack |
|------|-----------|-------|
| IMS | `01_IMS_Kamailio/` | Kamailio P/I/S-CSCF, MariaDB, BIND9 |
| EPC | `02_LTE_EPC_Open5GS/` | Open5GS (MME/HSS/SGW/SMF/UPF/PCRF) |
| Soft RAN | `03_SOFT_eNodeB_LTE_UE/` | srsRAN 4G (`srsenb` + `srsue`, ZMQ RF) |

Shared IPs/PLMN/USIM: `shared/ip_plan/lab_network.env`.

### Target OS vs Cloud Agent VM

Scripts are written for **Ubuntu 22.04 LTS**. Cloud Agent VMs run **Ubuntu 24.04** without **systemd** and often **without kernel SCTP**. Expect to adapt:

- **MongoDB**: Ubuntu 24.04 has no `mongodb` apt package; install `mongodb-org` from MongoDB's repo (Jammy packages work on Noble).
- **No systemd**: start `mongod`, `mariadbd`, `named`, `kamailio`, and `open5gs-*` manually (see startup section below).
- **No SCTP module**: Open5GS MME/HSS/SMF (Diameter/S1AP) and srsRAN S1 will not start in an unprivileged container. Full LTE attach requires a VM with `modprobe sctp` (bare metal, privileged VM, or three physical hosts per `docs/INTEGRATION_3_MACHINES.md`).
- **MariaDB socket**: Kamailio defaults to `/var/run/mysqld/mysqld.sock`; symlink to `/run/mysqld/mysqld.sock` if needed.
- **Kamailio 5.7 on 24.04**: after `03_configure_ims.sh`, runtime fixes often needed on deployed files under `/etc/kamailio/`:
  - Remove duplicate `#!define WITH_*` lines from `lab-defines.cfg` (already in `kamailio.cfg`).
  - Create `/etc/kamailio/dispatcher.list` (I-CSCF/S-CSCF targets).
  - Fix `$Rd` in xlog (use `$Rp` only).
  - Load DB schema: `standard-create.sql` then `auth_db-create.sql`, `usrloc-create.sql`, `registrar-create.sql`, `dispatcher-create.sql`.
  - Disable `siptrace.so` if `siptrace-create.sql` was not loaded.

### Single-VM (all-in-one) lab mode

Collapse the three-machine design onto one host with loopback aliases:

```bash
sudo ip addr add 192.168.100.10/32 dev lo
sudo ip addr add 192.168.100.20/32 dev lo
sudo ip addr add 192.168.100.30/32 dev lo
cd /workspace
source shared/ip_plan/lab_network.env
sudo shared/scripts/sync_hosts.sh
```

Re-run aliases after reboot (not persisted unless you add a netplan/systemd unit).

### Bring-up order (from `README.md` / `docs/INTEGRATION_3_MACHINES.md`)

1. **EPC** — `02_LTE_EPC_Open5GS/scripts/01`–`06`
2. **IMS** — `01_IMS_Kamailio/scripts/01`–`07`
3. **RAN** — `03_SOFT_eNodeB_LTE_UE/scripts/01`–`07` (eNB before UE)

### Manual service startup (no systemd)

```bash
# MongoDB
sudo -u mongodb mongod --fork --logpath /var/log/mongodb/mongod.log \
  --dbpath /var/lib/mongodb --bind_ip 127.0.0.1

# MariaDB (if not running)
sudo mkdir -p /var/run/mysqld && sudo ln -sf /run/mysqld/mysqld.sock /var/run/mysqld/mysqld.sock
sudo mysqld_safe --datadir=/var/lib/mysql --user=mysql &

# BIND9 (IMS DNS)
sudo named -u bind -g &

# Open5GS (requires SCTP for MME/HSS/SMF)
for d in open5gs-nrfd open5gs-scpd open5gs-hssd open5gs-mmed open5gs-sgwcd \
         open5gs-smfd open5gs-upfd open5gs-sgwud open5gs-pcrfd; do
  sudo $d -D &
done

# Kamailio IMS
sudo kamailio -f /etc/kamailio/kamailio.cfg -DD -E -m 64 -M 8 &
```

### Verification commands

| Check | Command |
|-------|---------|
| Lab connectivity | `bash shared/scripts/check_connectivity.sh` |
| EPC subscribers | `mongosh --eval 'db.getSiblingDB("open5gs").subscribers.find({},{imsi:1})'` |
| IMS stack | `cd 01_IMS_Kamailio && sudo ./scripts/07_verify_ims.sh` |
| IMS DNS | `dig @192.168.100.10 NAPTR ims.mnc001.mcc001.3gppnetwork.org +short` |
| SIP REGISTER (no UE) | Python digest REGISTER to `192.168.100.10:5060` (see `03_SOFT_eNodeB_LTE_UE/scripts/07_ims_register_test.sh`) |
| UE attach | `cd 03_SOFT_eNodeB_LTE_UE && sudo ./scripts/06_verify_attach.sh` (needs srsRAN + SCTP) |

### Lint / tests

There is no npm/pip project linter. Validation is via the numbered `0x_verify_*.sh` scripts in each sub-project.

### srsRAN build note

`srsRAN_4G` build (`03_SOFT_eNodeB_LTE_UE/scripts/02_build_srsran.sh`) needs `g++`, `libstdc++-12-dev`, and a working `libatomic` link. Some Cloud Agent containers fail CMake's `CheckAtomic` test; use a full VM with Ubuntu 22.04 for reliable srsRAN builds.

### Documented three-machine production lab

For real E2E (S1 Setup → UE attach → IMS REGISTER from soft UE), use three Ubuntu 22.04 hosts on `192.168.100.0/24` as described in `docs/INTEGRATION_3_MACHINES.md`.
