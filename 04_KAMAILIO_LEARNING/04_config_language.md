# 04 — Kamailio config language

File: `01_IMS_Kamailio/configs/kamailio/kamailio-lab.cfg` (installed as `/etc/kamailio/kamailio.cfg`).

Kamailio cfg is **not** YAML. It is a C-like routing language plus preprocessor.

## Preprocessor

```text
#!define WITH_MYSQL
#!KAMAILIO
include_file "/etc/kamailio/lab-defines.cfg"
```

- `#!define` turns features on; many example cfgs wrap blocks in `#!ifdef`.
- `include_file` pulls in generated defines from `scripts/03_configure_ims.sh`.
- Placeholders like `__PCSCF_IP__` are **not** Kamailio syntax. The configure script **sed**-replaces them before install.

## Global section (before routing)

Typical items:

- `debug=`, `log_facility=` — syslog verbosity
- `listen=udp:IP:PORT` — sockets (this lab: 5060, 4060, 6060)
- `alias=` — domains this proxy considers **local**
- `children=` — worker count
- `mpath=` — where `.so` modules live
- `loadmodule "tm.so"` — load a plugin
- `modparam("tm", "fr_timer", 30000)` — module settings

Order matters: **load module, then modparam, then routing**.

## Routing blocks

| Block | When it runs |
|-------|----------------|
| `request_route { }` | Every new request (entry point) |
| `route[NAME] { }` | Called with `route(NAME);` |
| `onreply_route { }` | SIP responses |
| `failure_route[NAME]` | After `t_on_failure` + relay failure (lab has a stub) |
| `branch_route` / `onsend_route` | Advanced; not required yet |

## Control flow

```text
if (is_method("REGISTER")) {
    $du = "sip:10.195.138.10:4060";
    route(RELAY);
    exit;
}
```

- **`exit`** stops script for this message (after you replied or relayed).
- **`return`** returns from a `route[]` to the caller (like a function return).
- Forgetting `exit` after `t_relay()` can double-process; this lab’s `route[RELAY]` always `exit`s.

## Setting the next hop

| Mechanism | Use |
|-----------|-----|
| `$du = "sip:ip:port"` | Force destination (lab P-CSCF → I-CSCF) |
| `rewritehostport(...)` | Change R-URI host |
| `lookup("location")` | Replace R-URI with registered Contact |
| `dispatcher` | Load-balance (loaded in lab, not used in routes yet) |

`$du` is the workhorse in this lab: P-CSCF always sends REGISTER to I-CSCF port 4060; I-CSCF always sends to S-CSCF 6060.

## Common functions (lab)

| Function | Module | Effect |
|----------|--------|--------|
| `mf_process_maxfwd_header("10")` | maxfwd | Decrement Max-Forwards; 483 if loop |
| `sanity_check(...)` | sanity | Drop garbage SIP |
| `record_route()` | rr | Insert Record-Route on INVITE |
| `loose_route()` | rr | Follow Route set for in-dialog requests |
| `t_relay()` | tm | Stateful forward |
| `t_check_trans()` | tm | Retransmission / CANCEL matching |
| `www_authorize` / `www_challenge` | auth_db | Digest 401 |
| `save("location")` | registrar | Store Contact in usrloc |
| `lookup("location")` | registrar | Find callee Contact |
| `xlog(...)` | xlog | Log with `$rm`, `$si`, … |
| `sl_send_reply` | sl | Stateless response |

## Flags and `modparam` you will meet

- `usrloc` `db_mode=2`: write location to MySQL **and** keep memory cache (lab).
- `auth_db` `calculate_ha1=1` + `password_column="password"`: store cleartext or HA1 depending on how you provision; lab uses password `ims_lab_pass`.

## How to read a cfg (method)

1. List `listen=` and `alias=`.
2. List `loadmodule`.
3. Start at `request_route`. Draw a flowchart: method → `$Rp` → named route.
4. For each named route, write “REGISTER does X, INVITE does Y”.

Do that on paper for `kamailio-lab.cfg` before lesson 13 (the annotated walk).

Next: [`05_modules_you_need.md`](05_modules_you_need.md).
