# Troubleshooting

## Cross-node

| Symptom | Checks |
|---------|--------|
| No ping between machines | IP/mask/gateway; `shared/scripts/check_connectivity.sh` |
| Hostnames fail | Re-run `shared/scripts/sync_hosts.sh` |

## EPC / attach

| Symptom | Checks |
|---------|--------|
| S1 Setup fail | MME up? PLMN/TAC match? SCTP 36412 allowed? |
| Attach reject | Mongo IMSI; Ki/OPc vs UE; AMFs |
| No UE IP | SMF/UPF session subnets; APN name `internet` |
| No P-CSCF | `p-cscf:` in `smf.yaml`; restart `open5gs-smfd` |

## IMS

| Symptom | Checks |
|---------|--------|
| Nothing on 5060 | `systemctl status kamailio`; `ss -ulnp` |
| 401 forever | Domain in Authorization vs `IMS_DOMAIN`; ha1 in DB |
| DNS fail | `dig @192.168.100.10 NAPTR <IMS_DOMAIN>` |

## Soft RAN

| Symptom | Checks |
|---------|--------|
| ZMQ errors | Start eNB before UE; ports 2000/2001 free |
| No RRC | EARFCN/gain; ZMQ cross-connect TX/RX |
| S1 OK but no attach | USIM vs HSS; NAS APN |

## Captures

```bash
# EPC
sudo tcpdump -i any sctp port 36412 -w /tmp/s1ap.pcap
sudo tcpdump -i any udp port 2152 -w /tmp/gtpu.pcap
# IMS
sudo sngrep
sudo tcpdump -i any port 5060 -w /tmp/sip.pcap
```
