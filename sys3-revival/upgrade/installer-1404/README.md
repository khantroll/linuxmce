# 14.04 (trusty i386) installer fixes

These fixes let `mce-install.sh` finish unattended on a clean Ubuntu 14.04.6 i386 using the packages rebuilt from source (see `../LMCE-1404-BUILD-PLAN.md`). With them, first boot produces one Core with one hybrid Media Director, correct network settings, and the AV Wizard. The diffs apply to the source tree used by the 14.04 build: `linuxmce/linuxmce` at commit ad6fca0e0c, imported as svn r30000 on the build VM. Apply them from the top of the tree with `patch -p1 < <file>.diff`.

Full history, with times, snapshots and evidence, is in the private Revival Log, items 86-97.

## Fixes

| ID | File (diff) | Problem | Fix | Tested |
|---|---|---|---|---|
| I1a | `src/new-installer/mce-install.sh` (`mce-install.sh.diff`) | `ConfigSources` adds `deb.linuxmce.org`, which is offline. `apt-get update` returns 404 and the installer aborts. | Line commented out. Packages come from the local repo (`AddRepoToSourcesTop file:...`). | Full run 3 |
| I1b | same | Installs `pluto-sample-media`, which no longer exists. | Installs `lmce-sample-media`, the upstream rename. | Full run 3 |
| I1c | same | The MD lookup after creating the hybrid MD takes the first MD in the table (`LIMIT 1`), not the one controlled by this Core. | Device creation is kept as upstream (it is what makes `Config_Device_Changes` install the MD package set, including `lmce-md-meta`). Only the lookup changes: the MD controlled by `$Core_PK_Device`, newest first. | Full run 3 |
| I1d | same | The main flow runs `Configure_Network_Options`, which hard-codes `Core_PK_Device="0"`. It writes the network settings (DeviceData 32/28/292) to device 0, which doesn't exist. | Call commented out. First boot writes the same settings to the real Core. | Full run 3 |
| I1e | same | Once the MD exists, `Config_Device_Changes` runs `ConfirmDependencies`, which writes `deb http://deb.linuxmce.org/ubuntu/ trusty main` into `/etc/apt/sources.list` from `pluto_main.RepositorySource_URL`. The installer's second `UpdateUpgrade` then gets a 404 and aborts, before `CreateFirstBoot`. | New `DisableDeadRepos`, called at the start of `UpdateUpgrade`: comments out (`#sys3-deadrepo# `) any active `deb`/`deb-src` line naming `deb.linuxmce.org` in `sources.list` and `sources.list.d/*.list`, after saving the file once as `<file>.pre-deadrepo`. Idempotent. **Interim** (see below). | Full run 3 |
| I2 | `src/install-helpers/install-common.sh` (`install-common.sh.diff`) | `UpdateUpgrade` adds `deb.linuxmce.org` back through `AptSrc_AddSource`. | Line commented out. | Full run 3 |
| I2b | same | Same as I1e, for scripts that use this copy of `UpdateUpgrade`. | Same `DisableDeadRepos` function and call. | Full run 3 |
| I3 | `src/BootScripts/Network_Parameters.sh` (`Network_Parameters.sh.diff`) | Reads hostname, domain, PPPoE, IPv4/IPv6 interfaces, IPv6 tunnel and VPN settings with no device filter. With a stray row both values come back joined by a space: `netmask 255.255.255.0 eth0`, a duplicate `eth0:1` stanza, and an internal interface that never comes up. | Each read is limited to the Core device (DeviceTemplate 7), first Core only. Same result on a correct install. | Full run 3 |
| I4a | `src/install-helpers/install-core.sh` (`install-core.sh.diff`) | `Create_And_Config_Core` always creates a Core (upstream: `TODO: FIXME: Check and do only if not done!`). With the installer also creating one, two Core trees resulted. | Reuses an existing Core and sets `PK_Device` to it. | Full run 3 |
| I4b | same | `Create_And_Config_Hybrid_MD` renames the first MD in the table, not this Core's. | Selects the MD controlled by this Core, newest first. | Full run 3 |
| I4c | same | `Create_And_Config_Hybrid_MD` always creates an MD, so first boot would add a second one next to the installer's. | Creates the MD only if this Core has none; otherwise logs "Media Director N already exists, not creating another". | Full run 3 (result correct; the message itself is not captured in `firstboot.log`) |
| I6 | `src/ConfirmDependencies_Script_Offline/ConfirmDependencies_Debian.sh` (`ConfirmDependencies_Debian.sh.diff`), shipped in `lmce-install-scripts` | After the install, every device change (for example the AV Wizard adding the Orbiter) runs this script, which adds the package's repository from `pluto_main.RepositorySource_URL`, i.e. `deb.linuxmce.org`, back into `sources.list`, so the next `apt-get update` fails. | Before adding a source, skip it if its host is on a dead-host list (default `deb.linuxmce.org deb.plutohome.com`; override with `DeadRepoHosts="..."` in `/etc/pluto.conf`) and log "Skipping dead repository". Packages still install from the sources already configured. **Interim** (see below). | On the run 3 core: with the line commented out and devices 20/22/24 set to reconfigure, `Config_Device_Changes.sh` exited 0, skipped the dead source 6 times, and the line stayed commented out. Not yet in a full install run. |
| I5 | `src/Ubuntu_Helpers_NoHardcode/build-scripts/build-replacements.sh` (`build-replacements.sh.diff`) | `chan-sccp-b` was commented out of the replacement build, but `lmce-core` depends on it. | Build line restored. Builds on trusty once `asterisk` is installed on the build host. | Package built and installed |

