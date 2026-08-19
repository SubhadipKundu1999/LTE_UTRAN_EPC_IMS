# 00 — How to study

Kamailio looks hard because three subjects arrive at once:

1. **SIP** — the signalling language
2. **Kamailio** — a programmable SIP proxy (config is a script, not a GUI)
3. **IMS** — 3GPP’s way of using SIP for mobile (CSCF roles, ISIM, APNs)

Learn them in that order. Do not start by editing `kamailio.cfg` on day one.

## Suggested pace

| Session | Read | Do |
|---------|------|----|
| 1 | 01 + 02 | Draw one REGISTER ladder on paper |
| 2 | 03 + 04 + 05 | Open `kamailio-lab.cfg` and find `request_route` |
| 3 | 06 | Install `sngrep` on any Linux box; capture any SIP if you have it |
| 4 | 07–11 | Map CSCF ports 5060 / 4060 / 6060 from memory |
| 5 | 12–14 | Trace the lab REGISTER path against the cfg |
| 6 | 15 | Run the exercises on Machine 1 |
| 7 | 16 | Read the real-LTE notes once; do not mix them into the lab |

## Rules that save time

- **One change at a time.** If you edit the cfg, restart Kamailio, then capture SIP. Never change DNS, auth, and routing together.
- **Ports are roles in this lab.** Same IP `10.195.138.10`; P/I/S-CSCF are distinguished by **listen port**, not by three VMs.
- **IMS is not the EPC.** Open5GS attaches the UE and gives it an IP + P-CSCF address. Kamailio never speaks S1AP.
- **REGISTER first, INVITE later.** If REGISTER is not `200 OK`, there is no location to call.

## Mental model (keep this)

```
Radio + core (srsRAN + Open5GS)
        │  gives UE an IP on APN "ims"
        │  tells UE: P-CSCF = 10.195.138.10
        ▼
SIP signalling (Kamailio)
        │  REGISTER / INVITE / BYE
        ▼
Optional media (RTPEngine, MGW, MCX) — not required to learn signalling
```

Next: [`01_what_is_sip.md`](01_what_is_sip.md).
