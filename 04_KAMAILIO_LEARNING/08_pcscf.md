# 08 — P-CSCF (Proxy CSCF)

The **P-CSCF** is the only CSCF the **UE is configured to talk to**. The phone does not send REGISTER to I-CSCF or S-CSCF directly (except broken labs).

## Discovery

UE learns P-CSCF by:

1. **PCO** during PDN setup (this lab’s primary method) — IPv4/IPv6 P-CSCF in NAS.
2. **DHCP** option (less common on LTE).
3. **DNS NAPTR/SRV** on the IMS domain (this lab also serves BIND9 — lesson 11).

Lab address: `sip:10.195.138.10:5060` (`PCSCF_PORT`).

## What a real P-CSCF does

| Function | Why |
|----------|-----|
| First hop / topology hide | UE only knows P-CSCF, not S-CSCF |
| Security | IMS-AKA + IPsec (or TLS) so the access network cannot spoof SIP |
| `P-Asserted-Identity` | After auth, network-trusted caller ID |
| Record-Route | Stay in the path for BYE/re-INVITE |
| SigComp (legacy) | Compress SIP on slow radio — rare now |
| Rx / N5 | Ask PCRF/PCF for QCI 1 bearer when INVITE SDP is ready |
| IPSec SA | Ports often **not** 5060 after AKA (protected client/server ports) |

## What **this lab** P-CSCF does

From `route[PCSCF]` in `kamailio-lab.cfg`:

- **REGISTER** → set `$du` to I-CSCF (`4060`) and `t_relay()`.
- **INVITE** (and similar) with no to-tag → `$du` to S-CSCF (`6060`) and relay. (A strict IMS model often still goes I-CSCF for some requests; this lab shortcuts mid-dialog vs initial.)
- In-dialog (`has_totag` + `loose_route`) → follow Route set.
- `record_route()` on INVITE/SUBSCRIBE in `request_route` so the P-CSCF stays on the path.

There is **no** IPsec, **no** Rx, **no** P-Asserted-Identity logic in the lab script.

## Debugging P-CSCF

| Symptom | Likely cause |
|---------|----------------|
| Zero packets on 5060 | UE not on IMS APN; PCO missing; firewall; wrong P-CSCF IP |
| Packets on 5060, nothing on 4060 | Script not entering `route[PCSCF]` (`$Rp` mismatch) or `t_relay` fail |
| UE retransmits REGISTER | I/S-CSCF down or `$du` wrong |

Remember: `$Rp` is the **local port Kamailio received on**. If you listen on 5060 but test against 5060 NAT rewrite incorrectly, role selection breaks.

Next: [`09_icscf.md`](09_icscf.md).
