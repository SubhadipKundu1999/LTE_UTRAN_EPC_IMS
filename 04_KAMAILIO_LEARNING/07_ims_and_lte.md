# 07 — IMS on LTE (the picture you must not mix up)

**IMS** (IP Multimedia Subsystem) is a **service network**. **LTE/EPC** is an **access and packet core**. VoLTE = IMS voice **using LTE as the access**.

```text
  UE  --Uu--  eNB  --S1--  EPC (MME/SGW/PGW)
                            │
                            │  PDN: APN "internet"  → 10.45.0.0/16  (data)
                            │  PDN: APN "ims"       → 10.46.0.0/16  (SIP/RTP)
                            │
                            │  PCO: P-CSCF = 10.195.138.10
                            ▼
                         Kamailio IMS
```

If the UE has only the internet APN, SIP to the P-CSCF often **fails** (wrong VRF/pool, no route, firewall). VoLTE needs the **IMS APN** (or a well-designed always-on IMS PDN).

## What EPC must do for IMS (Open5GS in this repo)

From `shared/ip_plan/lab_network.env` and `02_LTE_EPC_Open5GS`:

1. Subscriber allowed on APN `ims`.
2. UE address from `UE_POOL_IMS` (`10.46.0.0/16`).
3. **P-CSCF address** in NAS **PCO** (Protocol Configuration Options) = `IMS_HOST`.
4. Routing/firewall: `10.46.0.0/16` can reach `10.195.138.10:5060` (and DNS 53 if used).

Kamailio does not configure any of that. If REGISTER never appears in `sngrep` on Machine 1, debug **EPC/RAN first**.

## 3GPP IMS identities (learn the acronyms)

| Acronym | Meaning | Lab |
|---------|---------|-----|
| **IMPI** | Private identity (like a username), often `imsi@ims...` | IMSI-based user |
| **IMPU** | Public identity (like a SIP URI others call) | `sip:IMSI@IMS_DOMAIN` |
| **IMSI** | SIM identity for LTE | `001010000000001` |
| **ISIM** | IMS app on UICC (real VoLTE) | Soft UE: simulated |
| **CSCF** | Call Session Control Function | P / I / S on one Kamailio |

## CSCF roles (one sentence each)

- **P-CSCF** — first IMS hop; sits at the edge toward the UE; in production: IPsec/TLS, assert identity, Rx for QoS.
- **I-CSCF** — entry to the home IMS; during REGISTER asks HSS **which S-CSCF**; hides topology.
- **S-CSCF** — the subscriber’s SIP server: authenticate, store registration, route sessions, trigger application servers (MMTel, MCX).

Lab mapping:

| Role | IP | Port |
|------|-----|------|
| P-CSCF | 10.195.138.10 | 5060 |
| I-CSCF | 10.195.138.10 | 4060 |
| S-CSCF | 10.195.138.10 | 6060 |

## VoLTE dedicated bearers (QCI)

Signalling often uses QCI **5**. Voice RTP uses QCI **1**. That QoS is **EPC PCRF + P-CSCF Rx**, not something `t_relay()` does. Soft lab usually runs SIP on the default IMS PDN without a dedicated voice bearer. Calls may still work as “best effort” if RTP can flow.

## Attach vs register (order)

1. LTE attach (NAS) → default PDN (often internet).
2. IMS PDN connect (APN `ims`) → UE IP in 10.46/16 + P-CSCF PCO.
3. SIP REGISTER to P-CSCF.
4. Then INVITE (Mo voice, MT voice, SMS over IP, MCX).

Skip 2 → skip 3.

Next: [`08_pcscf.md`](08_pcscf.md).
