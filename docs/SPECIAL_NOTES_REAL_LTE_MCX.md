# SPECIAL NOTES — Reuse this IMS with real LTE + MCX

Audience: you already completed the **3-machine soft lab** (Open5GS + srsRAN + Kamailio) successfully, and now you want to connect **this Kamailio IMS** to an **existing live LTE footprint**:

- Real **UE** handsets / MCX clients  
- Real **eNodeB** (vendor RAN)  
- Real **EPC** (vendor or other core — **not** necessarily Open5GS)  
- **MCX** services (MCPTT / MCData / MCVideo — Mission Critical Services)

These notes are the cut-over guide. Keep the soft lab as a **reference signalling sandbox**; do not point production eNBs at the lab MME.

---

## 1. What you keep vs what you replace

| Lab component | In real deployment |
|---------------|--------------------|
| Soft UE + soft eNB (Machine 3) | **Replace** with real UE + real eNodeB |
| Open5GS EPC (Machine 2) | **Replace** with your production/existing EPC **or** keep Open5GS only if it is your real core |
| Kamailio IMS (Machine 1) | **Keep and harden** — this is the asset you reuse |
| Lab PLMN 001/01, test Ki/OPc | **Replace** with operator PLMN, real USIM/ISIM profiles |
| Digest SIP password lab auth | **Replace** with **IMS-AKA** (and usually **IPsec** toward P-CSCF) |

**Principle:** IMS is an application network on top of EPC PDN connectivity. If real UEs can reach your P-CSCF IP (via IMS APN) and authenticate, your Kamailio IMS can serve them — independent of whether the radio is srsRAN or a commercial eNB.

---

## 2. Target architecture (real LTE + your IMS + MCX)

```
 Real UE (ISIM)          Real eNodeB              Existing EPC
 ─────────────           ───────────              ────────────
      │  LTE-Uu               │ S1                     │
      └───────────────────────┴────────────────────────┤
                                                       │
                              internet APN / default   │
                              ims APN ─────────────────┤
                                                       │
                       PCO / DNS → P-CSCF address      │
                                                       ▼
                                            ┌──────────────────┐
                                            │  Your Kamailio   │
                                            │  IMS (hardened)  │
                                            │  P / I / S-CSCF  │
                                            └────────┬─────────┘
                                                     │
                          SIP / HTTP / media control │
                                                     ▼
                                            ┌──────────────────┐
                                            │  MCX Application │
                                            │  Server (MCPTT/  │
                                            │  MCData/MCVideo) │
                                            └──────────────────┘
```

Optional Diameter:

- **Rx** (P-CSCF ↔ PCRF/PCF) for QoS / dedicated bearers (QCI 1 voice, QCI 69/70 MCX, etc.)
- **Cx/Dx** (I/S-CSCF ↔ HSS/HSS-IMS) if you move off local MariaDB digest to real IMS HSS
- **Gx** remains EPC-internal (PGW ↔ PCRF)

---

## 3. Preconditions on the existing EPC

Before pointing UEs at your IMS, confirm with the EPC owner:

1. **APN `ims`** (or operator IMS APN name) exists and assigns routable UE addresses toward the IMS LAN/VLAN.
2. **P-CSCF address** is delivered in **PCO** (IPv4/IPv6 P-CSCF) **or** UE can resolve IMS domain via operator DNS (NAPTR/SRV).
3. Firewall / routing: UE IMS pool → TCP/UDP **5060** (and **5061** TLS if used) to P-CSCF; RTP/SRTP ports if media terminates near IMS/MCX.
4. If eNB/EPC already have a vendor IMS, plan a **controlled migration** (test IMSI allow-list first).
5. Subscriber provisioning: each test UE needs matching **EPS subscription + IMS subscription** (ISIM IMPI/IMPU).

### Minimal EPC checklist (ask for evidence)

