# Glossary

| Term | Meaning |
|------|---------|
| **AKA** | Authentication and Key Agreement (USIM/ISIM) |
| **AOR** | Address of Record — the public SIP identity that is registered |
| **APN** | Access Point Name — PDN name (`internet`, `ims`) |
| **AS** | Application Server (MMTel, MCX) triggered from S-CSCF |
| **Call-ID** | Dialog/transaction correlation header |
| **Contact** | Current reachable URI of a UA |
| **CSCF** | Call Session Control Function (P/I/S) |
| **Cx** | Diameter I/S-CSCF ↔ HSS |
| **Dialog** | SIP relationship after INVITE 2xx (Call-ID + tags) |
| **Digest** | Password-based SIP auth (this lab) |
| **ENUM** | E.164 number → URI mapping |
| **Gm** | UE ↔ P-CSCF SIP interface |
| **HA1** | MD5(username:realm:password) used in Digest |
| **HSS** | Home Subscriber Server |
| **iFC** | Initial Filter Criteria — when to invoke an AS |
| **I-CSCF** | Interrogating CSCF |
| **IMPI / IMPU** | IMS private / public identity |
| **IMS** | IP Multimedia Subsystem |
| **IMSI** | International Mobile Subscriber Identity |
| **ISC** | IMS Service Control (S-CSCF ↔ AS) |
| **ISIM** | IMS SIM application |
| **lookup()** | Kamailio: find Contact in usrloc |
| **loose_route()** | Follow Route set for in-dialog requests |
| **MAR/UAR/LIR/SAR** | Diameter Cx operations |
| **MCX** | Mission Critical services (MCPTT/Data/Video) |
| **MMTel** | IMS Multimedia Telephony (VoLTE services) |
| **Mw** | SIP between CSCFs |
| **NAPTR/SRV** | DNS records for SIP service discovery |
| **P-CSCF** | Proxy CSCF — UE’s first hop |
| **PCO** | Protocol Configuration Options — can carry P-CSCF IP |
| **PDN** | Packet Data Network (the IP session for an APN) |
| **QCI** | QoS Class Identifier (5 signalling, 1 voice, …) |
| **Record-Route** | Proxy stays in the path |
| **REGISTER** | Bind AOR to Contact |
| **RTP / RTPEngine** | Media packets / Kamailio-controlled media relay |
| **Rx** | Diameter P-CSCF ↔ PCRF for QoS |
| **save()** | Kamailio: store registration |
| **S-CSCF** | Serving CSCF |
| **SDP** | Session Description Protocol (inside INVITE) |
| **SIP** | Session Initiation Protocol |
| **sngrep** | Ncurses SIP capture tool |
| **$du** | Kamailio destination URI (next hop) |
| **$Rp** | Local receive port (lab role switch) |
| **t_relay()** | Stateful SIP forward |
| **Transaction** | One request + responses (`tm` module) |
| **UA** | User Agent (phone, pjsua, srsUE IMS) |
| **usrloc** | Location database module |
| **Via** | Response return path |
| **VoLTE** | Voice over LTE (IMS voice on LTE access) |
| **WWW-Authenticate** | 401 challenge (registrar) |

See also: [`CHEATSHEET.md`](CHEATSHEET.md).
