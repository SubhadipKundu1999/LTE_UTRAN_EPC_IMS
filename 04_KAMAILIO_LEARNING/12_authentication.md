# 12 — Authentication: lab digest vs IMS-AKA

If you remember one security lesson: **this lab is Digest; real LTE IMS is AKA (usually with IPsec).**

## Lab: HTTP Digest (RFC 2617 style, SIP)

S-CSCF:

```text
www_authorize("__IMS_DOMAIN__", "subscriber")
www_challenge("__IMS_DOMAIN__", "0")
```

Flow:

1. REGISTER without credentials → **401** + `WWW-Authenticate` (nonce, realm = IMS domain).
2. UE computes response = f(username, password, realm, nonce, URI).
3. REGISTER with `Authorization` → 200 + `save(location)`.

Provisioning: MariaDB `subscriber` table, password **`ims_lab_pass`**, username = IMSI, domain = `IMS_DOMAIN` (`scripts/05_provision_subscribers.sh`).

`modparam("auth_db", "calculate_ha1", 1)` tells Kamailio how to treat the password column. If you see **401 forever**:

- Domain in challenge ≠ domain in From/To / subscriber row
- Wrong password
- `username` not IMSI
- Clock/nonce issues (rare in lab)

## Real VoLTE: IMS-AKA

- Keys live on **ISIM** (or USIM-derived) — same family as LTE EPS-AKA but **IMS-specific**.
- S-CSCF fetches authentication vectors from **HSS over Diameter Cx** (MAR/MAA).
- Challenge is `WWW-Authenticate` with **algorithm=AKAv1-MD5** (and related fields), not a static password.
- After AKA, **IPsec** (or TLS) often protects UE ↔ P-CSCF. SIP ports change to the negotiated protected ports.

Soft UE / `pjsua` in this repo use **digest** so you can bring up signalling without an ISIM.

## Identities in auth

| Field | Digest lab | IMS-AKA |
|-------|------------|---------|
| username (IMPI) | IMSI | `IMSI@ims.mnc...` or ISIM IMPI |
| realm | `IMS_DOMAIN` | same style 3GPP realm |
| public ID (IMPU) | SIP URI in From/To | may differ from IMPI; HSS maps them |

## What you should do as you grow

1. Keep lab digest until REGISTER 200 is boringly reliable.
2. Then study Cx and `ims_auth` — do not bolt AKA onto `kamailio-lab.cfg` blindly.
3. Never put `ims_lab_pass` on a real UE fleet.

Next: [`13_read_the_lab_config.md`](13_read_the_lab_config.md) — the cfg as a textbook.
