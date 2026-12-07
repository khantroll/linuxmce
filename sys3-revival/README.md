# SYS-3: LinuxMCE 10.04 (Lucid, i386) revival fixes

These are the fixes that got a stock **LinuxMCE 1004 Hybrid** install working again in 2026 (core `dcerouter` plus one PXE diskless Media Director). The full change history, with what, when, why, results, snapshots and the docs cited, is in the private **LinuxMCE Revival Log** (Google Doc, Drive folder "LinuxMCE Revival"). This folder holds the reusable parts: source patches, package build scripts, the fix checker and the database reconstruction.

- Base source: `linuxmce/linuxmce` commit `cfbaf7bb` (2013-03-01). This matches the installed 1004 packages; see the Revival Log, session 1, sec. A.
- Package suffixes: `+sys3`, `+sys3.2` … `+sys3.11` sort above the original 2012/2013 versions, so apt prefers them while they are in `/usr/pluto/deb-cache`.
- Binary `.deb`s are **not** in git. They are kept in the Drive folder `LinuxMCE Revival/SYS-3 fixes/debs` with `SHA256SUMS`.

## Layout

| Path | What |
|---|---|
| `checker/lmce-sysfixes-check.sh` | Read-only PASS/FAIL check of every fix on the core and in the MD image. Install it at `/usr/local/sbin/`. Exit code = number of FAILs. |
| `patches/sys3.2-mythtv-player/` | `MythTV_Player.cpp/.h` changes: reconnect with backoff, a clean Stop, no "Reset the backend?" loop. |
| `patches/sys3.3-boot-scripts/` | `Restart_MythBackend.sh` (falls back from Upstart `restart` to `start`) and `SetupUsers_Homes.sh` (resets `/etc/shadow` to 640 root:shadow after the rewrite). |
| `patches/sys3.3-launch-manager/` | `DB.cpp`: `DBResult::value()` returns "" on a NULL column instead of crashing. |
| `patches/sys3.5-pluto-myth/` | `src/MythTV_PlugIn/mkr_postinst.sh`: the plugin's install script creates `pluto_myth.Picture` when it is missing (F5). |
| `patches/sys3.6-md-mythtv-ids/` | `src/UbuntuDiskless/files.d/mythtv-fix`: aligns the MD image's `mythtv` UID/GID with the core's and re-owns its files (F7). |
| `patches/sys3.7-nis-include-last/` | `src/UbuntuDiskless/files.d/nis-client`: keeps the bare NIS include lines (`+::::::`, `+:::`) below the local accounts in the MD's passwd/shadow/group (F17). |
| `patches/sys3.8-binsh-bash/` | `src/BootScripts/mkr_postinst.sh`: `pluto-boot-scripts`' install script makes `/bin/sh` bash the supported way (debconf `dash/sh=false`, `/bin/sh` diverted by bash) instead of deleting dash's diversion (F13). |
| `patches/sys3.9-sambahelper-system/` | `src/BootScripts/SetupUsers_Homes.sh`: makes sure `sambahelper` is a system account (UID < 1000) before writing its `smbpasswd` entry, and writes that entry with the account's real UID (F18). |
| `patches/sys3.10-md-samba-passdb/` | `src/BootScripts/SetupUsers_Homes.sh`: adds `passdb backend = smbpasswd` to `smb.conf` `[global]` when no backend is set (MDs), so Samba reads the `smbpasswd` file the script writes (F19). |
| `patches/sys3.11-dvd-share-remount/` | `src/PlutoStorageDevices/StorageDevices_DVD.sh`: when an MD shares its optical drive (`Optical_<dev>$`), remount the disc if its ID is empty or the share directory is not mounted, instead of sharing an empty directory (F20). |
| `patches/sys3.4-location/` | `Timezone_Detect.sh` keeps the stored location and fixes the `PK_Country = "1"` bug. `installationSettings.php` now writes `Installation.FK_City`. |
| `build/mkdebs*.sh` | Package builders. `mkdebs.sh` and `mkdebs-sys3.2.sh` rebuild from source. `mkdebs-sys3.3.sh`, `mkdebs-sys3.4.sh`, `mkdebs-sys3.5.sh`, `mkdebs-sys3.6.sh`, `mkdebs-sys3.7.sh`, `mkdebs-sys3.8.sh`, `mkdebs-sys3.9.sh`, `mkdebs-sys3.10.sh` and `mkdebs-sys3.11.sh` repack the original debs with the patched files, keeping file modes and regenerating md5sums. |
| `db/pluto_myth-reconstructed.sql` | Re-creates the `pluto_myth.Picture` table, which no surviving source or dump contains. |

