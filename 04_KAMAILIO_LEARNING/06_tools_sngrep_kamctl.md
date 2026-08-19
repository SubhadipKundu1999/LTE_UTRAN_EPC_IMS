# 06 — Tools: sngrep, kamctl, logs, ss, dig

Operate Kamailio with a small toolkit. Install on Machine 1 (IMS): `sngrep`, `ngrep`, `tcpdump`, `sipgrep` optional.

## 1. Is it listening?

```bash
ss -ulnp | grep -E '5060|4060|6060'
ss -tlnp | grep 5060
```

Expect Kamailio on `10.195.138.10` (or `*` if bound that way after configure).

```bash
systemctl status kamailio
# or the lab unit if used:
systemctl status kamailio-ims
```

See `01_IMS_Kamailio/docs/OPERATIONS.md`.

## 2. Syntax and start

```bash
sudo kamailio -c -f /etc/kamailio/kamailio.cfg
sudo journalctl -u kamailio -f
```

Logs from this lab include prefixes `[IMS]`, `[P-CSCF]`, `[I-CSCF]`, `[S-CSCF]`, `[IMS-REPLY]` via `xlog`.

## 3. sngrep (your SIP X-ray)

```bash
sudo sngrep
# or capture a file
sudo sngrep -d eth0 port 5060 or port 4060 or port 6060
```

You should see **three hops** for one REGISTER: 5060 → 4060 → 6060, then responses reverse.

What to check:

- Source IP of first hop: should be UE IMS address `10.46.x.x`, not RAN management `10.195.138.30` (unless you cheated with a host-side pjsua).
- 401 then second REGISTER with Authorization.
- 200 OK from S-CSCF travelling back.

## 4. kamctl / kamcmd

```bash
sudo kamctl ul show
sudo kamctl db show subscriber
# RPC examples (names vary slightly by version)
sudo kamcmd core.psx
sudo kamcmd ul.dump
```

After a successful REGISTER, `ul show` lists the IMPU and Contact.

## 5. DNS (IMS discovery)

```bash
dig @10.195.138.10 NAPTR ims.mnc001.mcc001.3gppnetwork.org +short
dig @10.195.138.10 SRV _sip._udp.ims.mnc001.mcc001.3gppnetwork.org +short
dig @10.195.138.10 A pcscf.ims.mnc001.mcc001.3gppnetwork.org +short
```

Zone template: `01_IMS_Kamailio/configs/dns/ims.zone.example`.

## 6. Database

```bash
sudo mysql kamailio -e "SELECT username,domain FROM subscriber;"
sudo mysql kamailio -e "SELECT username,contact,expires FROM location;"
```

Empty `location` + failed REGISTER = auth, domain mismatch, or packet never reached S-CSCF.

## 7. Packet capture when sngrep is not enough

```bash
sudo tcpdump -ni any udp port 5060 or udp port 4060 or udp port 6060 -w /tmp/ims.pcap
```

Open in Wireshark: Telephony → VoIP Calls / SIP flows.

## 8. Lab smoke test from RAN machine

`03_SOFT_eNodeB_LTE_UE/scripts/07_ims_register_test.sh` uses `pjsua` if installed, else a Python OPTIONS probe.

OPTIONS hitting P-CSCF only proves **reachability**. REGISTER 200 proves **auth + usrloc**.

Next: [`07_ims_and_lte.md`](07_ims_and_lte.md) — how this sits on LTE.
