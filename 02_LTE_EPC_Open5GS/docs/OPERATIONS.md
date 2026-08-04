# EPC operations

## Logs

```bash
sudo journalctl -u open5gs-mmed -f
sudo journalctl -u open5gs-smfd -f
sudo journalctl -u open5gs-upfd -f
```

## Capture S1AP

```bash
sudo tcpdump -i any sctp port 36412 -w /tmp/s1ap.pcap
```

## Restart order

1. mongod
2. open5gs-nrfd (if used)
3. open5gs-hssd
4. open5gs-mmed
5. open5gs-sgwcd / open5gs-smfd
6. open5gs-upfd / open5gs-sgwud
7. open5gs-pcrfd

## Attach failures

| Log hint | Cause |
|----------|-------|
| IMSI unknown | subscriber missing in Mongo |
| MAC failure | Ki/OPc mismatch vs USIM |
| No S1 from eNB | PLMN/TAC mismatch or SCTP blocked |
| PDN reject | APN not in SMF/UPF session list |