- [ ] Packet capture or vendor trace: PCO contains your P-CSCF IP  
- [ ] UE on IMS PDN can `ping` / reach P-CSCF (ICMP may be blocked — use SIP OPTIONS)  
- [ ] No CGNAT hairpin issues between UE pool and IMS host  
- [ ] Correct DNS search domain for `ims.mncXXX.mccYYY.3gppnetwork.org`

---

## 4. Hardening Kamailio before production UEs

Lab config is intentionally simple (digest, single host, open LAN). For real UE/MCX:

### 4.1 Security

- Enable **IMS-AKA** (AKA with ISIM) — do not rely on `ims_lab_pass` digest.
- Prefer **IPsec (ESP)** between UE and P-CSCF (`ipsec-tools` / `strongSwan` + Kamailio `ipsec` / `ims_ipsec_pcscf` patterns) or **SIP TLS (5061)** per operator policy.
- Separate management plane from UE-facing SIP interfaces (VRFs/VLANs).
- Rate-limit REGISTER storms; monitor with Homer / sipcapture / sngrep only on mirrored ports.

### 4.2 High availability & capacity

- Split **P-CSCF / I-CSCF / S-CSCF** onto dedicated VMs (not one IP/three ports).
- Front P-CSCF with anycast or LB only if session affinity / Reg-Event is understood.
- Externalise DB (MariaDB Galera / Postgres) and use `usrloc` DB mode suitable for HA.
- Add **RTPEngine** (or vendor media) if you terminate voice/MCX media in your domain.

### 4.3 Identity & numbering

- Align IMPU with MSISDN / tel URI used by MCX (often `sip:+E164@domain` and `tel:+E164`).
- Import service profiles (iFC) so REGISTER third-party registers toward **MCX AS**.
- Example iFC idea: on REGISTER success, S-CSCF triggers AS for MCPTT user service.

### 4.4 Interworking with real HSS

Two common patterns:

**A. Kamailio + dedicated IMS HSS (PyHSS / commercial HSS)**  
EPC HSS stays on LTE auth; IMS HSS handles Cx. Good when EPC is closed vendor gear.

**B. Vendor HSS already exposes Cx**  
Point I/S-CSCF Diameter Cx to that HSS; remove lab MariaDB auth path.

Do **not** expect Open5GS HSS (used in the soft lab) to be a drop-in Cx IMS HSS for commercial UEs without extra components.

---

## 5. MCX-specific integration notes

MCX (3GPP Mission Critical) typically needs:

| Plane | What IMS provides | What MCX AS provides |
|-------|-------------------|----------------------|
| Identity | IMPU / IMS registration | MCPTT ID mapping, affiliation |
| Signalling | SIP REGISTER, INVITE, MESSAGE, REFER | Floor control, group mgmt (often HTTP + SIP) |
| Media | Bearer via EPC (QCI) + RTP paths | MCPTT voice / MCVideo media servers |
| QoS | Rx toward PCRF for dedicated bearers | Requests priority / pre-emption |

### Practical steps

1. Keep **P-CSCF** as the only UE-facing SIP entry (MCX clients on UE use IMS).
2. Provision **initial filter criteria (iFC)** on S-CSCF so MCX AS receives third-party REGISTER and session triggers.
3. Open routes from S-CSCF to MCX AS SIP URI (and HTTP APIs if your MCX stack needs CSCF-side HTTP).
4. Coordinate **QCI/5QI** with EPC PCRF: MCPTT often uses mission-critical QCIs (e.g. 65/66/69/70 depending on release/operator profile) — lab QCI 9 is not enough for production MCX SLA.
5. Time sync: run **NTP/PTP** on IMS, EPC, MCX, eNB — MCX floor control is timing-sensitive.
6. Test order with real gear:
   1. LTE attach + IMS APN only  
   2. SIP REGISTER (IMS-AKA)  
   3. P2P MCPTT call (two UEs)  
   4. Group affiliation + group call  
   5. Pre-emption / emergency priority cases  

### If MCX already works with another IMS

