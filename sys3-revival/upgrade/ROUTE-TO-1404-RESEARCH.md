# Route from LinuxMCE 10.04 to 14.04: research notes (2026-12-07)

Goal (from the project owner): upgrade the 10.04 core to 14.04 with the LinuxMCE software used in the
14.04 release, fix what breaks, then 16.04, 18.04, and finally 24.04 using the current GitHub.

## Reference point frozen first
- Powered-off VirtualBox snapshot `ref-1004-final-20261207` on the core and on MD #33.
- Baseline on the core in `/root/sysfixes-bak/baseline-1004-20261207/`, with a copy on Drive:
  checker output (0 failures), dpkg lists for the core (1354 lines) and MD #33 (1351 lines), sources.list,
  database list, mysqldump of the 8 databases (Drive only, never GitHub), SHA256SUMS.
- Owner test checklist: `OWNER-TEST-CHECKLIST.md`.

## What the sources say

### Recovered wiki (archive, page revision dates in brackets)
| Page | Finding |
|---|---|
| Upgrade 1204 to 1404 [2016-01-10] | `do-release-upgrade` does not work. Change `precise` to `trusty` in sources.list, `apt-get update`, install a pinned set by hand (lmce-md-meta, vdr pieces, `vdr-plugin-svdrpservice=1.0.0-5~trusty1`, lmce-asterisk, `asterisk=1:11.7.0~dfsg-1ubuntu1` and modules), then `dist-upgrade`, `apt-get -f install`, `dist-upgrade` again. Set `PK_Distro` 20 to 21 in `/etc/pluto.conf` and in the DB for the core and every MD. MDs follow the same steps. |
| How to upgrade linuxmce [2016-03] | No path from 10.04 to 12.04. Older versions go through Backup and Restore. |
| Installing 1404 [2016-03, "pre-alpha"] | Install from the DVD snapshot, or install Kubuntu 14.04 i386 and run `mce-install.sh` from git.linuxmce.org. Updates come through `apt-get dist-upgrade`. |
| LinuxMCE-1204/1404 Updates [2017-11-14] | Package changelog for the 1204/1404/1604 repos, 2015 to June 2017. Shows 1404 and 1604 (i386 and amd64) were both built and maintained until mid-2017. Relevant items: pluto-website-admin "fix install on systems upgraded from 1204->1404"; pluto-boot-scripts `VerifyDistro.sh` (Feb 2016) "to ease pain for those that upgrade distros" and to set `PK_Distro` on child devices; MySQL 5.7 grant fixes for 1604 (Apr 2017); asterisk and myth DB changes. |
| Backup and Restore [2012-10-19] | Web admin > Advanced > Configuration > Backups makes a restore point; restoring it on a new install imports the old configuration. Known gaps in old versions: user and room icons, floorplans, bookmarks and playlists were not restored. |
| Not read yet | Installing_1204, LinuxMCE-1204 pre-alpha, Porting_to_Ubuntu_Linux_1204, Roadmap_for_1204, Building_LinuxMCE_1204, Mythtv_RestoreRecordingsAfterUpgrade, Mirrors |

### Recovered forum (capture index, 665 links)
Upgrade threads in the index are from the .41/.42 era. Nothing on 1004 to 1204 or 1404.

### Upstream repo linuxmce/linuxmce
- No tags or releases. `master` last pushed 2025-06. Branch `ubuntu-trusty` has diverged (8 ahead, 33 behind).
- `src/Ubuntu_Helpers_NoHardcode/conf-files/trusty-i386/builder.conf`: build_version 1404, kernel 3.13.0-24.
- `src/install-helpers/install-all`, `install-common.sh`: fresh install only (CleanInstallSteps begins with `return`);
  packages come from `http://deb.linuxmce.org/${TARGET_DISTRO}/ ${TARGET_RELEASE} main`.
  Distro IDs: lucid 18, precise 20, trusty 21. Trusty uses the -lts-utopic hardware stack.
- `src/lmce-upgrade` is only a postinst that updates MDs, not a distro upgrader.
- `ubuntu/` holds the 14.04-era third-party sources: mythtv 0.27.5+fixes.20150921, asterisk 11.7.0,
  xine-lib 1.2.6/1.2.8, libcec, ola, open-zwave 1.5, zfs 0.6.5.9, lirc 0.9.0+lmce1, mountall 2.53,
  squeezelite, vdr plugins.
