# Kamailio IMS lab cheatsheet

## Lab numbers

| Item | Value |
|------|--------|
| IMS | `10.195.138.10` |
| P-CSCF | `:5060` UDP/TCP |
| I-CSCF | `:4060` UDP |
| S-CSCF | `:6060` UDP |
| Domain | `ims.mnc001.mcc001.3gppnetwork.org` |
| User | `001010000000001` |
| SIP password | `ims_lab_pass` |
| IMS APN pool | `10.46.0.0/16` |
| DB | `kamailio` / user `kamailio` |

## REGISTER path

`UE → :5060 → :4060 → :6060` then 401/200 back.

## Commands

```bash
sudo kamailio -c -f /etc/kamailio/kamailio.cfg
sudo journalctl -u kamailio -f
sudo sngrep
ss -ulnp | grep -E '5060|4060|6060'
dig @10.195.138.10 NAPTR ims.mnc001.mcc001.3gppnetwork.org +short
sudo kamctl ul show
sudo mysql kamailio -e "SELECT username,contact FROM location;"
```

Bring-up: `01_IMS_Kamailio/scripts/01` … `07`.

## Cfg landmarks

- Role switch: `$Rp` in `request_route`
- P REGISTER: `$du` I-CSCF
- I any: `$du` S-CSCF
- S REGISTER: `www_authorize` / `save("location")`
- S INVITE: `lookup("location")`

## Debug order

1. Listening ports  
2. DNS (if used)  
3. Subscriber row  
4. sngrep first hop source IP (must be IMS PDN)  
5. 401 then Authorization  
6. `location` table  

## Do not confuse

- Open5GS HSS (LTE) ≠ Kamailio `subscriber` (SIP digest)
- Internet APN `10.45/16` ≠ IMS APN `10.46/16`
- SIP 200 ≠ RTP audio
