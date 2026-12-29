# LinuxMCE 22.04 (jammy amd64) revival

This directory documents the Ubuntu 22.04 LTS (`jammy`, `amd64`, `PK_Distro=26`) source build and clean-room Core install verification on branch `revival-2204`.

## Contents

- `BUILD.md`: toolchain, source/packaging fixes, the local APT repository, clean-room `LMCE-clean-2204` Core install results, and rollback notes.
- `build-db-changes.md`: `PK_Distro=26` (Ubuntu Jammy) database changes in `main_sqlcvs_ubuntu` / `pluto_main_build` (not tracked in git).

## Status (2026-12-28)

- Full source build completed on `LMCE-build-2204` with GCC 11.4.0, Qt 5.15.3, MySQL 8.0, PHP 8.1, Asterisk 18.10, gSOAP 2.8.117.
- Local APT repository `/var/www-2204`: **233 `.deb` files**, 233 entries in `Packages` / `Packages.gz`.
- Clean-room Core install (`LMCE-clean-2204`, offline snapshot `clean-ubuntu-2204-core-base-20261228`): single-pass unattended `apt-get install -y lmce-core` with `--force-confdef --force-confold` exited **0**, with 0 shims and 0 manual workarounds.
  - `dpkg --audit`: empty. 59 `pluto-*` / `lmce-*` packages installed.
  - `mysql`, `apache2`, `asterisk`, `atftpd`: active.
  - Databases: `pluto_main` 234 tables, `pluto_media` 43, `pluto_security` 11, `pluto_telecom` 19, `asterisk` 13.
  - `http://localhost/lmce-admin/` and `https://localhost/lmce-admin/`: HTTP 200.
  - `/usr/pluto/bin/DCERouter` and `/etc/pluto.conf` present.
  - Asterisk `astmoddir` is the multiarch `/usr/lib/x86_64-linux-gnu/asterisk/modules`; `chan_sccp.so` loads and only declines to bind `192.168.80.1:2000` because the internal NIC is not configured before Core setup (verified listening once the address exists).
- Not yet exercised: lmce-admin pages beyond the index and login pages under PHP 8.1; DLNA with a real renderer.
