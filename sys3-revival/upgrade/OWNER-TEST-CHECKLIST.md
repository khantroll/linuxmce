# LinuxMCE 10.04 reference: owner test checklist

Run this on the frozen 10.04 reference (snapshot `ref-1004-final-20261207` on the core and MD) and
again after every upgrade step (12.04, 14.04, 16.04, 18.04, 24.04). Record pass, fail, or n/a with
the date for each line in the Revival Log. A failure after an upgrade that passed here is a regression.

## Before you start (admin)
- [ ] `sudo /usr/local/sbin/lmce-sysfixes-check.sh` (copy in `checker/`) reports 0 failures
- [ ] Core clock is right (`date`; `sudo ntpdate -q pool.ntp.org` offset under 1 s)
- [ ] `status mythtv-backend` and `status lmce-iptv-teststream` both show start/running
- [ ] MD (device 33) is MD_ON in `pluto_main.Device` and answers ping on the internal network

## Orbiter and web admin (owner)
1. [ ] On-screen Orbiter on the core takes digit input (numbers keypad, e.g. the TV channel entry)
2. [ ] Web admin > Wizard > Basic info > Location: change the city, save, reboot, and check it stayed (F14)
3. [ ] Change it back and save again (reverse direction)

## Media director (owner)
4. [ ] MD powers on, boots over the network, and shows its Orbiter
5. [ ] The MD's Orbiter controls the MD room (lights or media menu respond)

## TV (owner, uses the IPTV test channel from `test-aids/iptv`)
6. [ ] Live TV plays on the core
7. [ ] Live TV plays on the MD
8. [ ] Stop and start Live TV twice in a row without the player hanging (F6)
9. [ ] Schedule a recording from the guide; it records and shows under Recordings (F23 covers the nightly guide update). 10.04 reference: done, owner sign-off 2026-12-08
10. [ ] Play the recording back on the core and on the MD

## Discs (owner)
11. [ ] DVD in the core's drive plays on the core
12. [ ] DVD in the MD's drive plays on the MD
13. [ ] DVD in the MD's drive plays on the core (cross-room, F20/F21)

## After the run (admin)
- [ ] `dmesg` and `/var/log/pluto/DCERouter.log` have no new segfaults
- [ ] Log the results with the date and the snapshot or upgrade step tested
