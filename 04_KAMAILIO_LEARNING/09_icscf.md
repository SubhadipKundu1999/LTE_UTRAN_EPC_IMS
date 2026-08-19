# 09 — I-CSCF (Interrogating CSCF)

The **I-CSCF** sits at the **edge of the home IMS**. Other networks and the P-CSCF send **REGISTER** (and some terminating requests) here.

## 3GPP job (real)

On REGISTER, I-CSCF sends Diameter **UAR** (User Authorization Request) to the HSS:

- Is this user allowed?
- Already assigned S-CSCF? Which one?
- Capabilities required (if assigning a new S-CSCF)?

Then I-CSCF forwards REGISTER to that **S-CSCF**.

On terminating INVITE to a user in this network, I-CSCF may send **LIR** (Location Information) to learn the S-CSCF, then forward.

I-CSCF also **hides** the S-CSCF topology from foreign networks (THIG — topology hiding — optional).

## What **this lab** I-CSCF does

`route[ICSCF]`:

- Always `$du = sip:S-CSCF:6060` and relay.

No Diameter, no HSS, no S-CSCF pool. That is acceptable to learn the **hop**, not acceptable for multi-S-CSCF production.

## DNS and I-CSCF

Operators publish NAPTR/SRV so **I-CSCF** is the well-known entry (`SIP+D2U` etc.). This lab’s zone points SRV **to P-CSCF:5060** because the **UE** should hit P-CSCF, and P-CSCF already forwards to I-CSCF. That is a lab-friendly layout.

In a textbook home network:

- UE → P-CSCF (visited or home)
- P-CSCF → **home I-CSCF** (DNS of `ims.mncXXX.mccYYY.3gppnetwork.org`)
- I-CSCF → S-CSCF

## Lab `$du` vs Request-URI

Forwarding with `$du` keeps the Request-URI as the IMS domain (REGISTER `sip:ims.mnc001...`) while sending the **packet** to 4060 then 6060. That is correct proxy behaviour: next hop is destination, R-URI is still the registrar domain.

Next: [`10_scscf.md`](10_scscf.md).