## Fix register

**Check** is the tag the checker prints. **Regular install** is what it takes to make the fix part of a normal install or upgrade.

| # | Fix | Lives in | Check | Survives upgrade? | Regular install |
|---|---|---|---|---|---|
| F1 | apt sources point to `old-releases.ubuntu.com` for lucid; keep `deb file:/usr/pluto/deb-cache ./` | `/etc/apt/sources.list` | S1-apt | Installer scripts can rewrite it | Patch the installer's sources step, or add a post-install step |
| F2 | SSH/HTTP allow rule for the NAT subnet (test VM only) | `pluto_main.Firewall` | S1-fw | Yes | On real installs use web admin > Advanced > Network > Firewall Rules |
| F3 | Passwordless sudo for `linuxmce` (**test VM only**) | `/etc/sudoers` | S1-sudo | n/a | **Never** in production |
| F4 | MythTV stack rebuilt from `cfbaf7bb` (`pluto-mythtv-plugin`, `lmce-mythtv-scripts`, `lmce-windowutils` +sys3) | deb-cache | MythTV | Yes, while the debs stay in deb-cache | Publish in a LinuxMCE apt repo (deb.linuxmce.org is dead) or ship in deb-cache on the install media |
| F5 | `pluto_myth.Picture` table | MySQL `pluto_myth`; created by `pluto-mythtv-plugin` +sys3.cfbaf7bb.5 (ships `/usr/pluto/database/pluto_myth-Picture.sql`) | MythTV | Yes (DB, and the install script re-creates it if missing) | **Done in the package.** Commit `patches/sys3.5-pluto-myth`. It only creates the table when missing, so a real `myth.sqlcvs` import (if one is ever found) still wins. |
| F6 | MythTV_Player reconnect/backoff and Stop fix | `pluto-mythtv-player` +sys3.2 (core and MD) | MythTV, MD-pkg | Yes (dpkg) | Commit `patches/sys3.2-mythtv-player`; generate `DEBIAN/md5sums` on the next build |
| F7 | MD `mythtv` UID/GID matches the core's over NFS (was 114 vs 118) | `mce-diskless-tools` +sys3.7 (`files.d/mythtv-fix`; +sys3.6 had F7 only) | MD-UID | Yes (dpkg). The hook re-aligns the IDs whenever `Diskless_Setup.sh` runs: new MD (`New_PnP_MD.sh`), internal IP change, MD rename, restore point, clean-DB install. It does **not** run at every boot. | **Done in the package.** Commit `patches/sys3.6-md-mythtv-ids`. No-op when the IDs match; warns and skips if the target ID is taken in the image. |
| F8 | `Restart_MythBackend.sh` falls back from `restart` to `start` under Upstart | `pluto-boot-scripts` +sys3.4 | Item2 | Yes (dpkg) | Commit `patches/sys3.3-boot-scripts` to `src/BootScripts` |
| F9 | `/etc/shadow` stays 640 root:shadow after `SetupUsers_Homes.sh` (core and MD) | `pluto-boot-scripts` +sys3.4 | Item11, Item2 | Yes (dpkg) | Commit to `src/BootScripts/SetupUsers_Homes.sh` |
| F10 | Core clock synced with ntpd | runtime | Item3 | n/a | Not an install change. Re-check after live snapshots, which pause the VM. |
| F11 | rpc.idmapd runs on the core and the MDs, so NFSv4 maps user/group names | `/etc/default/nfs-common` (conffile) and nfs-common's Upstart job `/etc/init/idmapd.conf` | Item4, F11 | Yes | **No change needed (closed 2026-12-07).** Lucid treats an empty `NEED_IDMAPD=` as "auto-detect": idmapd starts on the core because `/etc/exports` has exports, and on an MD because its `/etc/fstab` has nfs4 mounts. The 2013 core value was also empty; the core's `yes` (set 2026-12-06) is harmless. Never set it to `no`. |
| F12 | Launch Manager NULL-column crash | `lmce-launch-manager` +sys3.3 | Item5, Item14 | Yes (dpkg) | Commit `patches/sys3.3-launch-manager` |
| F13 | `/bin/sh` is bash **and** dpkg agrees (debconf `dash/sh=false`, `/bin/sh` diverted by bash). Stock `pluto-boot-scripts` deleted dash's diversion and left `dash/sh=true`, so the lucid-updates bash 4.1-2ubuntu3.5 update failed with "trying to overwrite '/bin/sh', which is also in package dash" (core 2026-12-06; reproduced in MD #33 2026-12-07). | `pluto-boot-scripts` +sys3.8 and later (postinst) | Item15, F13 | Yes (dpkg). The postinst runs on every install/upgrade of the package, on the core and in each MD image. | **Done in the package.** Commit `patches/sys3.8-binsh-bash`. +sys3.8 also carries all +sys3.4 fixes (F8, F9, F14). No installer preseed is needed: every core and MD image installs `pluto-boot-scripts`. |
| F14 | Location was reset to "Chicago" at every boot | `pluto-boot-scripts` and `pluto-website-admin` +sys3.4, plus `Installation.FK_City` | Item16, Item18 | Yes (dpkg) | Commit `patches/sys3.4-location`. Both bugs are still on upstream master; the Timezone_Detect bug dates from commit `dcf2141`, 2010. |
| F15 | Core (hybrid) MythTV Player device enabled and its package installed | `pluto_main.Device` | Item17 | Yes | Hybrid installs need `pluto-mythtv-player` reachable (F4/F6) so the device is never left disabled |
| F17 | Local accounts below the NIS `+` include line were invisible on the MD (glibc `compat` stops at a bare `+`), so the `mythtv` group was unknown and `/home/mythtv` showed GID 65534 over NFSv4 | `mce-diskless-tools` +sys3.7 (`files.d/nis-client`) | F17 | Yes (dpkg); runs with `Diskless_Setup.sh` like F7 | **Done in the package.** Commit `patches/sys3.7-nis-include-last`. At every MD boot `SetupUsers_Homes.sh` re-appends `pluto_*` accounts below the `+` line. That is harmless (NIS serves the same entries), and the check allows it. |
| F18 | `sambahelper` (the Samba share-helper account in `/usr/pluto/var/sambaCredentials.secret`) must be a Unix **system** account. `pluto-storage-devices`' postinst creates it with a plain `useradd`, so it got **UID 1000** in MD images: the core's first user's UID, which on the MD hid `linuxmce` (NIS) and made `/home/linuxmce` show as owned by `sambahelper`. On the core the account was missing (it existed at UID 1000 in 2013, per `/etc/passwd.pbackup`), so Samba logged "smbpasswd database is corrupt! username sambahelper with uid 10001 is not in unix passwd database". `SetupUsers_Homes.sh` also wrote the `smbpasswd` entry with the next `pluto_*` UID (`$LinuxUserID`) instead of the `smbuserid` it computes. | `pluto-boot-scripts` +sys3.9 and later (`SetupUsers_Homes.sh`, runs at every boot on the core and the MDs) | F18 | Yes (dpkg); self-repairs at the next boot or storage change | **Done in the package (2026-12-07).** Commit `patches/sys3.9-sambahelper-system`. If `sambahelper` is missing or UID ≥ 1000 it is recreated with `useradd -r` (core and MD #33 now UID 999); no-op otherwise. `useradd` places it above the NIS `+` line, so F17 holds. Upstream `pluto-storage-devices` postinst is unchanged (the next boot fixes what it creates). |
| F19 | An MD's Samba must read `/etc/samba/smbpasswd`. The core gets `passdb backend = smbpasswd` from `Network_Setup.sh` ("Domain and Hostname" section), but that script does not run on MDs, and the MD `smb.conf` comes from `smb.conf.template`, which sets no backend. Samba 3.4 then uses its default, `tdbsam` (smb.conf(5): "Default: passdb backend = tdbsam"), so the `sambahelper` entry `SetupUsers_Homes.sh` writes was ignored (`pdbedit -L` on MD #33 listed only `nobody`) and the core's logins as `sambahelper` failed with NT_STATUS_LOGON_FAILURE (MD log: NT_STATUS_NO_SUCH_USER). This breaks the hybrid feature where the core plays a disc in an MD's drive: `StorageDevices_DVD.sh` mounts `//<MD>/Optical_<dev>$` as `sambahelper`. The password itself matches: MDs read the core's `/usr/pluto/var/sambaCredentials.secret` over NFS, so the image's own copy is unused. | `pluto-boot-scripts` +sys3.10 (`SetupUsers_Homes.sh`) | F19 | Yes (dpkg); applied at the next boot | **Done in the package (2026-12-07).** Commit `patches/sys3.10-md-samba-passdb`. If no `passdb backend` line exists, it is added after `[global]` and smbd is restarted; no-op on the core. The MD's old `passdb.tdb` is left in place, unused. |
| F20 | When the core plays a disc in an MD's drive, `StorageDevices_DVD.sh <MD> <dev> start` on the core SSHes to the MD and runs the same script there. The MD mounts the disc on `/mnt/optical/<MD>_<dev>` and shares it as `Optical_<dev>$`, and the core mounts that share read-only as `sambahelper`. The MD only mounts when `dvd_unique_id` returns an ID different from `/mnt/optical/<dev>.checksum`. `dvd_unique_id` prints nothing for a disc it cannot read as a video DVD, and the checksum file is deleted at every boot (`Startup_DisklessMD.sh`, `/etc/init.d/linuxmce`), so the comparison was "" = "": the mount was skipped and the core got an empty share (seen 2026-12-07 with an ISO 9660 data disc on MD #33). Unchanged in upstream `linuxmce/linuxmce` master and the fork branch (only `smbfs`→`cifs` in 2017; on Lucid `smbfs` already uses `mount.cifs`). | `pluto-storage-devices` +sys3.11 (`StorageDevices_DVD.sh`, core and MDs) | F20 | Yes (dpkg) | **Done in the package (2026-12-07).** Commit `patches/sys3.11-dvd-share-remount`. Remounts when the ID is empty, differs, or `mountpoint -q` says the directory is not mounted. Verified end to end: core → MD #33 `Optical_sr0$`, same md5 for a file on both sides; repeat start and stop also tested. Video-DVD playback through Xine itself is still untested. |
| F16 | deb-cache index lists every +sys package | `/usr/pluto/deb-cache/Packages{,.gz}` | Repo | Rebuilt by `Diskless_Setup.sh` | `cd /usr/pluto/deb-cache && dpkg-scanpackages -m . /dev/null \| tee Packages \| gzip -c > Packages.gz` |

