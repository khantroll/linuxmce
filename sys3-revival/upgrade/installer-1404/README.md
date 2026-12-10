# 14.04 (trusty i386) installer fixes

These fixes let `mce-install.sh` finish on a clean Ubuntu 14.04.6 i386 using the packages rebuilt from source (see `../LMCE-1404-BUILD-PLAN.md`). With them, first boot produces a single, correctly configured Core. The diffs apply to the source tree used by the 14.04 build: `linuxmce/linuxmce` at commit ad6fca0e0c, imported as svn r30000 on the build VM. Apply them from the top of the tree with `patch -p1 < <file>.diff`.

Full history, with times, snapshots and evidence, is in the private Revival Log, items 86-91.

## Fixes

| ID | File (diff) | Problem | Fix | Tested |
|---|---|---|---|---|
| I1a | `src/new-installer/mce-install.sh` (`mce-install.sh.diff`) | `ConfigSources` adds `deb.linuxmce.org`, which is offline. `apt-get update` returns 404 and the installer aborts. | Line commented out. Packages come from the local repo (`AddRepoToSourcesTop file:...`). | Full installer run |
| I1b | same | Installs `pluto-sample-media`, which no longer exists. | Installs `lmce-sample-media`, the upstream rename. | Full installer run |
| I1c | same | `Create_And_Config_Devices` creates the Core and the hybrid MD. At first boot, `lmce-core`'s `firstboot_core` creates them again, which leaves two Core device trees. `pluto.conf` points at the second tree, so the first is orphaned and the live MD keeps its generic name. | Device creation removed from the installer. The installation row, `lmce-asterisk`, `Update_StartupScrips.sh` and `Config_Device_Changes.sh` stay. | Emulated (see below) |
| I1d | same | The main flow runs `Configure_Network_Options`, which hard-codes `Core_PK_Device="0"`. It writes the network settings (DeviceData 32/28/292) to device 0, which doesn't exist. | Call commented out. `firstboot_core` writes the same settings to the real Core. | Emulated |
| I2 | `src/install-helpers/install-common.sh` (`install-common.sh.diff`) | The second `UpdateUpgrade` adds `deb.linuxmce.org` back through `AptSrc_AddSource`, and the installer stops again. | Line commented out. | Full installer run (resume) |
| I3 | `src/BootScripts/Network_Parameters.sh` (`Network_Parameters.sh.diff`) | Reads hostname, domain, PPPoE, IPv4/IPv6 interfaces, IPv6 tunnel and VPN settings with no device filter. With a stray row (the device-0 row from I1d) both values come back joined by a space. That gives `netmask 255.255.255.0 eth0`, a duplicate `eth0:1` stanza in `/etc/network/interfaces`, and an internal interface that never comes up. | Each read is limited to the Core device (DeviceTemplate 7), first Core only. On a correct install the result is the same, since every one of these rows lives on the Core. | Code review; the data layout was checked on the test core |
| I4a | `src/install-helpers/install-core.sh` (`install-core.sh.diff`) | `Create_And_Config_Core` always creates a Core. Upstream marks it `TODO: FIXME: Check and do only if not done!`. | Reuses an existing Core and sets `PK_Device` to it. | Code review only |
| I4b | same | `Create_And_Config_Hybrid_MD` renames "the first MD in the table" (`LIMIT 1`), not the one it just created. | Selects the MD controlled by this Core, newest first. | Code review only |
| I5 | `src/Ubuntu_Helpers_NoHardcode/build-scripts/build-replacements.sh` (`build-replacements.sh.diff`) | `chan-sccp-b` was commented out of the replacement build, but `lmce-core` depends on it, so the install cannot resolve. | Build line restored. It builds on trusty once `asterisk` is installed on the build host (the 4.2.0-4lmce1~trusty1 package was built this way). | Package built and installed |

I1 to I3 are what the test needed. I4 hardens first boot so that an installer that still creates devices (an older script, or a rerun) cannot produce a second Core.

## How I1c/I1d were tested

The installer had already run with the old code, so the test VM was restored to its snapshot taken after the installer but before first boot. The Core-1 tree it created (devices 1-27) and the device-0 rows were then deleted before first boot. That is the database a fixed installer leaves. On first boot the result was:

- One Core (device 1), with DCERouter, App Server and HAL under it, and one MD named "The core/hybrid".
- Exactly one DeviceData 32 row, on the Core.
- A clean `/etc/network/interfaces`, with one internal stanza and `netmask 255.255.255.0`. `eth0:1` was up at 192.168.80.1/24.
- The AV Wizard came up after first boot's own reboot.

Still to confirm with a full installer run of the patched `mce-install.sh`: `Update_StartupScrips.sh` and `Config_Device_Changes.sh` now run before any device exists. They should do nothing useful at that point, and first boot redoes the work, but this is unverified.

## Known issues not fixed here

- **SSH is blocked on a single-NIC core.** Single-NIC mode sets `DisableFirewall=1`, but the IPv4 firewall reads `DisableIPv4Firewall`, which stays 0. The result is INPUT policy DROP with no port-22 rule. An SSH setting belongs in the web admin and/or the installer; that is planned for the final 24.04 build.
- **`deb.linuxmce.org` is still referenced elsewhere:** `config_update.sh` (ConfirmDependencies), `Diskless_CreateTBZ.sh` (the MD `sources.list`), and six rows of `pluto_main.RepositorySource_URL`. A replacement repository has not been chosen yet.
- **`perlmagick`** fails to install when the Ubuntu ESM source is enabled.
- **First boot with the VMware SVGA adapter hangs** under VirtualBox. Use `vboxvga` (VirtualBox setting, not a code fix).
- **First-boot work also ran** when the `S90firstboot` rc2 link had been moved aside. The other trigger has not been identified.
- On the test core, DeviceData 302 (IPv6 interfaces) names `eth1`, but there is only `eth0`.
