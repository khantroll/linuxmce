# LinuxMCE 24.04 (noble amd64) revival

This directory documents the Ubuntu 24.04 LTS (`noble`, `amd64`, `PK_Distro=27`) source build and clean-room Core install verification on branch `revival-2404`, which starts from `revival-2204` (`cec8e01375`).

## Contents

- `BUILD.md`: toolchain, source/packaging fixes, the local APT repository, clean-room `LMCE-clean-2404` Core install results, and rollback notes.
- `build-db-changes.md`: `PK_Distro=27` (Ubuntu Noble) database changes in `pluto_main_build` / `main_sqlcvs_ubuntu` (not tracked in git).

## Status (2026-12-30)

- Full source build completed on `LMCE-build-2404` with GCC 13, Qt 5.15, MySQL 8.0.46, PHP 8.3, Asterisk 20.6, SWIG 4.2, liblinphone 5.2.
- `build-maindebs`: rc=0, **162 debs** in `out-2404/tmp` (same count as 22.04).
- Local APT repository `/var/www-2404`: **233 `.deb` files**, 233 entries in `Packages` / `Packages.gz` (162 main + 64 replacements + 7 extras).
- Clean-room Core install (`LMCE-clean-2404`, offline snapshot `clean-ubuntu-2404-core-base-20261230`): single-pass unattended `apt-get install -y lmce-core` with `--force-confdef --force-confold` exited **0**, with 0 shims and 0 manual workarounds.
  - `dpkg --audit`: empty. 59 `pluto-*` / `lmce-*` packages installed.
  - `mysql`, `apache2`, `asterisk`: active; `atftpd` is socket-activated (`atftpd.socket` listening on port 69).
  - Databases: `pluto_main` 234 tables, `pluto_media` 43, `pluto_security` 11, `pluto_telecom` 19, `asterisk` 13.
  - `http://localhost/lmce-admin/` and `https://localhost/lmce-admin/`: HTTP 200, page title "LinuxMCE".
  - `/usr/pluto/bin/DCERouter` and `/etc/pluto.conf` present.
  - Asterisk `astmoddir` is `/usr/lib/x86_64-linux-gnu/asterisk/modules`; `chan_sccp.so` loads (Not Running before Core network setup, as on 22.04).
- Not yet exercised: lmce-admin pages beyond the index page under PHP 8.3; Core setup wizard and network configuration.
- Remaining optional items: 89 (SSH in web admin/installer) and 95 (remove deb.linuxmce.org references).