- Mirror **only** the CSCF signalling interfaces first (shadow / test APN).
- Export vendor iFC / DNS / P-CSCF list and map 1:1 onto Kamailio.
- Run **dual registration** test IMSIs on your IMS while production IMS serves the rest.

---

## 6. Cut-over procedure (recommended)

### Phase A — Parallel test APN

1. Create APN `ims-lab` (or secondary IMS APN) on real EPC pointing P-CSCF to your Kamailio.
2. Whitelist 1–2 engineering USIMs / MCX test clients.
3. Capture: S1 (optional), GTP-U, SIP, Diameter Rx (if enabled).
4. Pass criteria: REGISTER 200, re-REGISTER, INVITE success, MCX basic call.

### Phase B — Align security & HSS

1. Move from digest → IMS-AKA.  
2. Enable IPsec/TLS as required by UE vendors.  
3. Connect Cx to real IMS HSS or PyHSS synced with EPS identities.

### Phase C — Rx / dedicated bearers

1. Enable Diameter **Rx** between P-CSCF and PCRF.  
2. Verify dedicated bearer creation on INVITE (voice/MCX).  
3. Confirm release on BYE.

### Phase D — Production APN switch

1. Change PCO/DNS on main `ims` APN to new P-CSCF (maintenance window).  
2. Monitor REGISTER success rate, 403/401 spikes, ASR/CSR.  
3. Keep rollback: previous P-CSCF IP ready in EPC config.

---

## 7. Networking patterns that usually bite teams

| Issue | Symptom | Mitigation |
|-------|---------|------------|
| UE IMS pool cannot route to P-CSCF | REGISTER timeout | Add routes/firewall; place P-CSCF on IMS APN-facing VRF |
| NAT between UE and P-CSCF | Contact/Via broken | Avoid NAT; or enable SIP ALG alternatives (fix/outbound, fix contact) |
| Wrong realm / IMPI | 401 loops | Match ISIM domain to CSCF realm |
| PCRF Rx down | Call OK but no QCI1/MCX QCI | Fix Diameter; calls may still signal without QoS |
| MTU 1500 on GTP | SIP fragmented / drops | Lower MSS / set MTU ~1400 on IMS path |
| Geometry: IMS far from EPC | High SIP RTT | Co-locate P-CSCF near PGW user-plane exit |

---

## 8. Mapping from this repo to production

| Repo artifact | Production action |
|---------------|-------------------|
| `01_IMS_Kamailio` | Become the IMS engineering baseline; split configs per CSCF role |
| `shared/ip_plan/lab_network.env` | Replace with operator IP plan / secrets vault (do not keep Ki in git) |
| `02_LTE_EPC_Open5GS` | Reference for APN+PCO behaviour; retire if using vendor EPC |
| `03_SOFT_eNodeB_LTE_UE` | Keep as signalling regression lab beside production |
| `docs/INTEGRATION_3_MACHINES.md` | Lab only |
| **This file** | Live cut-over checklist |

---

## 9. Security warning

- Lab Ki/OPc and SIP passwords are **public test values** — never reuse in a real network.  
- Do not expose P-CSCF to the public Internet without SBC / topology hiding.  
- Treat MCX as safety-critical: require change control, audit logs, and lawful intercept procedures per your jurisdiction.

---

## 10. Quick “ready for real UE” gate

Only proceed when **all** are true:

- [ ] Soft lab REGISTER and attach tests green  
- [ ] Kamailio on dedicated IMS VLAN reachable from real IMS APN pool  
- [ ] IMS-AKA (or approved auth) validated with at least one real ISIM  
- [ ] DNS/PCO documents signed off by EPC team  
- [ ] MCX AS iFC / routing dry-run completed  
- [ ] Rollback P-CSCF plan written and tested  
- [ ] Monitoring (SIP 4xx/5xx, Rx failures, CPU) in place  

When that gate passes, your **built IMS** is ready to sit in front of the real LTE + MCX world — with radio and EPC owned by the existing network, and Kamailio owning CSCF + MCX application triggering.
