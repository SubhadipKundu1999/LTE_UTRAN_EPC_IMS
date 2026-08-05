# Reset / wipe previous lab install and start clean

Use this when you already installed an older copy (e.g. `192.168.100.x`) and want a clean start on **`10.195.138.0/24`**.

---

## EPC machine (Machine 2) — your case

### 1) Wipe old Open5GS

```bash
cd /opt/LTE_UTRAN_EPC_IMS   # or wherever you cloned
git fetch origin
git checkout main
git pull origin main

cd 02_LTE_EPC_Open5GS
sudo ./scripts/00_wipe_epc.sh --deep
```

Options:

| Flag | Meaning |
|------|---------|
| (none) | Stop services, purge `open5gs*`, remove `/etc/open5gs`, drop `open5gs` DB, remove MongoDB packages |
| `--keep-mongo` | Same, but keep MongoDB server installed |
| `--deep` | Also delete `/usr/local/src/open5gs` source builds |

### 2) Set the new static IP

```bash
# Example with netplan — edit your YAML to:
#   addresses: [10.195.138.20/24]
#   gateway4 / routes to 10.195.138.1 if needed
sudo nano /etc/netplan/00-installer-config.yaml
sudo netplan apply
ip -br addr
ping -c 2 10.195.138.1   # if gateway exists
```

### 3) Refresh repo + reinstall

```bash
cd /opt/LTE_UTRAN_EPC_IMS
git pull origin main
source shared/ip_plan/lab_network.env
# Confirm:
echo "EPC should be $EPC_HOST"   # expect 10.195.138.20

sudo shared/scripts/sync_hosts.sh

cd 02_LTE_EPC_Open5GS
sudo ./scripts/01_install_deps.sh
sudo ./scripts/02_install_open5gs.sh
sudo ./scripts/03_configure_epc.sh
sudo ./scripts/04_provision_subscribers.sh
sudo ./scripts/05_start_epc.sh
sudo ./scripts/06_verify_epc.sh
```

### 4) Quick sanity

```bash
grep -n '10.195.138.20' /etc/open5gs/mme.yaml /etc/open5gs/smf.yaml
ss -lnp | grep 36412 || ss -Slnp | grep 36412
systemctl is-active open5gs-mmed open5gs-smfd open5gs-hssd
```

---

## If wipe script is not on disk yet (old clone)

Either pull latest `main`, **or** run this one-liner manually:

```bash
sudo bash -c '
systemctl stop open5gs-* 2>/dev/null || true
pkill -9 -f open5gs- || true
apt-get purge -y "open5gs*" || true
apt-get autoremove -y
rm -rf /etc/open5gs /var/log/open5gs /etc/freeDiameter
mongosh --eval "db.getSiblingDB(\"open5gs\").dropDatabase()" 2>/dev/null || true
sed -i "/# BEGIN LTE_UTRAN_EPC_IMS/,/# END LTE_UTRAN_EPC_IMS/d" /etc/hosts
'
```

Then continue from step 2 above.

---

## Other machines (when you need them)

| Machine | Wipe |
|---------|------|
| IMS `.10` | `cd 01_IMS_Kamailio && sudo ./scripts/00_wipe_ims.sh` |
| RAN `.30` | `cd 03_SOFT_eNodeB_LTE_UE && sudo ./scripts/00_wipe_ran.sh` |

Always wipe → set new IP → `git pull` → install scripts in order.

---

## Do not skip

1. **Old `/etc/open5gs/*.yaml` still pointing at `192.168.100.20`** — wipe removes them; never mix old YAML with new IP.
2. **Mongo subscribers from old PLMN/IP tests** — wipe drops DB; `04_provision_subscribers.sh` recreates them.
3. **eNB/UE still using old MME IP** — after EPC is clean, reconfigure Machine 3 with `10.195.138.20` as `mme_addr`.
