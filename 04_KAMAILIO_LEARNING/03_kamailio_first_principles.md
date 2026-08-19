# 03 — Kamailio first principles

**Kamailio** is an open-source **SIP server**: proxy, registrar, location server, load balancer, SBC-ish edge, and (with IMS modules) a **CSCF**. It is not a phone, not an MME, and not a media mixer.

Official site: [https://www.kamailio.org/](https://www.kamailio.org/)

## What it does with a packet

1. Listen on UDP/TCP/TLS sockets (`listen=` in cfg).
2. Parse SIP.
3. Run **your routing script** (`request_route` and named `route[]` blocks).
4. Relay (`t_relay()`), reply locally (`sl_send_reply`, `www_challenge`, `save()`), or drop.

The cfg file is the program. There is no hidden “IMS wizard” in this lab: behaviour is exactly `kamailio-lab.cfg`.

## Process model (enough to operate)

- `fork=yes` + `children=N` → worker processes handle messages.
- Shared memory holds location cache, stats, etc.
- `ctl` / JSON-RPC (`jsonrpcs`) let `kamcmd` / `kamctl` talk to the running daemon.

If you change `/etc/kamailio/kamailio.cfg`, you must **restart** (or reload where supported). Syntax check first:

```bash
sudo kamailio -c -f /etc/kamailio/kamailio.cfg
```

## Variables you will see

| Pseudo-variable | Meaning |
|-----------------|--------|
| `$rm` | Method (REGISTER, INVITE, …) |
| `$ru` | Request-URI |
| `$si` `$sp` | Source IP / port of this hop’s sender |
| `$Ri` `$Rp` | **Local** IP / port that received the message |
| `$du` | Destination URI (next hop override) |
| `$fd` | From domain |
| `$tu` | To URI |

This lab’s unified CSCF uses **`$Rp`** (received port) to pick P vs I vs S role:

- `$Rp == 5060` → `route(PCSCF)`
- `$Rp == 4060` → `route(ICSCF)`
- `$Rp == 6060` → `route(SCSCF)`

That is a **lab trick**. Production uses separate hosts (or at least separate IPs) per CSCF.

## Stateless vs stateful

- **Stateless** (`sl` module): reply and forget. Fine for simple rejects.
- **Stateful** (`tm` module): `t_relay()` creates a transaction so CANCEL, retransmission, and failure routes work.

IMS proxies should be **stateful** for INVITE. This lab relays with `t_relay()`.

## What Kamailio is not (in this repo)

| Not this | Who does it here |
|----------|------------------|
| LTE attach, S1AP, GTP | Open5GS + srsRAN |
| HSS for EPS (IMSI/Ki) | Open5GS Mongo HSS |
| Full IMS HSS (Cx/Sh) | **Not deployed** — MariaDB digest instead |
| RTP / AMR-WB | Needs RTPEngine or phones talking directly |
| PCRF dedicated bearer (Rx) | Optional; see lesson 16 |

## Packages vs “IMS module set”

Ubuntu Kamailio packages give you `kamailio` plus modules (`db_mysql`, `auth_db`, …). There is also a well-known **IMS module family** (`ims_registrar_scscf`, `ims_auth`, `ims_icscf`, `ims_usrloc_pcscf`, …) used in projects such as **docker-kamailio-ims** / Open5GS tutorials.

**This lab’s `kamailio-lab.cfg` is a teaching / bring-up CSCF:** classic `auth_db` + `usrloc` + port-based role split. It is enough to learn the **call flow** and get SIP REGISTER `200`. It is **not** a full 3GPP CSCF feature set.

When you outgrow the lab cfg, you graduate to dedicated IMS modules + Diameter Cx. Lesson 16 lists that path. Do not mix both styles in one file until you understand this one.

Next: [`04_config_language.md`](04_config_language.md).
