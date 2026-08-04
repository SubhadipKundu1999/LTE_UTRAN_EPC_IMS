# MongoDB

Open5GS uses local MongoDB (`mongodb://127.0.0.1/open5gs`).

On Ubuntu 22.04 the service name is typically `mongod` or `mongodb`.

```bash
sudo systemctl enable --now mongod || sudo systemctl enable --now mongodb
mongosh --eval 'db.runCommand({ ping: 1 })'
```

Subscribers are inserted by `scripts/04_provision_subscribers.sh`.
