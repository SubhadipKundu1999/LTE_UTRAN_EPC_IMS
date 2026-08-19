# 10 — S-CSCF (Serving CSCF)

The **S-CSCF** is the subscriber’s **home SIP server**. After registration, originating and terminating sessions are controlled here.

## 3GPP job (real)

| Function | Mechanism |
|----------|-----------|
| Authenticate | IMS-AKA (Cx MAR/MAA with HSS) |
| Register | Cx SAR/SAA; store bindings |
| Filter criteria | iFC — on INVITE, trigger MMTel / MCX / voicemail ASes (ISC interface) |
| Route originating | Apply services, then ENUM/DNS to callee network |
| Route terminating | Lookup binding, send toward P-CSCF (and UE) |
| Hold profile | S-CSCF name stored in HSS so I-CSCF can find it |

## What **this lab** S-CSCF does

`route[SCSCF]`:

**REGISTER**

1. `www_authorize(IMS_DOMAIN, "subscriber")`
2. If fail → `www_challenge` → **401**
3. If ok → `save("location")` → **200 OK** (registrar module)

**INVITE** (and MESSAGE, SUBSCRIBE, …)

1. If in-dialog → `loose_route` + relay
2. Else `lookup("location")` — find callee Contact
3. If miss → **404**
4. If hit → `t_relay()` to the UE (via P-CSCF if Record-Route was done)

## Originating vs terminating (lab shortcut)

A full S-CSCF distinguishes:

- **MO** (mobile originating): request comes from the user’s P-CSCF; apply orig iFC.
- **MT** (mobile terminating): request comes from I-CSCF or another S-CSCF; apply term iFC; then send to registered P-CSCF.

This lab treats many initial INVITEs as “lookup location and send”. That is enough for **two registered lab UEs** on the same S-CSCF if Record-Route is correct. It is **not** a complete MMTel AS chain.

## Location = the whole point of REGISTER

`save("location")` writes Contact `sip:user@10.46.x.x:port`.  
`lookup("location")` rewrites the destination toward that Contact.

If INVITE 404s, either the callee never registered, domain/user mismatch, or location expired (`default_expires` 600, `max_expires` 3600 in lab).

## Accounting

`acc` is loaded. Production S-CSCF emits CDRs / Rf. Lab: rely on `xlog` and sngrep unless you enable ACC flags.

Next: [`11_dns_and_pco.md`](11_dns_and_pco.md).
