# LinuxMCE 16.04 (xenial i386) revival

This folder records how LinuxMCE was brought to Ubuntu 16.04 i386 in December 2026, on top of the 14.04 revival (revival-1404, last commit f8587c5f37). The source changes are committed on this branch, revival-1604; this folder holds the status, the commit and package inventory, the build and install notes, and the known caveats.

The day-by-day history (times, snapshots, evidence, rollback) is in the Revival Log, a private Google Doc. Item numbers below refer to it.

## Contents

| Path | What |
|---|---|
| BUILD.md | How the 16.04 build VM, packages and local repository were produced, how they were installed on the test core, how the diskless media director was set up, component notes (MythTV 0.28, PHP 7.0, Asterisk 13.1, strongSwan), and snapshot/rollback guidance |
| build-db-changes.md | Changes made in the build databases (sqlCVS) for xenial, which are not files in git |

The 14.04 build notes, scripts and patch set are in ../1404/. The 16.04 work reuses that build environment; the 16.04 source changes are committed directly in the tree, so there is no separate patch set.

## Status (2026-12-24)

- Build from source on Ubuntu 16.04.7 i386: complete (item 168). First full 16.04 build: 162 LinuxMCE packages at 2.0.0.48.26122230000 plus replacement packages; the local repository /var/www-1604 on LMCE-build-1604 now holds 275 .deb files (275 Packages entries).
- Test core LMCE-up-1604: a 14.04 core upgraded in place to 16.04.7 (item 159), then given the 16.04 build from the local repository (item 169). House Setup Wizard completed, OnScreen Orbiter at the main menu (item 175).
- Diskless media director LMCE-MD-1604 (moon32, device 32): PXE/NFS boots from the 16.04 core, AV Wizard completed, MD OnScreen Orbiter (device 34) at the main menu (items 178-181).
- Functional acceptance suite (item 183): all areas passed, no 16.04 regressions found.
- Not done yet: a clean 16.04 install from scratch (the installer mce-install.sh has no xenial case, see BUILD.md), a 16.04 install ISO, a signed or hosted 16.04 repository, MythTV LiveTV or recordings (no tuner is configured), and the KDE desktop on 16.04 (kde-plasma-desktop does not exist on 16.04).

## Live 3-VM verification summary (item 183, 2026-12-24)

| Area | Result |
|---|---|
| VM health | LMCE-build-1604, LMCE-up-1604 and LMCE-MD-1604 running, 0 failed systemd units, dpkg --audit clean |
| PHP 7.0 web admin (/lmce-admin/) | PASS. php -l clean for every .php file. 31 logged-in sections (Wizard, Devices, Telecom, Security, Network, Firewall, Software, sqlCVS, Files & Media, MythTV settings, Users/Rooms, Backup, diskless MD setup, tuners) returned HTTP 200 with no PHP fatal or parse errors |
| Asterisk 13.1.0 | PASS. Dialplan loaded; sip show peers: 2 peers, 2 online (200 on the core, 201 on moon32); both registered in 17_Asterisk.log |
| Media indexing | PASS. A 25 s synthetic MPEG-2 test video in /home/public/data/videos/ was indexed by UpdateMedia into pluto_media.File within 3 s |
| Diskless MD playback | PASS. Xine_Player (device 37) on moon32 played the test video over NFS (MPEG-2 640x480, xshm) and stopped cleanly on request |
| MythTV 0.28 | PASS for what can be tested without a tuner. The MythTV plug-in (device 30) is connected to the core backend, the moon32 slave backend is connected to the core, and mythfrontend on moon32 starts from the Orbiter, answers "jump livetv" and shows "There are no configured tuners." (expected: mythconverg.capturecard is empty). It exits cleanly on stop |

## Commits on revival-1604 since revival-1404

| Commit | Change | Log |
|---|---|---|
| 89f8f29fec | linuxmce starts after MySQL (systemd drop-in, TimeoutStartSec=20min), MySQL query cache enabled | 160 |
| 98de346242 | Link plain libmysqlclient instead of libmysqlclient_r (171 makefiles/build scripts); sql_mode="" for UpdateMedia on MySQL 5.7 | 161 |
| 9b401a6507 | Logitech Media Server CPAN builder accepts Perl 5.22 (quilt patch xenial-perl522) | 163-164 |
| b8158d43f6 | Advanced_IP_Camera builds against the installed gSOAP 2.8.28 | 166 |
| f45bf0774d | pluto-website-admin runs on PHP 7: include/php7-compat.inc.php (mysql_* on mysqli, ereg/split on PCRE), .htaccess, ADOdb/IMDb syntax fixes | 170, 173 |
| 5b21c936ac | Network_Setup.sh restores the stock strongSwan config when VPN is off | 171, 173 |
| 58699eacec | lmce-asterisk does not load res_pjsip_sdp_rtp (Asterisk 13 exited at startup) | 172, 173 |
| 66cce05731 | MythTV plug-in speaks MythTV 0.28 protocol (88 / XmasGift); web admin MythTV settings get the mythconverg connection settings | 177 |
| 7f15fd41dc | Diskless MD first boot brings up the network in the interactor initrd; default PXE image uses the newest kernel; /bin/umount wrapper handles the /etc/mtab symlink | 179 |
| 793947761e | Diskless MD setup writes MythTV config.xml pointing at the core | 180 |
| 4534bc411b | Core-to-MD SSH, diskless MD networking.service, slave mythbackend access to /home/public/data/pvr | 182 |

