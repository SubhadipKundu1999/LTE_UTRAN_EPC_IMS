# Shared Lab Assets

This directory holds values shared by all three machines.

| Path | Purpose |
|------|---------|
| `ip_plan/lab_network.env` | Single source of truth for IPs, PLMN, IMSI, APNs |
| `scripts/sync_hosts.sh` | Install `/etc/hosts` entries on each machine |
| `scripts/check_connectivity.sh` | Ping / port checks between the three nodes |
| `templates/hosts.lab` | Template for `/etc/hosts` |

## Usage

On every machine, after cloning the repo:

```bash
cd /opt/LTE_UTRAN_EPC_IMS   # or your clone path
source shared/ip_plan/lab_network.env
sudo shared/scripts/sync_hosts.sh
```

Edit `lab_network.env` once to match your LAN before installing any node.