## Test runs (clean 14.04.6 i386 VM, local repo only, no hand fixes)

- **Run 1** (first I1c, which removed device creation from the installer): installer finished in about 14 minutes, but first boot created no MD and about 190 MD packages (`lmce-md-meta` and its dependencies) were never installed. `lmce-md-meta` is installed by `Config_Device_Changes` only when an MD device exists, so the installer must create it. I1c was revised and I4c added.
- **Run 2** (I1c revised, I4c): the MD package set installed (1221 packages), then the installer aborted at the second `UpdateUpgrade` on the `deb.linuxmce.org` 404 described in I1e. `VideoDriverSetup`, `TempEMIFix`, `CreateFirstBoot` and `InitialBootPrep` did not run.
- **Run 3** (all fixes above): installer completed in about 20 minutes with "completed without a detected error"; `DisableDeadRepos` commented out the re-added line. First boot: one Core (device 1), one MD "The core/hybrid" controlled by it, exactly one DeviceData 32 row (`eth0,dhcp|eth0:1,192.168.80.1,255.255.255.0`), `eth0:1` up at 192.168.80.1/24, the dead source still disabled, and the AV Wizard on screen.

## Required before the final/modern builds: remove the dead repository

`deb.linuxmce.org` is gone, and pointing at it is the cause of most installer halts found so far. I1a, I2 and I1e/I2b only work around it, and only during the install: on the run 3 core, the AV Wizard's device changes ran `ConfirmDependencies` again and put the dead source back into `sources.list`, so the next `apt-get update` on a running core fails. I6 stops that, but it is still a workaround: the database rows remain. Every reference must be removed and replaced with local/current sources:

1. Sweep the source tree and `pluto_main` for `deb.linuxmce.org` and other dead LinuxMCE/Pluto hosts. A sweep of `src/` at ad6fca0e0c found 19 files naming `deb.linuxmce.org`: `new-installer/mce-install.sh`, `install-helpers/{mce-install.sh,install-common.sh,install-all}`, `UbuntuDiskless/Diskless_CreateTBZ.sh`, `Ubuntu_Helpers_NoHardcode/{update-repo.sh,build-scripts/makedvd.sh,build-scripts/finalizedvd.sh,build-scripts/import-win32bins.sh}`, `mce-installer/src/mce-installer-NvidiaDrivers.sh`, `bin/fremantle.install`, `Orbiter/Maemo/fremantle.install`, `Orbiter/Maemo-Diablo/README`, and six scripts under `new-installer/archive/`. `PlutoDiskless/Diskless_CreateFS.sh` names `deb.plutohome.com` and `www.yttron.as.ro`. The AV Wizard text cites `wiki.linuxmce.org`. Also known: `config_update.sh` (ConfirmDependencies), `Diskless_CreateTBZ.sh` (the MD `sources.list`), and `pluto_main.RepositorySource_URL` rows 1, 4, 6, 17 and 21 (plus `deb.linuxmce.org/raspbian`, row 19, and the `plutohome.com` rows).
2. Choose the replacement: a repository on the install media, a maintained hosted repository, or both.
3. Make the package source one setting instead of addresses hard-coded in scripts and the database.
4. Make the MD images use the same source.
5. Stop downloading from `www.linuxmce.org`. The installer fetches `festvox_cmu_us_slt_arctic_hts.tar.gz` from it, and the host still answers (HTTP 200). The project is gone, so the domain may now belong to someone else; ship that voice locally instead.

## Known issues not fixed here

- **SSH is blocked on a single-NIC core.** Single-NIC mode sets `DisableFirewall=1`, but the IPv4 firewall reads `DisableIPv4Firewall`, which stays 0. The result is INPUT policy DROP with no port-22 rule. An SSH setting belongs in the web admin and/or the installer; planned for the final 24.04 build.
- **`perlmagick`** cannot install: it needs `perl (>= 5.18.2-2ubuntu1.7+esm5)`, which only the Ubuntu ESM source provides. The installer reports "Some packages failed to install" and continues.
- **The installer adds a stray `Installation` row** ('Pluto') next to the one in use.
- **First boot with the VMware SVGA adapter hangs** under VirtualBox. Use `vboxvga` (VirtualBox setting, not a code fix).
- **First-boot work also ran** when the `S90firstboot` rc2 link had been moved aside. The other trigger has not been identified.
- **First boot's early network step** logs `cp: cannot stat '/etc/network/interfaces'` and briefly reports `External 127.0.0.1=static`; the final configuration is correct.
- DeviceData 302 (IPv6 interfaces) names `eth1` on a single-NIC core.
