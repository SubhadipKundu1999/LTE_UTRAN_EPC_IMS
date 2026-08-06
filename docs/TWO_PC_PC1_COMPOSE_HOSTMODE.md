# Example host-mode compose snippets (PC-1)

Upstream `srsenb_zmq.yaml` / `srsue_zmq.yaml` attach to external network `docker_open5gs_default`. That network exists on the **EPC host (PC-2)** in a single-host lab.

On **PC-1**, use host networking instead (same idea as upstream multihost instructions for `srsenb.yaml`).

## `srsenb_zmq.yaml` (PC-1)

```yaml
services:
  srsenb_zmq:
    image: docker_srslte
    container_name: srsenb_zmq
    stdin_open: true
    tty: true
    privileged: true
    network_mode: host
    volumes:
      - ./srslte:/mnt/srslte
      - /etc/localtime:/etc/localtime:ro
    env_file:
      - .env
    environment:
      - COMPONENT_NAME=enb_zmq
```

## `srsue_zmq.yaml` (PC-1)

```yaml
services:
  srsue_zmq:
    image: docker_srslte
    container_name: srsue_zmq
    stdin_open: true
    tty: true
    cap_add:
      - NET_ADMIN
    privileged: true
    network_mode: host
    volumes:
      - ./srslte:/mnt/srslte
      - /etc/localtime:/etc/localtime:ro
    env_file:
      - .env
    environment:
      - COMPONENT_NAME=ue_zmq
```

Ensure PC-1 `.env` has:

```bash
MME_IP=10.195.138.20
SRS_ENB_IP=10.195.138.30
SRS_UE_IP=10.195.138.30
```
