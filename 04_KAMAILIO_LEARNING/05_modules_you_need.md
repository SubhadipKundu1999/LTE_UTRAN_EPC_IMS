# 05 — Modules you need (this lab + IMS later)

Kamailio is tiny without modules. The lab loads a **classic proxy/registrar** set.

## Loaded in `kamailio-lab.cfg`

| Module | Why it is here |
|--------|----------------|
| `tm` / `tmx` | Transactions: `t_relay`, timers |
| `sl` | Stateless replies (405, 483, errors) |
| `rr` | Record-Route / loose routing |
| `pv` | Pseudo-variables (`$rm`, `$du`, …) |
| `maxfwd` | Loop protection |
| `usrloc` | Location table (memory + DB) |
| `registrar` | `save` / `lookup` |
| `textops` / `textopsx` | Header/body tests (available; routes barely use them) |
| `siputils` | SIP helpers |
| `xlog` | Structured logs |
| `sanity` | Malformed message filter |
| `ctl` / `cfg_rpc` / `jsonrpcs` | `kamcmd` / RPC |
| `acc` | Accounting hooks (minimal config) |
| `db_mysql` | MySQL driver |
| `auth` / `auth_db` | Digest against `subscriber` table |
| `dispatcher` | Future load balancing (not in routes yet) |
| `siptrace` | Optional SIP tracing (loaded; enable when you need it) |
| `kex` / `corex` | Core extras |

## Database tables (MariaDB `kamailio`)

Created by `kamdbctl` in `scripts/03_configure_ims.sh`. Important tables:

| Table | Role |
|-------|------|
| `subscriber` | Username, domain, password (digest) |
| `location` | Registered Contacts (`usrloc` db_mode 2) |
| `dispatcher` | Destination sets (unused until you fill it) |
| `acc` / `missed_calls` | CDRs if you turn accounting on |

Lab subscribers are inserted by `scripts/05_provision_subscribers.sh` (password `ims_lab_pass`, domain from `IMS_DOMAIN`).

## IMS-specific modules (not in this lab cfg — learn the names)

When you move to a “real” Kamailio IMS:

| Area | Typical modules / functions |
|------|-----------------------------|
| P-CSCF | `ims_usrloc_pcscf`, `ims_registrar_pcscf`, `ims_ipsec_pcscf`, `ims_qos` (Rx) |
| I-CSCF | `ims_icscf`, Diameter Cx `LIR`/`UAR` |
| S-CSCF | `ims_registrar_scscf`, `ims_auth` (AKA), `ims_usrloc_scscf`, ISC to ASes |
| Diameter | `cdp` / `cdp_avp` (C Diameter Peer) |
| Presence / RCS | `presence`, `pua`, … |
| Media | `rtpengine` |

You do **not** need to memorise parameters now. You **do** need to know: **this lab is the simplified cousin** of that stack.

## RTPEngine (optional later)

Kamailio `rtpengine` module controls the **rtpengine** daemon (offer/answer SDP rewrite). Use it when:

- UEs cannot send RTP to each other (NAT, different PDNs)
- You need lawful intercept or transcoding
- MCX / conference mixers sit behind a media element

REGISTER tests do not need it.

Next: [`06_tools_sngrep_kamctl.md`](06_tools_sngrep_kamctl.md).
