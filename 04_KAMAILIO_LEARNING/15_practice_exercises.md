# 15 — Practice exercises

Do these in order. Write answers in a notebook. Starred items need Machine 1 running.

## A. Paper (no lab)

1. Draw UE, eNB, MME, SGW/PGW, P/I/S-CSCF. Label S1AP, GTP-U, SIP.
2. Write a REGISTER with From/To/Contact for IMSI `001010000000001` and domain from `lab_network.env`.
3. Explain 401 vs 407 in one paragraph.
4. List which process assigns `10.46.x.x` vs which process answers SIP.

## B. Read-only repo

5. In `kamailio-lab.cfg`, write the next hop for REGISTER at P-CSCF (IP and port after placeholders are filled).
6. Find `default_expires` and compute when a UE must re-REGISTER.
7. Find how `03_configure_ims.sh` replaces `__SCSCF_PORT__`.
8. Read `ims.zone.example` and write the SRV target FQDN and port.

## C. Machine 1 live *

9. `ss` shows 5060, 4060, 6060.
10. `dig @10.195.138.10 NAPTR ims.mnc001.mcc001.3gppnetwork.org` returns `SIP+D2U`.
11. `sudo mysql kamailio -e "SELECT username,domain FROM subscriber;"` shows both IMSIs.
12. Run `sudo ./scripts/07_verify_ims.sh` from `01_IMS_Kamailio` and save the output.

## D. SIP *

13. From any host that can reach `.10`, send OPTIONS (script on Machine 3 or `sipp` / Python). Capture in sngrep. Note the status code.
14. REGISTER with `pjsua` or SIPp using user IMSI and `ims_lab_pass`. Confirm `kamctl ul show`.
15. Break it on purpose: wrong password. Confirm 401 loop. Restore.

## E. Three-machine LTE *

16. Attach srsUE; confirm IMS pool address (`10.46...`) if your Open5GS brings IMS PDN.
17. Confirm P-CSCF PCO / UE registrar target is `10.195.138.10`.
18. REGISTER from the UE path; compare source IP in sngrep to the IMS PDN address.

## F. Explain-out-loud (exit interview)

19. Why can Kamailio be healthy while VoLTE still fails?
20. What would you add first for a real handset: RTPEngine, IMS-AKA, or Rx? (There is a defensible order; justify yours.)
21. How would you split P/I/S onto three VMs using this cfg as a starting point? (`listen` + `$du` + DNS)

When 19–21 are easy, read [`16_next_level_volte_mcx.md`](16_next_level_volte_mcx.md).
