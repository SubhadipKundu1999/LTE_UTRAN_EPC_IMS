# 11 — DNS NAPTR/SRV and PCO (how the UE finds IMS)

Two independent discovery paths exist. This lab configures **both**.

## A. PCO (LTE-native, most important for VoLTE)

During **PDN connectivity** for APN `ims`, the PGW/SMF includes **P-CSCF IPv4/IPv6** in Protocol Configuration Options. The UE SIP stack uses that IP:port (often 5060).

If PCO is wrong, DNS on the IMS host never gets a chance (the UE may not even have IMS DNS).

**You verify PCO in EPC traces**, not in Kamailio. Open5GS SMF/PGW logs and a UE log (`srsUE`) should mention P-CSCF `10.195.138.10`.

## B. 3GPP IMS DNS tree

Home domain is built from PLMN:

```text
ims.mnc<MNC>.mcc<MCC>.3gppnetwork.org
```

This lab: MCC `001`, MNC `01` → `ims.mnc001.mcc001.3gppnetwork.org`  
(Note: MNC is **three digits** in the DNS label: `01` → `001`.)

### NAPTR then SRV then A

Example from `01_IMS_Kamailio/configs/dns/ims.zone.example`:

```text
@ IN NAPTR 10 100 "s" "SIP+D2U" "" _sip._udp.ims.mnc001.mcc001.3gppnetwork.org.
_sip._udp IN SRV 0 0 5060 pcscf.ims.mnc001.mcc001.3gppnetwork.org.
pcscf IN A 10.195.138.10
```

Meaning:

- NAPTR `SIP+D2U` = SIP over UDP, replace with SRV lookup.
- SRV port **5060** host **pcscf** → A record to IMS machine.

I-CSCF/S-CSCF also have A records in that zone for later when you split hosts.

### Commands

```bash
dig @10.195.138.10 NAPTR ims.mnc001.mcc001.3gppnetwork.org
dig @10.195.138.10 SRV _sip._udp.ims.mnc001.mcc001.3gppnetwork.org
```

UE DNS must be the IMS BIND **or** a resolver that can see this zone. If the UE only uses public DNS, NAPTR will **NXDOMAIN**.

## ENUM (later)

`e164.arpa` maps E.164 numbers to SIP URIs for breakout. Not required for IMSI-URI lab calls.

## Checklist

- [ ] `dig` NAPTR/SRV/A work on Machine 1
- [ ] EPC PCO contains `10.195.138.10`
- [ ] UE IMS interface can UDP 5060 to that IP
- [ ] `alias=` in Kamailio includes `IMS_DOMAIN` (otherwise registrar may reject)

Next: [`12_authentication.md`](12_authentication.md).