- A Windows checkout fails on paths with `G.A.N.T.` in them; use Linux, or a partial clone with `git show`.

### Package servers and archives (checked 2026-12-07)
| Source | Result |
|---|---|
| deb.linuxmce.org | HTTP 404 |
| linuxmce.iptp.org (snapshots), git.linuxmce.org | No response |
| Our archive's deb captures (191) | Only 2008 to 2011 releases; nothing for trusty or 1404 |
| archive.org item "LinuxMCE" | Only the 2007 RC2 CDs |
| Wayback CDX | "Temporarily offline"; retry for linuxmce.iptp.org/snapshots and deb.linuxmce.org/ubuntu/dists/trusty |
| Web search | Names the 1404 snapshot ISO `LMCE 1404 20161119175532 i386.iso` (2016-11-20, 2.24 GB) at linuxmce.iptp.org/snapshots; no live copy found |
| Ubuntu | 10.04 and 12.04 on old-releases.ubuntu.com; 14.04 on old-releases or ESM |

## Conclusions
1. The LinuxMCE 12.04 and 14.04 packages are not available from the original servers or our archive.
   Without them, an in-place LinuxMCE upgrade cannot pull "what was used in the 14.04 release".
2. The only documented LinuxMCE distro upgrade is 12.04 to 14.04 (manual sources swap plus PK_Distro).
   There is no documented 10.04 to 12.04 path; the project's advice was Backup and Restore onto a new install.
3. Ubuntu itself requires 10.04 to 12.04 to 14.04 in two steps (LTS to LTS).

## Options
| | Packages from | Install route | Notes |
|---|---|---|---|
| A | A surviving 1404 ISO or repo mirror | Fresh 14.04 from ISO, then migrate DB and settings | Matches "what was used in 14.04" exactly. Depends on finding a copy (Wayback once it's back, community members). |
| B | Build trusty-i386 debs from the GitHub source with Ubuntu_Helpers_NoHardcode (Engineer) | Fresh 14.04 plus `mce-install`, or in-place via 12.04 | Always possible; it is also the rehearsal for 16.04/18.04/24.04 builds. Larger effort. Pick the source revision closest to the 2016 builds. |
| C | Same as A or B | In-place: 10.04 to 12.04 (Ubuntu only, LinuxMCE packages held), then 12.04 to 14.04 per the wiki | Closest to the stated goal, but needs precise packages too and has no documented first step. Highest risk. |

Recommendation: look for A for a short, fixed time (Wayback retry, ask the community), while Engineer checks
whether B builds on a trusty i386 build VM. Do the first trial as a fresh 14.04 core on a clone plus
migration of the 10.04 databases, because that is the route the project itself documented. Try C later on a
clone if keeping the in-place history matters.

## Fixes F1 to F23 at 14.04 (preliminary)
To be checked against the 14.04 source and on the trial install. "Check" means the fix is in code that also
exists upstream, so it must be tested again.

| Fix | Expectation at 14.04 |
|---|---|
| F1 apt sources | Comes back in a new form (old-releases or ESM for trusty; the LinuxMCE repo must point at whatever we host) |
| F2, F3 | Test VM only; re-apply on the trial VM |
| F4 MythTV rebuild | Replaced: 14.04 uses MythTV 0.27.5; the LinuxMCE myth packages must be built for it |
| F5 pluto_myth.Picture | Check (package and DB) |
| F6 MythTV_Player reconnect | Check; same code upstream |
| F7, F17, F18, F19, F22 MD image accounts, NIS, Samba | Check; MD image build changed for 14.04 (diskless-tools updates 2016/2017) |
| F8 Restart_MythBackend under Upstart | Likely comes back (14.04 still uses Upstart); not relevant from 16.04 (systemd) |
| F9 shadow permissions | Check |
| F10 clock | Runtime; always check |
| F11 idmapd | Re-check: nfs-common changed in 14.04 |
| F12 Launch Manager NULL crash | Check |
| F13 /bin/sh bash diversion | Likely comes back (same boot-scripts logic) |
| F14 location reset | Likely comes back: both bugs are still on upstream master |
| F15 hybrid MythTV player | Check |
| F16 deb-cache index | Process step; applies to any rebuilt package |
| F20, F21 cross-room DVD, Media_Plugin crash | Check; DVD mounting moved to cifs in 2017 (pluto-storage-devices) |
| F23 nightly guide update | Check |
