# 16 — Next level: real VoLTE, media, and MCX

You can **use Kamailio as IMS for LTE** in the lab sense: P-CSCF address in PCO, SIP REGISTER/INVITE through P/I/S. Production VoLTE and MCX add layers this repo documents in `docs/SPECIAL_NOTES_REAL_LTE_MCX.md`. This lesson is the study map for that document.

## Keep vs replace

| Keep | Replace when going live |
|------|-------------------------|
| Kamailio CSCF idea, DNS tree, Gm on 5060/TLS | Digest `ims_lab_pass` |
| Three-role signalling knowledge | Single-host port trick as architecture |
| Open5GS as *a* EPC | Or vendor EPC — IMS still sits on IMS APN |
| srsUE as SIP test tool | Real ISIM handsets |

## Recommended upgrade order (technical, not calendar)

1. **Reliable Gm** — REGISTER 200 from the IMS PDN with sngrep proof (you are here).
2. **Split CSCFs** — one listen IP per role; DNS SRV for I-CSCF; `$du` and dispatcher lists.
3. **Media** — RTPEngine (or UE-to-UE RTP on IMS pool). Prove one AMR/AMR-WB call.
4. **IMS-AKA + IPsec** — real UEs; Cx to an IMS HSS (or Open5GS HSS if you enable that path).
5. **Rx/N5** — dedicated bearers (QCI 1 voice; 69/70 MCX).
6. **MMTel / iFC** — supplementary services (HOLD, CONF) via an AS (often FreeSWITCH/Yate/commercial).
7. **MCX AS** — MCPTT/MCData/MCVideo; SIP + HTTP; still hang off S-CSCF ISC.

## Kamailio IMS module projects to read (after this lab cfg)

Search upstream docs for:

- `ims_auth`, `ims_registrar_scscf`, `ims_icscf`, `ims_usrloc_pcscf`
- `cdp` Diameter
- Community **Kamailio IMS** example configs (often paired with Open5GS)

Treat them as a **second codebase**. Do not paste them over `kamailio-lab.cfg` until you can explain every `route[]` you delete.

## MCX in one paragraph

Mission-critical services are **application servers** plus media. The UE still **registers to IMS**. MCPTT then uses additional SIP (PUBLISH/SUBSCRIBE/INVITE) and HTTP to the MCX server. Your P-CSCF must stay on the path; QoS QCIs differ from conversational voice. Details: `docs/SPECIAL_NOTES_REAL_LTE_MCX.md`.

## Hardening checklist (short)

- Separate NIC/VRF for UE-facing SIP vs management
- TLS 5061 or IPsec on Gm
- Rate-limit REGISTER
- HA for S-CSCF usrloc (DB mode, replication)
- NTP everywhere (AKA and Diameter)
- Do not expose 5060 to the internet

## You are ready to “use it as IMS for LTE” when

- You can bring up Machine 1 from `01_IMS_Kamailio/README.md` without copying commands blindly.
- You can point an EPC PCO at your P-CSCF and prove REGISTER from an IMS APN.
- You can tell an engineer which 3GPP interfaces are missing (Cx, Rx, ISC) and why the lab still works.

Return to [`CHEATSHEET.md`](CHEATSHEET.md) during operations.
