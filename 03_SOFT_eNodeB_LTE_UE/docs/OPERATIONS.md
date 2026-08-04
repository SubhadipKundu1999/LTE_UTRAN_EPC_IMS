# Soft RAN operations

## Recommended terminal layout

```bash
tmux new -s ran
# pane 0
sudo ./scripts/04_start_enb.sh
# pane 1
sudo ./scripts/05_start_ue.sh
# pane 2
sudo tail -f /var/log/srsran/ue.log
```

## Success signals

**eNB log**

- `S1 Setup completed`
- `RRC Connection Setup Complete`

**UE log**

- `RRC Connected`
- `Network attach successful`
- IPv4 address in `10.45.0.0/16`

## Common issues

| Symptom | Fix |
|---------|-----|
| ZMQ connection refused | Start eNB before UE; check ports 2000/2001 |
| S1 Setup fail | MME down / PLMN-TAC mismatch / firewall SCTP |
| Attach reject #3/#7 | IMSI or Ki/OPc mismatch vs Open5GS |
| No TUN IP | PDN/APN reject — check SMF session + subscriber APNs |

## Capture

```bash
sudo tcpdump -i any sctp port 36412 -w /tmp/s1.pcap
sudo tcpdump -i any udp port 2152 -w /tmp/gtpu.pcap
```
