# LinuxMCE 20.04 (focal amd64) revival

This directory documents the Ubuntu 20.04.6 LTS (`focal`, `amd64`, `PK_Distro=25`) source build and clean-room Core install verification on branch `revival-2004`.

## Contents

- `BUILD.md`: Build host setup, toolchain versions, source/packaging fixes, APT repository verification, clean-room `LMCE-clean-2004` Core install results, and VM snapshots/rollback.
- `build-db-changes.md`: `PK_Distro=25` (Ubuntu Focal) database additions and clean-install dependency fixes in `main_sqlcvs_utf8` / `pluto_main_build` (not tracked in git).

## Status (2026-12-25)

- Full Ubuntu 20.04.6 LTS (`focal` `amd64`) source build completed on `LMCE-build-2004` with GCC 9.4.0, MySQL 8.0.42, Apache 2.4.41, OpenSSL 1.1.1f (`SECLEVEL=2`), Asterisk 16.2.1, Perl 5.30.0, Qt 5.12.8, and gSOAP 2.8.91.
- All 6 Ubuntu 20.04 clean-install bugs identified during clean-room verification were fixed, rebuilt, and verified on a zero-shim, single-pass `lmce-core` install.
- Local APT repository built and indexed at `/var/www-2004`: **243 `.deb` files** (**162** main packages + **74** replacement packages including `chan-sccp-b`, `logitechmediaserver`, `lmce-ola`, and `lmce-zwave-ozw` + **7** upstream `Architecture: all` asset packages staged in `/var/lmce-build/extras`), with **243** entries indexed in `Packages` / `Packages.gz`, 0 duplicate package entries, and 0 SHA256 mismatches.
- `vdr-plugin-softhddevice` (0.6.1rc1) is intentionally skipped on `focal` because it relies on the FFmpeg 3.x VDPAU API removed in FFmpeg 4.2.

## Zero-shim clean-room verification summary (`LMCE-clean-2004`, 2026-12-25)

- **Target VM:** `LMCE-clean-2004` reverted to offline snapshot `clean-ubuntu-2004-core-base-20261225`.
- **Single-pass install:** `DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" install -y lmce-core` completed with **exit code `0`**, installing **1,030 packages** including **62 `pluto-*` / `lmce-*` packages** (`0` shims, `0` manual workarounds).
- **Package state:** `dpkg --audit` reported **0 issues**.
- **MySQL 8.0.42 (`active`):** All core databases imported cleanly — `pluto_main` (234 tables), `pluto_media` (43 tables), `pluto_security` (11 tables), `pluto_telecom` (19 tables), and `asterisk` (13 tables).
- **Apache 2.4.41 (`active`):** 2048-bit RSA self-signed certificate compliant with OpenSSL 1.1.1 `SECLEVEL=2`; both `http://127.0.0.1/lmce-admin/` and `https://127.0.0.1/lmce-admin/` returned `HTTP/1.1 200 OK`.
- **Asterisk 16.2.1 (`active`):** `lmce-asterisk`, `pluto-asterisk`, and `chan-sccp-b` (`4.2.0-4lmce1~focal1`) installed cleanly; `chan_sccp.so` loaded its configuration (only skipping bind to `192.168.80.1:2000` because the clean VM's internal NIC is not assigned yet).
- **DCERouter:** `/usr/pluto/bin/DCERouter` and `/etc/pluto.conf` installed in place.

## Commits on `revival-2004` since `ba2e4b24fa`

- `b441c0fee8`: Add Ubuntu 20.04 (`focal`, `amd64`, `PK_Distro=25`) scaffolding and MySQL 8.0 postinst support.
- `0e1c8bf283`: Guard removed MySQL 8.0 `my_bool` for `MYSQL_OPT_RECONNECT` across `src/`.
- `7ccda5e5f3`: GCC 9.4, Qt5, gSOAP 2.8.91, SWIG 4, OLA/protobuf, and replacement package build fixes.
- `79027b47c3`: Fix `chan-sccp-b` for Asterisk 16 and `logitechmediaserver` for Perl 5.30.
- `8f807f140a`: Fix MySQL 8.0 `sqlCVS`/`GRANT`s, OpenSSL 1.1.1 2048-bit key, and Asterisk 16 `modules.conf` for clean Core install.
