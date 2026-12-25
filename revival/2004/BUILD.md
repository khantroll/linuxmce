# Ubuntu 20.04.6 LTS (`focal` `amd64`) Build & Verification Notes

## Target Platform & Toolchain (`LMCE-build-2004`)

| Component | Version |
|---|---|
| OS | Ubuntu 20.04.6 LTS (`focal`, `amd64`, `PK_Distro=25`) |
| Kernel | `5.4.0-216-generic` |
| Compiler | GCC 9.4.0 (`9.4.0-1ubuntu1~20.04.2`) |
| Database | MySQL 8.0.42 (`8.0.42-0ubuntu0.20.04.1`) |
| Web / PHP | Apache 2.4.41, PHP 7.4 |
| TLS | OpenSSL 1.1.1f (`SECLEVEL=2`) |
| Telephony | Asterisk 16.2.1 (`1:16.2.1~dfsg-2ubuntu1`) |
| Perl | Perl 5.30.0 |
| Qt | Qt 5.12.8 (`qtbase5-dev`) |
| gSOAP | gSOAP 2.8.91 (`libgsoap-2.8.91`) |

## Build Pipeline & Repository Summary

Build scripts live in `/usr/local/lmce-build/` (sourced from `ubuntu/focal-amd64/` and `build-scripts/`) and target `/var/www-2004/`:

1. `prepare.sh` — installs `focal-amd64/build-packages`, prepares `/var/lmce-build`, and seeds `main_sqlcvs_utf8` / `pluto_main_build`.
2. `import-external-files.sh` & `import-win32bins.sh` (`win32_create_fake=yes` for placeholder `Pluto_S60.sis` / Win32 assets in `src/bin`).
3. `build-replacements.sh` — builds third-party / patched replacement `.deb`s with `~focal1` suffixes.
4. `build-maindebs.sh` / `MakeRelease` — compiles LinuxMCE sources and packages all `PK_Distro=25` main packages (**162 main `.deb`s**, RC 0). Note: source package 505 (`Pluto ZWave Lighting Source`) maps to `src/bin`, so `src/ZWave-OZW` was built and copied to `src/bin/ZWave` prior to packaging.
5. Repository indexing — `dpkg-scanpackages -m . /dev/null > Packages`, `gzip -9c Packages > Packages.gz`, and `apt-ftparchive ... release . > Release`.

### Final `/var/www-2004` Repository Stats

- **Total `.deb` files:** 243 (162 main + 74 replacements + 7 `Architecture: all` extras)
- **Indexed packages in `Packages`:** 243 (0 duplicates, 0 SHA256 mismatches)
- **Notable rebuilt replacements:** `chan-sccp-b` (`4.2.0-4lmce1~focal1`) + `chan-sccp-b-dbg`, `logitechmediaserver` + 4 companion packages, `lmce-ola`, `lmce-zwave-ozw`.
- **Intentional skip:** `vdr-plugin-softhddevice` (0.6.1rc1) — uses FFmpeg 3.x VDPAU APIs removed in FFmpeg 4.2.

## Major Porting Fixes for Ubuntu 20.04 (`focal`)

### Main Source Fixes (`b441c0fee8`, `0e1c8bf283`, `7ccda5e5f3`)

- **MySQL 8.0 `my_bool` removal:** Guarded `my_bool` across 12 files in `src/` for `MYSQL_OPT_RECONNECT` compatibility with `libmysqlclient21`.
- **`Advanced_IP_Camera` (ONVIF / gSOAP 2.8.91):** Regenerated gSOAP sources with `soapcpp2` 2.8.91 (`soapC.cpp`, `soapH.h`, `soapStub.h`, `*BindingProxy.*`, `*.nsmap`), created `gsoap/` before copying plugin sources, and passed `-UDEBUG`.
- **Qt5 & `libqjson` removal:** Ported `DLNA` from Qt4 to Qt5 (`QT_SELECT=5 moc`, `-lQt5Gui -lQt5Core -lQt5Network`). Replaced removed `libqjson` with Qt5 `QJsonDocument` / `QJsonParseError` in `Hue_Controller`, `autotagger`, and `Cloud_Interface`.
- **`SimplePhone` (`liblinphone` 3.12):** Updated include path (`/usr/include/linphone`), linked `-llinphone`, adapted auth callback signature with domain, 6-arg `linphone_auth_info_new`, and `const` display callbacks.
- **`Generic_Serial_Device`:** SWIG 4 wrapper adjustment and `rb_gvar_setter_t` typedef for Ruby 1.8 headers.
- **`Disk_Drive`:** Replaced removed `<stropts.h>` with `<sys/ioctl.h>`.
- **`UpdateMedia`:** Updated `Exiv2::AnyError` to `Exiv2::Error` for `exiv2` 0.27.
- **`IRTrans`:** Linked with `-no-pie`.
- **Executable bits:** Marked `Asterisk/create_amp_visualonline.pl` and `JSON_Plugin/post_make.sh` executable.

### Replacement Package Fixes (`7ccda5e5f3`, `79027b47c3`)