In total 204 files changed against revival-1404.

## Rebuilt packages installed on LMCE-up-1604

| Package | Version | sha256 | Log |
|---|---|---|---|
| pluto-website-admin | 2.0.0.48.26122300002 | d6e6fa095b8b86cc1558cb2295436d9e68c3c5646d7c34cb1280566dcde20e90 | 173, 177 |
| pluto-mythtv-plugin | 2.0.0.48.26122300002 | 4ac75959dbaa6632a1ebbb996f42a67b010d5e068c4bb5686ff61e0b2f336dea | 177 |
| lmce-asterisk | 0+0.3.5-1~trusty1+sys29.1 | bbd25d34403dcf2a1c4a8a52a8d396cdc5f38fde9fcbcc212d7a72e9c306e695 | 173 |
| pluto-boot-scripts | 2.0.0.48.26122400002 | 7db8a378a27ecfb2993309744105429df79f1f938b1cf2a130775354b005babc | 182 |
| lmce-diskless-tools | 2.0.0.48.26122400002 | e6ad055e9662102b0517ccfae2fc235894bb8a7b912970a436c77651e2e9ce3b | 182 |
| pluto-storage-devices | 2.0.0.48.26122230000 (rebuilt with the umount fix) | 930641fabb77c99c79af98dfa84864cc411aadf4322f297ab3c19e3b589f08af | 179 |

All other 16.04 LinuxMCE packages are at 2.0.0.48.26122230000. Eleven data/skin/placeholder packages are still at 2.0.0.47, the same versions as in the 14.04 repository (item 175).

Note: /var/www-1604 on LMCE-build-1604 does not contain the two 2.0.0.48.26122400002 packages. They are in /home/lmcebuild/sys29-182-out/ on the build VM and in /srv/lmce1604 and /usr/pluto/deb-cache/ubuntu-xenial-i386 on LMCE-up-1604 (same sha256 values).

## Known caveats

- Upgrade path only so far. LMCE-up-1604 was upgraded from 14.04. src/new-installer/mce-install.sh maps only intrepid, lucid, precise and trusty to a PK_Distro, so a fresh 16.04 install through the installer is not supported yet.
- Core-to-MD SSH uses an ssh-dss stopgap. OpenSSH 7.2 disables the DSA key id_dsa_pluto by default. The stopgap adds PubkeyAcceptedKeyTypes +ssh-dss and removes the obsolete "Cipher 3des" and legacy "Ciphers" lines. A later change to an RSA or Ed25519 pluto key would be cleaner.
- Headless MD without a sound card. LMCE-MD-1604 has VirtualBox audio="none", so Xine_Player's auto audio driver cannot start and playback fails with "unable to initialize ... 'auto' audio driver". Loading snd-dummy on the MD (modprobe snd-dummy, lasts until reboot) lets playback start. This is a test VM limitation, not a 16.04 bug.
- No MythTV tuners. No capture card is configured, so LiveTV and recording were not exercised. The frontend reaching "There are no configured tuners." is the expected result.
- Dead web admin routes. section=orbiters and section=basicInfo include files that were never shipped, and section=devicesAV is marked obsolete in index.php. They return HTTP 500 on 14.04 as well; the menus point to wizardOrbiters and other live pages (item 174).
- strongSwan with VPN enabled is untested. The LinuxMCE VPN template uses openswan-only options that strongSwan 5 may reject (item 171).
- KDE desktop on 16.04. kde-plasma-desktop does not exist on 16.04, so the MD image has no KDE desktop (item 178).
- MythTV install order. On the upgraded core, pluto-mythtv-plugin was configured before mythconverg had its tables and needed a later configure pass (item 176). Watch for this on a fresh install.
- Upgrade leftovers. The upgraded core still lists mysql-server-5.5 5.5.62-0ubuntu0.14.04.1 as installed next to MySQL 5.7. It has not been investigated.

## Next steps

1. Clean-room 16.04 core install test from the local repository.
2. Teach the installer about xenial (PK_Distro 23, xenial deb-cache) and refresh /var/www-1604 with the newest packages.
3. Optional: a MythTV tuner (for example a demo/file tuner) to test LiveTV and recording; KDE desktop choice for 16.04.
4. Ubuntu 18.04 (bionic) revival planning.
