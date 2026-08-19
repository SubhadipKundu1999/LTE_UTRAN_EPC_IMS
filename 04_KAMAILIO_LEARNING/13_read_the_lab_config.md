# 13 — Read the lab config (guided tour)

Open `01_IMS_Kamailio/configs/kamailio/kamailio-lab.cfg` next to this page. After install, the live file is `/etc/kamailio/kamailio.cfg` with IPs filled in.

## 1. Feature flags and include

`WITH_MYSQL`, `WITH_AUTH`, `WITH_USRLOCDB`, `WITH_DEBUG` document intent. `include_file` loads `/etc/kamailio/lab-defines.cfg` from `03_configure_ims.sh`.

## 2. Listens and aliases

Three UDP listens (P/I/S) plus TCP on P-CSCF. `alias` lists the IMS domain and `pcscf.` / `icscf.` / `scscf.` names so Request-URIs to those hosts are **local**.

If you change `IMS_DOMAIN` in `lab_network.env`, re-run configure or aliases will not match REGISTER.

## 3. Modules and DB URLs

`usrloc` `db_mode` **2**: cache + MySQL.  
`auth_db` points at the same DB.  
`registrar` `default_expires` **600**: UEs should re-REGISTER within that or they vanish from `location`.

## 4. `request_route` — the dispatcher

Sequence:

1. `xlog` every request (method, R-URI, source, local dest port).
2. Max-Forwards → 483.
3. `sanity_check` → drop junk.
4. CANCEL: if transaction exists, relay.
5. INVITE/SUBSCRIBE: `record_route()`.
6. Transaction precheck (retransmissions).
7. **Switch on `$Rp`:** 5060 P, 4060 I, 6060 S.
8. Default: P-CSCF.

This is the most important 40 lines in the repo for IMS learning.

## 5. `route[PCSCF]`

- REGISTER always to I-CSCF (`$du`).
- Initial INVITE-like methods to S-CSCF (`$du`) — lab shortcut.
- In-dialog: `loose_route()`.
- ACK tied to transaction.
- Else 405.

**Exercise:** What happens if a UE sends REGISTER to port 6060 by mistake? Answer: `$Rp` selects S-CSCF immediately; I-CSCF is skipped; still may auth if subscriber exists. Do not do that in “real IMS” thinking.

## 6. `route[ICSCF]`

Unconditional S-CSCF. Replace this later with Diameter UAR + dispatcher list of S-CSCFs.

## 7. `route[SCSCF]`

Digest + `save` on REGISTER.  
`lookup` on initial INVITE.  
404 if not registered.

**Exercise:** Why can MO INVITE still work without a second UE if you INVITE yourself? `lookup` finds your own Contact — a useful loopback test, ugly as a product.

## 8. `route[RELAY]`

`t_relay()` or `sl_reply_error()`. Always `exit`.

## 9. `onreply_route`

Logs `$rs` (status). You should see 401 and 200 here during REGISTER.

## 10. Role snippet files

`pcscf.cfg` / `icscf.cfg` / `scscf.cfg` in `configs/kamailio/` are **listen notes** copied to `/etc/kamailio/`. The **logic** is the unified `kamailio-lab.cfg`. Do not expect three running daemons unless you split them yourself.

## 11. systemd

`01_IMS_Kamailio/configs/systemd/kamailio-ims.service` plus `scripts/06_start_ims.sh` start the daemon. Restart order: MariaDB → BIND9 → Kamailio (`docs/OPERATIONS.md`).

Next: [`14_register_and_invite_walkthrough.md`](14_register_and_invite_walkthrough.md).
