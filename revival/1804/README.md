# LinuxMCE 18.04 (bionic i386) revival

This directory documents the Ubuntu 18.04.6 LTS (bionic, i386, PK_Distro=24) build and clean-room Core install verification on branch `revival-1804`.

## Contents

- `PLAN.md`: Initial architecture, toolchain, and phased VM plan for Ubuntu 18.04.
- `BUILD.md`: Build host setup, source/toolchain changes, APT repo verification, clean-room `LMCE-clean-1804` Core install results, and VM snapshots/rollback.
- `build-db-changes.md`: `PK_Distro=24` (Ubuntu Bionic) database additions in `main_sqlcvs_utf8` / `main_sqlcvs_ubuntu` (not tracked in git).

## Status (2026-12-24)

- Full Ubuntu 18.04 (`bionic` `i386`) source build completed on `LMCE-build-1804` with GCC 7.5.0, OpenSSL 1.1.1, PHP 7.2.24, MySQL 5.7.42, gSOAP 2.8.60, and libcec 4.0.2.
- Local APT repository built and indexed at `/var/www-1804`: **238 `.deb` files** (**162** main packages + **76** replacement packages), all verified valid via `dpkg-deb -I`, with **232** entries indexed in `Packages` / `Packages.gz` (6 xineliboutput packages have both `2yavdr2` and `2yavdr2~bionic1` `.deb` files; `Packages` indexes one per package name).
- Clean-room `lmce-core` install verified on `LMCE-clean-1804` (fresh Ubuntu 18.04.6 LTS `i386` VM) against `/srv/lmce1804` (copied from `/var/www-1804`).

## Clean-room verification summary (LMCE-clean-1804, 2026-12-24)

- **Dry-run dependency resolution:** `apt-get install -s lmce-core` resolved cleanly (`604` packages to install, `0` broken dependencies) after installing temporary shim package `lmce-1804-clean-test-shims` (`Depends: iproute2, s-nail`; `Provides: iproute, heirloom-mailx, lmce-avwizard-sounds, lmce-skins-basic, lmce-skins-bluecrystal, lmce-skins-slate, lmce-skins-titanium, lmce-skins-uita, video-wizard-videos`).
- **Installed package state:** After applying reversible clean-install fixes (restarting MySQL to load `/etc/mysql/conf.d/lmce.cnf`, installing `libdbi-perl` + `libdbd-mysql-perl`, creating `/usr/pluto/orbiter`, and running `dpkg --force-confdef --force-confold --configure -a`), `dpkg --audit` reported **0 issues** with **53 real LinuxMCE packages** installed (**8** `lmce*` + **45** `pluto*`, plus `lmce-1804-clean-test-shims` = 54 total matching `lmce*`/`pluto*`).
- **MySQL 5.7.42 (`sql_mode=""`):** All four LinuxMCE databases imported cleanly — `pluto_main` (234 tables; 2,272 DeviceTemplates, 848 Packages), `pluto_media` (43 tables), `pluto_security` (11 tables), `pluto_telecom` (19 tables).
- **Apache 2.4.29 / PHP 7.2.24 / `lmce-admin`:** `http://127.0.0.1/lmce-admin/`, `index.php?section=wizard&rightSection=login` (2,812 bytes), and `index.php?section=userHome` all returned `HTTP/1.1 200 OK` with zero PHP fatal errors (only the benign `Use of undefined constant E_NONE` warning in `adodb.inc.php:36`).
- **Core services & binaries:** `mysql`, `apache2`, `bind9`, and `asterisk` active; `/usr/pluto/bin/DCERouter` (`ldd` clean, no missing shared libraries), `/usr/pluto/bin/StartCoreServices.sh`, `/etc/pluto.conf`, and `/etc/systemd/system/linuxmce.service.d/lmce.conf` installed.

## Commits on revival-1804 since 99fba36619 (local, unpushed)

- `a10464babd`: Add Ubuntu 18.04 (bionic, PK_Distro=24) scaffolding and Step B clean-install fixes.
- `d908721c45`: Bionic GCC 7.5, Perl 5.26, and replacement package build fixes.
- `9f6acee019`: GCC 7.5 fixes for sqlCVS/BD, git SVNrevision fallback, and ONVIF gSOAP 2.8.60 regeneration.
- `9d1b7c694a`: Replace C++98 explicit `make_pair<T1,T2>` with `std::pair<T1,T2>` for GCC 7.5 C++14 default.
- `91fd5c97cc`: Add `libcdparanoia-dev` to `bionic-i386/build-packages` for `Xine_Player`.
- `e87ea499bc`: Fix remaining GCC 7.5, libpng16, libcurl4, Tcl 8.6, and Qt5 OpenGL build breaks.
- `7e2c69fb1d`: `CEC_Adaptor`: support `libcec` 4.x API on Ubuntu 18.04 (bionic).

## Clean-install packaging fixes needed for next rebuild

1. **Bionic package renames / missing media-asset packages (`Package_Source_Compat` / control files):**
   - Replace `iproute` with `iproute2` and `heirloom-mailx` with `s-nail` for `PK_Distro=24`.
   - Build or source the 7 static media/skin asset packages (`lmce-avwizard-sounds`, `lmce-skins-basic`, `lmce-skins-bluecrystal`, `lmce-skins-slate`, `lmce-skins-titanium`, `lmce-skins-uita`, `video-wizard-videos`) that are not produced by `build-maindebs.sh`.
2. **`pluto-database-settings` postinst ordering:** Restart `mysql` *before* running `GRANT ALL PRIVILEGES ON pluto_main.* to 'root'@'127.0.0.1';` (or use `CREATE USER IF NOT EXISTS`) so `/etc/mysql/conf.d/lmce.cnf` (`sql_mode=""`) disables MySQL 5.7's `NO_AUTO_CREATE_USER` before the grant executes.
3. **`pluto-system-database` dependencies:** Add `libdbi-perl` and `libdbd-mysql-perl` to `Depends` for `PK_Distro=24` so `/usr/pluto/bin/update2utf8.pl` succeeds during postinst.
4. **`pluto-website-admin` postinst:** Ensure `mkdir -p /usr/pluto/orbiter` runs before `ln -sf ... /usr/pluto/orbiter/floorplans` on core-only installs.
5. **`lmce-asterisk` postinst:** Update the MySQL 5.7 user query that references removed column `mysql.user.password` (`ERROR 1054`, renamed to `authentication_string` in MySQL 5.7).
6. **Non-interactive APT installs:** Pass `-o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold"` so `bind9` does not abort on `/etc/bind/named.conf.options` conffile prompts.

## Next steps

1. Apply the clean-install packaging fixes above in `revival-1804` + `main_sqlcvs_utf8` (`PK_Distro=24`) and rebuild affected packages.
2. Retest clean `lmce-core` install on `LMCE-clean-1804` (restored to `clean-ubuntu-1804-base-20261224`) with zero shims and zero manual postinst workarounds.
3. Push `revival-1804` commits to GitHub once approved.
