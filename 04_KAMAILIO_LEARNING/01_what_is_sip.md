# 01 — What is SIP?

**SIP** (Session Initiation Protocol, RFC 3261) sets up, modifies, and tears down **sessions**. For voice/video those sessions later carry **RTP** media. SIP itself is mostly text signalling, like a specialised HTTP.

VoLTE and IMS use SIP because 3GPP standardised “IP Multimedia” around it. LTE radio (Uu) and EPC (S1, GTP) only **carry** those IP packets. They do not replace SIP.

## SIP vs things it is not

| Thing | Role |
|-------|------|
| SIP | Signalling: “who is calling whom, with what codecs, where to send RTP” |
| SDP | Body inside INVITE/200: media addresses and codecs |
| RTP | Actual voice/video packets (not SIP) |
| Diameter (Cx, Rx, Gx) | AAA / policy in IMS and EPC — separate from SIP |
| GTP-U | User-plane tunnel in LTE — the pipe SIP/RTP ride in after attach |

## Client / proxy / registrar (the three jobs)

A **UA** (user agent) is a phone, srsUE IMS stack, or `pjsua`. It sends REGISTER and INVITE.

A **proxy** forwards SIP. It may add `Record-Route` so later messages stay on the path. Kamailio is usually a proxy.

A **registrar** stores “this Address-of-Record is currently at this Contact IP:port”. In IMS that job belongs to the **S-CSCF** (`usrloc` + `registrar` modules in this lab).

One Kamailio process can be proxy **and** registrar. This lab does both on one host.

## Addressing: URI, not phone numbers only

SIP addresses look like email:

```text
sip:001010000000001@ims.mnc001.mcc001.3gppnetwork.org
```

That is an **IMPU**-style public identity in this lab (IMSI used as the user part). Real operators also use `tel:+...` and `sip:+msisdn@ims...`.

Important pieces:

- **Request-URI (`$ru` in Kamailio)** — who this request is for (or the next hop in some flows).
- **From / To** — logical identities (To does not always mean “callee IP”).
- **Contact** — where this UA can be reached **now**.
- **Via** — return path for responses (each hop adds a Via).
- **Call-ID + From-tag + To-tag** — identify a **dialog**.

## Transport

SIP runs over **UDP**, **TCP**, or **TLS**. This lab uses:

- P-CSCF: UDP and TCP **5060**
- I-CSCF: UDP **4060**
- S-CSCF: UDP **6060**

UDP is the classic VoIP default. TCP helps with large messages (IMS headers get big). TLS (`5061`) is for real deployments; this lab does not require it.

## Why a proxy in the middle?

Without a proxy, two phones must know each other’s current IP. On LTE the UE IP on the IMS APN changes, NAT/firewall exists, and the network must **authenticate**, **apply policy**, and **charge**. IMS CSCFs are those network-controlled SIP hops.

Next: [`02_sip_messages_and_dialogs.md`](02_sip_messages_and_dialogs.md).