## Applying to a fresh 1004 install

1. Snapshot or back up first.
2. Fix apt sources (F1).
3. Copy the debs into `/usr/pluto/deb-cache` and reindex (F16).
4. On the core:
   ```
   apt-get install pluto-mythtv-plugin lmce-mythtv-scripts lmce-windowutils pluto-mythtv-player lmce-launch-manager pluto-boot-scripts pluto-website-admin pluto-storage-devices
   ```
5. In each MD image (`chroot /usr/pluto/diskless/<N>`): `apt-get install pluto-mythtv-player pluto-boot-scripts lmce-launch-manager pluto-storage-devices`.
6. F5 is automatic: `pluto-mythtv-plugin` +sys3.cfbaf7bb.5 creates `pluto_myth.Picture` if it is missing. Importing `db/pluto_myth-reconstructed.sql` by hand gives the same result.
7. F7 and F17 are automatic for new MDs (`mce-diskless-tools` +sys3.7). For an existing MD image run `sudo /usr/pluto/bin/Diskless_Setup.sh`, or just the two hooks: `cd /usr/pluto/bin/files.d && ./mythtv-fix --root /usr/pluto/diskless/<N> --device <N> && ./nis-client --root /usr/pluto/diskless/<N> --device <N> --template <tpl>`. Then reboot that MD.
8. F20 needs only the package (steps 4 and 5). F13, F18 and F19 are automatic (`pluto-boot-scripts` +sys3.10, steps 4 and 5; F18 and F19 are applied by `SetupUsers_Homes.sh` at the next boot). F11 needs nothing; leave `NEED_IDMAPD` empty or `yes`. Do the `pluto-boot-scripts` step **before** a general `apt-get upgrade`, or the bash update fails on `/bin/sh`.
9. Set the location once in the web admin (F14).
10. Reboot the core and the MDs.
11. After about 5 minutes of uptime, run `sudo lmce-sysfixes-check.sh` (for an MD other than #33: `sudo MD_ROOT=/usr/pluto/diskless/<N> lmce-sysfixes-check.sh`). Any earlier and the ntp check fails until ntpd has picked a peer.

## Upgrade / rebuild procedure

1. Snapshot the core and the MD.
2. Save a baseline: `sudo lmce-sysfixes-check.sh > /root/sysfixes-bak/check-pre-<date>.txt`.
3. Upgrade with apt. Keep local conffiles (`nfs-common`, `sudoers`). Keep deb-cache in `sources.list`.
   - If upstream ever ships a newer version of a patched package, it will replace the +sys version. Re-apply the matching diff to it and rebuild as `+sysN`.
4. Reboot the core and the MDs, run the checker again, and diff it against the baseline. Every FAIL line prints its re-apply step.
5. For a new or rebuilt MD image, F7 (UID), F17 (NIS line order) and F9 (shadow) are the likeliest regressions. Run the checker with `MD_ROOT=/usr/pluto/diskless/<N>` for each MD other than #33.
6. Record the run in the Revival Log.

## Still open

- Web admin location-save test (needs the owner's login).
- Tuner-dependent MythTV features (no capture card in the VM).
- Orbiter on-screen keyboard does not accept digits.
- (F5, F7, F13, F17, F18, F19 and F20 are now in packages; F11 closed as not needed.)
- Video-DVD playback from an MD's drive through Xine_Player is untested; the share chain under it was verified with a data disc (F20). The MD VM (LinuxMCE-MD-pxe) now has an IDE DVD drive with `VBoxGuestAdditions.iso` for this.
- Live VirtualBox snapshots pause the guest, and Lucid has no Guest Additions here, so the clock falls ~20 s behind (F10). After a live snapshot run `sudo ntpdate -u ntp.ubuntu.com` or wait ~15 min for ntpd to step it.
- Upstream `nis-client` uses `sed -ir`, which leaves stray `/etc/passwd.<n>r` files in MD images (seen: `passwd.8326r`). Harmless; not changed.
- `pluto-mythtv-player` rebuild should generate `DEBIAN/md5sums`.
