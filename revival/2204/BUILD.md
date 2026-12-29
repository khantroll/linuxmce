# Ubuntu 22.04 (jammy amd64) build notes

Build host `LMCE-build-2204` (Ubuntu 22.04, amd64). Tree `/var/lmce-build/svn/trunk`, `builder.custom.conf` with `out_dir=/var/lmce-build/out-2204`, `replacements_dir=/var/lmce-build/replacements-2204`, `local_mirror_dir=/var/www-2204`. Main packages built with `DEB_BUILD_MAINT_OPTIONS=optimize=-lto`.

## Toolchain

GCC 11.4.0, Qt 5.15.3, MySQL 8.0, PHP 8.1, Apache 2.4, OpenSSL 3, Asterisk 18.10, gSOAP 2.8.117, Python 3.10.

## Source and packaging fixes

### Compiler (GCC 11 / C++17 default)
- `src/PlutoUtils/make.rules`: `-std=gnu++14`, `-Wno-narrowing`, `-fcommon` for legacy code.
- `src/Orbiter/OpenGL/Widgets/bezierwindow.cpp`, `src/DCE/Virtual_Device_Translator.cpp` (case-label cast): GCC 11 errors.
- `src/HAL/udi-helper.h`: include GLib (>= 2.68 pulls in `<type_traits>`) outside `extern "C"`.
- `src/Hue_Controller/HueController/HueController.pro`: `QMAKE_CXXFLAGS += -std=gnu++14 -Wno-narrowing`.
- `src/SimplePhone/SIP_Thread.cpp`: liblinphone 4.4 removed the old vtable callbacks; use the call-state path.
- `ubuntu/lirc-0.9.0-0ubuntu1+lmce1/debian/rules`: `-fcommon`.

### Qt 5.15
- `external/hupnp` (HUPnP core + AV): Qt5 port of removed Qt calls (13 edits, behaviour unchanged); `build-replacements.sh` builds it with Qt5 so DLNA can link.
- `src/qMediaPlayer/qMediaPlayer.cpp`: `endl` -> `Qt::endl`.

### Libraries and packaging
- `src/Advanced_IP_Camera/Makefile`: gSOAP 2.8.117 needs `custom/struct_timeval.c`; ONVIF stubs are generated from the in-tree `onvif.h` (offline, reproducible; `make onvif-get` refreshes it by hand).
- `external/vdr/vdr-2.2.0`: drop `dh-systemd`, `python` -> `python3`; `recording.c` pointer-vs-integer comparison rejected by GCC 11.
- `ubuntu/vdrnfofs-0.5`: Python 3 (`pybuild`).
- `external/logitechmediaserver-7.8.1/patches/xenial-perl522`: accept Perl 5.34 and fix the bundled ICU pointer comparison for GCC 11.
- `build-replacements.sh`: `xineliboutput` skipped (libxine2 1.2.11 removed private fields; universe ships `xineliboutput` 2.2.0).
- `conf-files/jammy-amd64/build-packages`: adds `python3-all` (and the jammy build dependencies).
- `debian/compat` bumps to 7 where jammy's debhelper rejects 5; `debian/changelog` entries carry the `~jammy1` suffix written by the replacement build.

### Clean-install fixes (found by the clean-room install)
1. `src/DCERouter/mkr_postinst.sh`: jammy has no `update-inetd`; when it is missing, configure the standalone `atftpd` (`USE_INETD=false`, same options as the inetd line) and enable it.
2. `web/lmce-admin` (PHP 8.1): string offsets `{}` -> `[]`; `unset($this)` removed; `MetaColumns` signature matches the parent; one-argument `parse_str()` -> two-argument + `extract()`; `include/php7-compat.inc.php` (loaded by `auto_prepend_file`) gains `E_NONE`, `get_magic_quotes_*`, `set_magic_quotes_runtime`, `each()` and `create_function()` shims.
3. `ubuntu/asterisk/chan-sccp-b_V4.2`: Asterisk 18 poisons `strtok`; use `strtok_r` with a thread-local save pointer in the four files that call it. `debian/rules` installs to the multiarch module dir when it exists. `chan_sccp.h` declares the version strings `extern`; `sccp_mwi.c` includes `asterisk/mwi.h` when present.
4. `src/lmce-asterisk/debian/postinst`: create the `asterisk` system user if the `asterisk` package has not been configured yet (dependency loop through `asterisk-config-custom`), and point `astmoddir` at the multiarch module dir.

## Repository

`/var/www-2204` is built by `create-repo.sh` plus `dpkg-scanpackages . /dev/null > Packages; gzip -9c Packages > Packages.gz` (233 debs). Published signed copy: `https://repo.nedragaardkeep.quest/site/2204/`.

## Rollback

Build VM and clean VM snapshots on the VirtualBox host; the clean VM base is `clean-ubuntu-2204-core-base-20261228`. Pre-change copies of every edited file are kept on the build VM under `/var/lmce-build/backup`.
