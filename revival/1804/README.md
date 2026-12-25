# LinuxMCE 18.04 (bionic i386) revival

This directory documents the Ubuntu 18.04.6 LTS (bionic, i386, PK_Distro=24) build and clean-room Core install verification on branch `revival-1804`.

## Contents

- `PLAN.md`: Initial architecture, toolchain, and phased VM plan for Ubuntu 18.04.
- `BUILD.md`: Build host setup, source/toolchain changes, APT repo verification, clean-room `LMCE-clean-1804` Core install results, and VM snapshots/rollback.
- `build-db-changes.md`: `PK_Distro=24` (Ubuntu Bionic) database additions and clean-install dependency fixes in `main_sqlcvs_utf8` / `pluto_main_build` (not tracked in git).

## Status (2026-12-24)

- Full Ubuntu 18.04 (`bionic` `i386`) source build completed on `LMCE-build-1804` with GCC 7.5.0, OpenSSL 1.1.1, PHP 7.2.24, MySQL 5.7.42, gSOAP 2.8.60, and libcec 4.0.2.
- All 5 clean-install packaging bugs identified in the initial clean-room test have been fixed, rebuilt, and verified on a zero-shim, zero-workaround clean-room install.
- Local APT repository built and indexed at `/var/www-1804`: **245 `.deb` files** (**162** main packages + **76** replacement packages + **7** upstream `Architecture: all` skin/avwizard/video asset packages staged in `/var/lmce-build/extras`), with **239** entries indexed in `Packages` / `Packages.gz` (6 xineliboutput packages have both `2yavdr2` and `2yavdr2~bionic1` `.deb` files; `Packages` indexes one per package name).

## Zero-shim clean-room verification summary (LMCE-clean-1804, 2026-12-24)

- **Dry-run dependency resolution:** `apt-get install -s lmce-core` exited `0` with **614 packages** to install and **0 broken dependencies** with **no shim packages** installed.
- **Live single-pass install:** `DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" install -y lmce-core` completed with **exit code `0`** and zero manual postinst workarounds.
- **Installed package state:** `dpkg --audit` reported **0 issues** with **60 genuine LinuxMCE packages** installed (**14** `lmce*` + **45** `pluto*` + **1** `video-wizard-videos`, `0` shims).
- **Zero legacy clean-install errors:** Confirmed `0` occurrences of MySQL `ERROR 1054` (`lmce-asterisk`), `0` `ERROR 1133` (`pluto-database-settings`), `0` `Can't locate DBI.pm` (`pluto-system-database`), and `0` `/usr/pluto/orbiter/floorplans` errors (`pluto-website-admin`).
- **MySQL 5.7.42 (`sql_mode=""`):** All databases imported cleanly — `pluto_main` (234 tables; 2,272 DeviceTemplates, 848 Packages), `pluto_media` (43 tables), `pluto_security` (11 tables), `pluto_telecom` (19 tables), and `asterisk` (13 tables, with `asteriskuser@localhost` configured via `mysql_native_password`).
- **Apache 2.4.29 / PHP 7.2.24 / `lmce-admin`:** `http://127.0.0.1/lmce-admin/` and `index.php?section=userHome` returned `HTTP/1.1 200 OK` with zero PHP fatal/parse errors.
- **Core services & binaries:** `mysql`, `apache2`, `bind9`, and `asterisk` active; `/usr/pluto/bin/DCERouter` `ldd` clean.

## Commits on revival-1804 since 99fba36619 (local, unpushed)

- `a10464babd`: Add Ubuntu 18.04 (bionic, PK_Distro=24) scaffolding and Step B clean-install fixes.
- `d908721c45`: Bionic GCC 7.5, Perl 5.26, and replacement package build fixes.
- `9f6acee019`: GCC 7.5 fixes for sqlCVS/BD, git SVNrevision fallback, and ONVIF gSOAP 2.8.60 regeneration.
- `9d1b7c694a`: Replace C++98 explicit `make_pair<T1,T2>` with `std::pair<T1,T2>` for GCC 7.5 C++14 default.
- `91fd5c97cc`: Add `libcdparanoia-dev` to `bionic-i386/build-packages` for `Xine_Player`.
- `e87ea499bc`: Fix remaining GCC 7.5, libpng16, libcurl4, Tcl 8.6, and Qt5 OpenGL build breaks.
- `7e2c69fb1d`: `CEC_Adaptor`: support `libcec` 4.x API on Ubuntu 18.04 (bionic).
- `d713708cc5`: Document Ubuntu 18.04 build, repo, and initial clean-room Core install findings.
- *(this commit)*: Fix bionic clean-install postinst/SQL bugs (`pluto-database-settings`, `pluto-website-admin`, `lmce-asterisk`) and document zero-shim retest results.

## Next steps

1. Push `revival-1804` commits to GitHub once approved.
2. Optionally proceed to Ubuntu 20.04 (focal) / 24.04 (noble) revival work.
