# 02 — SIP messages, transactions, dialogs

If you can read a ladder diagram, Kamailio logs stop looking random.

## Requests you will see in this lab

| Method | Meaning in IMS/VoLTE |
|--------|----------------------|
| **REGISTER** | Bind IMPU to Contact; start/refresh registration |
| **INVITE** | Start a session (call, or some MCX sessions) |
| **ACK** | Completes INVITE 2xx (three-way handshake) |
| **BYE** | End the dialog |
| **CANCEL** | Abort an INVITE that is not yet answered |
| **OPTIONS** | Ping / capability check (lab smoke test uses this) |
| **SUBSCRIBE / NOTIFY** | Events (reg-event, dialog, MWI) — later |
| **PRACK / UPDATE** | Reliable 1xx / mid-dialog changes — real VoLTE uses these often |
| **MESSAGE** | Pager-mode IMS messaging |

## Response classes

| Code | Class | Examples |
|------|-------|----------|
| 1xx | Provisional | `100 Trying`, `180 Ringing`, `183 Session Progress` |
| 2xx | Success | `200 OK` |
| 3xx | Redirect | rare in this lab |
| 4xx | Client error | `401 Unauthorized`, `403`, `404`, `407`, `408` |
| 5xx | Server error | `500`, `503` |
| 6xx | Global failure | `603 Decline` |

**401 vs 407:** 401 is a **registrar** challenge (`WWW-Authenticate`). 407 is a **proxy** challenge (`Proxy-Authenticate`). This lab’s S-CSCF uses `www_authorize` / `www_challenge` → you should see **401** on REGISTER, not 407.

## Transaction vs dialog

- **Transaction:** one request + its responses (plus ACK for INVITE). Kamailio `tm` module tracks this (`t_relay()`, `t_check_trans()`).
- **Dialog:** the call (or subscription) after 2xx. Identified by Call-ID + tags. `Record-Route` / `loose_route()` keep in-dialog requests on the CSCF path.

REGISTER is usually **transaction only** (no dialog). INVITE creates a **dialog**.

## Minimal REGISTER (what to look at)

```text
REGISTER sip:ims.mnc001.mcc001.3gppnetwork.org SIP/2.0
Via: SIP/2.0/UDP 10.46.0.2:5060;branch=z9hG4bK...
From: <sip:001010000000001@ims.mnc001.mcc001.3gppnetwork.org>;tag=...
To: <sip:001010000000001@ims.mnc001.mcc001.3gppnetwork.org>
Call-ID: ...
CSeq: 1 REGISTER
Contact: <sip:001010000000001@10.46.0.2:5060>
Expires: 600
Content-Length: 0
```

First REGISTER often has **no** `Authorization` header → S-CSCF replies **401** with a nonce. Second REGISTER includes `Authorization` → **200 OK** with `Contact` and `Expires`.

## Minimal INVITE idea

- Request-URI is the **callee** identity (or a conference URI).
- SDP in the body: `c=` (RTP IP) and `m=` (port, codecs).
- After 200 OK, ACK, RTP flows **UE ↔ UE** or via a media relay. **Kamailio does not send RTP** unless you add RTPEngine.

## Headers IMS adds (you will see these later)

Real VoLTE piles on:

- `P-Access-Network-Info` (cell / access type)
- `P-Visited-Network-ID`
- `P-Charging-Vector` / `P-Charging-Function-Addresses`
- `P-Asserted-Identity` (trusted identity after P-CSCF)
- `Security-Client` / `Security-Server` (IMS AKA + IPsec)

This **lab cfg does not implement the full IMS header set**. Learn the REGISTER/INVITE skeleton first; treat extra P-headers as “production IMS”.

## Branch parameter

`Via` `branch=z9hG4bK...` uniquely IDs a transaction at that hop. Kamailio and Wireshark use it to match requests and responses.

Next: [`03_kamailio_first_principles.md`](03_kamailio_first_principles.md).
