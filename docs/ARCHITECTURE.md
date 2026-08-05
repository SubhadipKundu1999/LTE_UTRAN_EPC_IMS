# Architecture reference

## Node responsibilities

```mermaid
flowchart LR
  subgraph M3["Machine 3 — Soft RAN"]
    UE[srsUE]
    ENB[srsENB]
    UE -->|ZMQ RF| ENB
  end

  subgraph M2["Machine 2 — EPC"]
    MME[MME]
    HSS[HSS]
    SMF[SMF/PGW-C]
    UPF[UPF/SGW-U]
    ENB -->|S1AP| MME
    ENB -->|GTP-U| UPF
    MME --> HSS
    MME --> SMF
    SMF --> UPF
  end

  subgraph M1["Machine 1 — IMS"]
    PCSCF[P-CSCF]
    ICSCF[I-CSCF]
    SCSCF[S-CSCF]
    DB[(MariaDB)]
    DNS[BIND9]
    PCSCF --> ICSCF --> SCSCF --> DB
  end

  SMF -->|PCO P-CSCF IP| UE
  UE -->|SIP IMS APN| PCSCF
  UE --> DNS
```

## Address plan (default)

| Segment | CIDR / address |
|---------|----------------|
| Lab LAN | `10.195.138.0/24` |
| IMS | `10.195.138.10` |
| EPC | `10.195.138.20` |
| RAN | `10.195.138.30` |
| UE internet PDN | `10.45.0.0/16` |
| UE IMS PDN | `10.46.0.0/16` |

## Software versions (target platform)

- OS: Ubuntu 22.04 LTS
- Open5GS: distro PPA `ppa:open5gs/latest` (or source fallback)
- Kamailio: Ubuntu 22.04 package set
- srsRAN_4G: built from GitHub with `-DENABLE_ZEROMQ=ON`
