# 04 — Learn Kamailio (beginner → LTE IMS)

This folder is a **self-study course**. Goal: you can read SIP, operate Kamailio, and use this lab’s stack as an **IMS core for LTE / VoLTE**.

It is written against **this repository**. Lab IPs, ports, and configs are the real ones in `01_IMS_Kamailio/`, not generic textbook values.

| Lab fact | Value |
|----------|--------|
| IMS host | `10.195.138.10` |
| P-CSCF | UDP/TCP `5060` |
| I-CSCF | UDP `4060` |
| S-CSCF | UDP `6060` |
| IMS domain | `ims.mnc001.mcc001.3gppnetwork.org` |
| IMS APN / UE pool | `ims` / `10.46.0.0/16` |
| Config template | `01_IMS_Kamailio/configs/kamailio/kamailio-lab.cfg` |

---

## How to use this course

1. Read lessons **in order**. Each file assumes the previous ones.
2. When a lesson says **Lab**, open the matching file under `01_IMS_Kamailio/`.
3. Do the tasks in [`15_practice_exercises.md`](15_practice_exercises.md). Do not skip them.
4. Keep [`CHEATSHEET.md`](CHEATSHEET.md) and [`GLOSSARY.md`](GLOSSARY.md) open while you work.

You do **not** need all three lab machines to study lessons 01–06. You **do** need Machine 1 (IMS) for 13–15, and the full three-machine lab for LTE REGISTER.

---

## Course map

### Track A — SIP and Kamailio from zero

| # | File | You will be able to |
|---|------|---------------------|
| 00 | [`00_how_to_study.md`](00_how_to_study.md) | Study without getting lost |
| 01 | [`01_what_is_sip.md`](01_what_is_sip.md) | Explain SIP vs HTTP, why VoLTE uses SIP |
| 02 | [`02_sip_messages_and_dialogs.md`](02_sip_messages_and_dialogs.md) | Read a REGISTER / INVITE ladder |
| 03 | [`03_kamailio_first_principles.md`](03_kamailio_first_principles.md) | Say what Kamailio is and is not |
| 04 | [`04_config_language.md`](04_config_language.md) | Read `request_route` / `route[]` |
| 05 | [`05_modules_you_need.md`](05_modules_you_need.md) | Name the modules this lab loads |
| 06 | [`06_tools_sngrep_kamctl.md`](06_tools_sngrep_kamctl.md) | Capture SIP and query usrloc |

### Track B — IMS on LTE (the job this lab exists for)

| # | File | You will be able to |
|---|------|---------------------|
| 07 | [`07_ims_and_lte.md`](07_ims_and_lte.md) | Place IMS on top of EPC (APN, PCO, bearers) |
| 08 | [`08_pcscf.md`](08_pcscf.md) | Explain the P-CSCF job in VoLTE |
| 09 | [`09_icscf.md`](09_icscf.md) | Explain I-CSCF and Cx (lab vs real) |
| 10 | [`10_scscf.md`](10_scscf.md) | Explain S-CSCF auth, location, routing |
| 11 | [`11_dns_and_pco.md`](11_dns_and_pco.md) | Use NAPTR/SRV and P-CSCF in PCO |
| 12 | [`12_authentication.md`](12_authentication.md) | Digest in this lab vs IMS-AKA on real LTE |
| 13 | [`13_read_the_lab_config.md`](13_read_the_lab_config.md) | Walk `kamailio-lab.cfg` line by line |
| 14 | [`14_register_and_invite_walkthrough.md`](14_register_and_invite_walkthrough.md) | Trace REGISTER 401 → 200 and INVITE |
| 15 | [`15_practice_exercises.md`](15_practice_exercises.md) | Prove you can operate the IMS |
| 16 | [`16_next_level_volte_mcx.md`](16_next_level_volte_mcx.md) | Know what to add for real VoLTE / MCX |

---

## What “that level” means (exit criteria)

When you finish, you should be able to:

- Draw UE → P-CSCF → I-CSCF → S-CSCF for REGISTER and INVITE.
- Explain why the UE needs an **IMS PDN** (`10.46.0.0/16`) and a **P-CSCF address** (`10.195.138.10`).
- Point to the exact `route[PCSCF]`, `route[ICSCF]`, `route[SCSCF]` blocks in this lab.
- Use `sngrep`, `ss`, `dig NAPTR`, and Kamailio logs to debug a failed REGISTER.
- List what this lab **simplifies** (digest auth, one host, no RTPEngine, no Rx) so you do not confuse lab success with production VoLTE.

---

## Related repo docs (operations, not teaching)

- [`01_IMS_Kamailio/README.md`](../01_IMS_Kamailio/README.md) — install this machine
- [`docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md) — three-machine picture
- [`docs/INTEGRATION_3_MACHINES.md`](../docs/INTEGRATION_3_MACHINES.md) — bring-up order
- [`docs/SPECIAL_NOTES_REAL_LTE_MCX.md`](../docs/SPECIAL_NOTES_REAL_LTE_MCX.md) — real UE / MCX
