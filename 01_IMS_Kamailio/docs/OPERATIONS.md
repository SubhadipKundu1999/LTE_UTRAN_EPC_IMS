# IMS Machine — operations notes

## Logs

```bash
sudo journalctl -u kamailio -f
sudo tail -f /var/log/syslog | grep kamailio
sudo sngrep   # SIP ladder on this host
```

## Restart order

1. MariaDB
2. BIND9
3. Kamailio

## Common failures

| Symptom | Check |
|---------|-------|
| REGISTER 401 loop | subscriber ha1 / domain mismatch |
| No SIP from UE | IMS PDN / P-CSCF PCO on EPC; UE IP in 10.46.0.0/16 |
| DNS NXDOMAIN | dig @192.168.100.10 NAPTR ims.mnc001.mcc001.3gppnetwork.org |
| Port not open | ss -ulnp \| grep -E '5060\|4060\|6060' |
