# 14 — REGISTER and INVITE walkthrough (this lab)

Use this as a **trace script**. Sit on Machine 1 with `sudo sngrep` and `journalctl -u kamailio -f`.

## REGISTER (success)

```text
UE (10.46.0.x:5060)
  -- REGISTER no auth -->  P-CSCF :5060
                              -- relay $du --> I-CSCF :4060
                                                  -- relay $du --> S-CSCF :6060
                                                                       www_challenge
  <-- 401 Unauthorized  -----------------------------------------------
UE
  -- REGISTER + Authorization --> P :5060 --> I :4060 --> S :6060
                                                                       www_authorize OK
                                                                       save(location)
  <-- 200 OK + Contact/Expires ----------------------------------------
```

Log lines to expect:

- `[IMS] REGISTER ... dst=...:5060`
- `[P-CSCF] REGISTER`
- `[IMS] REGISTER ... dst=...:4060`
- `[I-CSCF] REGISTER`
- `[S-CSCF] REGISTER`
- `[IMS-REPLY] 401`
- then the same with 200

MariaDB: a row appears in `location`.

`kamctl ul show`: one AOR for `001010000000001`.

## REGISTER (typical failures)

| What you see | Fix |
|--------------|-----|
| No SIP at all | IMS PDN, route, PCO, ufw 5060 |
| REGISTER only on 5060, no 4060 | `$du` / Kamailio not running full cfg / `$Rp` not 5060 |
| 401 loop | password/domain/user; check `subscriber` table |
| 500 / DB errors | MariaDB down, bad `db_url` |
| 483 Too Many Hops | routing loop (wrong `$du` pointing at self without increment logic) |

## OPTIONS smoke test

`07_ims_register_test.sh` may send OPTIONS to P-CSCF. Lab P-CSCF treats OPTIONS like INVITE-ish: forwards to S-CSCF. S-CSCF `lookup` may 404 if nobody registered. **A 404 to OPTIONS still proves the chain is alive.** Prefer REGISTER 200 as the real success criteria.

## INVITE (two IMSIs, same lab)

Preconditions: both UEs registered (IMSI `...001` and `...002`).

```text
UE-A  -- INVITE sip:001010000000002@IMS_DOMAIN --> P-CSCF
         record_route
         $du = S-CSCF (lab)
UE-A  <-- 100 Trying ...
S-CSCF lookup(location) of B
S-CSCF t_relay to B's Contact (10.46.0.y)
         (Route/Record-Route should keep P-CSCF in path)
UE-B  <-- INVITE
UE-B  -- 180 / 200 -->
UE-A  -- ACK -->
RTP: UE-A <-> UE-B if SDP IPs are reachable on IMS pool
```

If 200 OK SIP works but **no audio**: SDP `c=` addresses not reachable (typical without RTPEngine). Signalling skill is still done; media is a separate project.

## Where LTE still matters during INVITE

- If the UE loses IMS PDN, Contacts go stale; BYE may not arrive.
- Dedicated bearer (QCI 1) is **not** set up by this cfg; jitter/loss possible.

## Mapping to 3GPP names (so you can read specs)

| Lab hop | 3GPP |
|---------|------|
| UE → :5060 | Gm interface |
| P → I REGISTER | Mw |
| I → HSS (missing) | Cx |
| S → AS (missing) | ISC |
| P → PCRF (missing) | Rx |

You now know **where the lab stops being 3GPP-complete**.

Next: [`15_practice_exercises.md`](15_practice_exercises.md).