- **`chan-sccp-b` (Asterisk 16.2.1):** Passed `AST_MODULE_SELF_SYM` and `ASTMM_LIBC=ASTMM_IGNORE` in `debian/rules`; guarded removed `ASTERISK_FILE_VERSION`, `ast_register_file_version`, and `ast_callid_unref`; dropped Asterisk 13 `.nonoptreq = chan_local` in `ast113.c`; replaced `#pragma once` handling in `sccp_enum.h` with an include guard.
- **`logitechmediaserver` (Perl 5.30):** Updated CPAN builder patch to accept Perl 5.30 and exported `PERL_USE_UNSAFE_INC=1` in `debian/rules` so `buildme.sh` finds `inc/Module/Install.pm`.
- **`openzwave` 1.3.1224:** Downgraded `-Werror` to `-Wno-error` for GCC 9 `-Wrestrict` in `DoorLockLogging.cpp`.
- **`vdr` 2.2.0:** Guarded removed `AUDIO_GET_PTS` and replaced `stime()` with `clock_settime()`.
- **`lirc` 0.9.0:** Included `<sys/sysmacros.h>` for `major()`/`minor()`.
- **`motion`:** Added `my_bool` typedef for MySQL 8.0 headers.
- **`ruby1.8`:** Allowed system GCC, added `-fwrapv`, skipped `ext/openssl` on OpenSSL 1.1+.

## Clean-Room Core Install Fixes (`8f807f140a` + DB updates)

Six Ubuntu 20.04 runtime/packaging issues caught during clean-room testing on `LMCE-clean-2004` and fixed cleanly:

1. **Stale `libqjson0` dependencies:** Removed `libqjson0` from `lmce-autotagger` and `lmce-hue-controller` package dependencies in `pluto_main_build` / `main_sqlcvs_utf8` and rebuilt both `.deb`s.
2. **MySQL 8.0 startup typo (`pluto-database-settings`):** Fixed stray `t` before `skip-log-bin` in `src/database/mkr_postinst_mysql.sh`.
3. **MySQL 8.0 `sqlCVS` schema parsing (`pluto-sqlcvs`):** Updated `src/sqlCVS/Repository.cpp` and `src/sqlCVS/Table.cpp` to strip MySQL 8.0's `DEFAULT_GENERATED` extra token and prevent duplicate `ON UPDATE CURRENT_TIMESTAMP` clauses.
4. **MySQL 8.0 user creation syntax:** Migrated database `mkr_postinst_*.sh` scripts and `src/transmission-client/mkr_postinst.sh` from removed `GRANT ... IDENTIFIED BY` to `CREATE USER IF NOT EXISTS ... IDENTIFIED BY ...` + `GRANT`.
5. **Asterisk 16 `modules.conf` (`lmce-asterisk`):** Commented out 4 removed modules in `src/lmce-asterisk/root/etc/asterisk/modules.conf` and added `noload => chan_skinny.so` to avoid port 2000 conflict with `chan-sccp-b`.
6. **OpenSSL 1.1.1 `SECLEVEL=2` (`pluto-website-admin`):** Upgraded self-signed RSA key generation in `web/lmce-admin/mkr_postinst.sh` from 1024-bit to 2048-bit.

## Clean-Room Verification (`LMCE-clean-2004`)

Verified after reverting `LMCE-clean-2004` to offline snapshot `clean-ubuntu-2004-core-base-20261225`:

- Single-pass `apt-get install -y lmce-core`: **exit 0**, 1,030 packages installed, 62 `pluto-*`/`lmce-*` packages, `dpkg --audit` clean.
- **MySQL 8.0.42 (`active`):** `pluto_main` (234 tables), `pluto_media` (43), `pluto_security` (11), `pluto_telecom` (19), `asterisk` (13).
- **Apache 2.4.41 (`active`):** 2048-bit RSA cert; HTTP 200 OK on `http://127.0.0.1/lmce-admin/` and `https://127.0.0.1/lmce-admin/`.
- **Asterisk 16.2.1 (`active`):** `lmce-asterisk`, `pluto-asterisk`, and `chan-sccp-b` configured cleanly; `chan_sccp.so` loaded config cleanly.
- **DCERouter:** `/usr/pluto/bin/DCERouter` and `/etc/pluto.conf` present.

## VM Snapshots & Rollback

### `LMCE-build-2004` (`{ffcef258-8ee8-4d42-982d-16127d325b12}`)

- `clean-ubuntu-2004-build-base-20261224` — Clean Ubuntu 20.04.6 LTS `amd64` base + SSH key + NOPASSWD sudo.
- `pre-focal-build-20261224` — Seeded with 230 focal toolchain packages, MySQL 8.0.42 + `main_sqlcvs_utf8`, `revival-2004` checkout.
- `pre-focal-maindebs-20261224` — After `PK_Distro=25` scaffolding, MySQL 8.0 `my_bool` fixes, and `MakeRelease` compile.
- `pre-focal-sccp-lms-20261225` — After initial 236-deb focal build (`7ccda5e5f376`), before `chan-sccp-b` and `logitechmediaserver` fixes.

### `LMCE-clean-2004` (`{8bf099b4-fa9c-41b5-a3bb-6d4d94d41b15}`)

- `clean-ubuntu-2004-core-base-20261225` — Clean Ubuntu 20.04.6 LTS `amd64` base before `lmce-core` install.
