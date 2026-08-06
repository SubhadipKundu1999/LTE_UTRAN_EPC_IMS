# Example `.env` overlays for the two-PC lab

Copy these values into each host’s `/opt/docker_open5gs/.env` (keep all other upstream defaults unless you know you need to change them).

## PC-2 — EPC + IMS (`10.195.138.20`)

```bash
MCC=001
MNC=01
TAC=1

DOCKER_HOST_IP=10.195.138.20
SGWU_ADVERTISE_IP=10.195.138.20

# Leave Docker-internal component IPs as upstream defaults, e.g.:
# MME_IP=172.22.0.9
# SGWU_IP=172.22.0.6
# PCSCF_IP=172.22.0.21
# TEST_NETWORK=172.22.0.0/24

UE_IPV4_INTERNET=192.168.100.0/24
UE_IPV4_IMS=192.168.101.0/24

UE1_IMSI=001011234567895
UE1_KI=8baf473f2f8fd09487cccbd7097c6862
UE1_OP=11111111111111111111111111111111
UE1_AMF=8000
```

Also uncomment in `4g-volte-deploy.yaml`:

- `mme` → `ports: ["36412:36412/sctp"]`
- `sgwu` → `ports: ["2152:2152/udp"]`

## PC-1 — RAN + UE (`10.195.138.30`) — Docker Option B only

```bash
MCC=001
MNC=01
TAC=1

DOCKER_HOST_IP=10.195.138.30
MME_IP=10.195.138.20
SRS_ENB_IP=10.195.138.30
SRS_UE_IP=10.195.138.30

UE1_IMSI=001011234567895
UE1_KI=8baf473f2f8fd09487cccbd7097c6862
UE1_OP=11111111111111111111111111111111
UE1_AMF=8000
```

Set `network_mode: host` in `srsenb_zmq.yaml` and `srsue_zmq.yaml` (do **not** join `docker_open5gs_default` on PC-1).

## Equivalent OPc for HSS provisioning

Derived from `UE1_KI` + `UE1_OP`:

```text
OPc = 8E27B6AF0E692E750F32667A3B14605D
```
