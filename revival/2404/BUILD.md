# Ubuntu 24.04 (noble amd64) build notes

Build host `LMCE-build-2404` (Ubuntu 24.04.5, amd64, kernel 6.8.0-155-generic). Tree `/var/lmce-build/svn/trunk`, `builder.custom.conf` with `out_dir=/var/lmce-build/out-2404`, `replacements_dir=/var/lmce-build/replacements-2404`, `mkr_dir=/var/lmce-build/MakeRelease-2404`, `local_mirror_dir=/var/www-2404`. Main packages built with `DEB_BUILD_MAINT_OPTIONS=optimize=-lto`. Main version `2.0.0.52`.

## Toolchain differences from 22.04

GCC 13, SWIG 4.2.0 (jammy 4.0.2), liblinphone 5.2 (jammy 4.4), libplist 2.3.0 (jammy 2.2.0), dh-make 2.202304 (jammy 2.202102), dpkg 1.22.6 (jammy 1.21.1), ncurses 6.4, Perl 5.38, binutils 2.42, PHP 8.3.

## Distro scaffolding

- Distro 27 (noble) added next to jammy (26) in: `src/BootScripts/VerifyDistro.sh`, `src/BootScripts/linuxmce`, `src/Core/meta/mkr_postinst.sh`, `web/lmce-admin/mkr_postinst.sh`, `src/NewMD_interactor/disked/90_start_interactor.sh`, `src/UbuntuDiskless/Diskless_CreateTBZ.sh`, `src/Ubuntu_Helpers_NoHardcode/release-pkg.sh`, `test-pkg.sh`, `build-scripts/build-maindebs.sh` (noble block, same excludes as jammy), `build-scripts/build-replacements.sh`, `src/install-helpers/install-common.sh`, `src/new-installer/mce-install.sh`, `src/pluto_main/Define_Distro.h`.
- New `src/Ubuntu_Helpers_NoHardcode/conf-files/noble-amd64/`.

## Replacement package fixes

- `external/vdr/vdr-2.2.0`: ncurses 6.4 makes `WINDOW` opaque; `debian/patches/100_ncurses6-opaque-window.patch` uses `getmaxy`/`getbegy`/`getmaxx`/`getbegx`. `debian/dh-addon-vdrplugin/dh_vdrplugin_depends`: `chomp` the ABI version.
- `ubuntu/asterisk/chan-sccp-b_V4.2/debian/control`: build dependency `libncurses5` -> `libncurses-dev`.
- `external/logitechmediaserver-7.8.1`: patches `noble-perl538` (Perl 5.38 in `buildme.sh`) and `noble-ffmpeg-binutils242` (bundled ffmpeg 0.8.4 inline asm with binutils 2.42).

## Main build fixes

- `src/Generic_Serial_Device/Makefile` + new `src/Generic_Serial_Device/ruby18-compat/ruby/version.h`: SWIG >= 4.1 emits `#include <ruby/version.h>`, but ruby1.8-dev has `version.h` directly in its include dir.
- `src/IRTrans/ccf-amd64.o`, `ccf-i386.o`: tracked prebuilt objects that were dropped when the tree was copied; restored from git (no diff).
- `src/SimplePhone/Makefile`, `SIP_Thread.cpp`: noble's `linphone.pc` has non-empty Cflags without `-I/usr/include/linphone`; liblinphone 5.2 removed `linphone_proxy_config_new`, `linphone_proxy_config_set_identity` and `linphone_core_set_default_proxy`. New `LINPHONE_5X_API` path uses `linphone_core_create_proxy_config` and related calls; older releases keep the old path.
- `src/AirPlay_Streamer/Makefile`: `-lplist` -> `$(shell pkg-config --libs libplist-2.0)` (noble dropped the `libplist.so` symlink).
- `src/MakeRelease/MakeRelease.cpp` + new `src/MakeRelease/normalize-control.py` (installed to `/var/lmce-build/MakeRelease-2404/`): noble dh-make writes the Depends template on several lines; MakeRelease's sed rewrites only the first line, leaving empty entries that dpkg 1.22 rejects. The script folds continuation lines, drops empty entries and `${misc:Depends}`.

Note: MakeRelease `-X` (skip compile if found) reruns do not work after a failed packaging run, because the built binaries in the source dirs are gone by then; use a full `build-maindebs`.

## Clean-install fix

- `pluto-website-admin` depended on `libapache2-mod-php8.1`, `php8.1-curl`, `php8.1-gd`, `php8.1-mysql`, and `pluto-asterisk` on `libsqlite0`; noble has PHP 8.3 and no `libsqlite0`. Fixed in the build database (see `build-db-changes.md`) and the two packages rebuilt.

## Repository

`/var/www-2404` is built by `get-closed-source-debs.sh` then `create-repo.sh` (233 debs). Not published.

## Rollback

Build VM snapshots: `clean-ubuntu-2404-build-base-20261229`, `pre-noble-replacements-20261229`, `main-build-2404-complete-20261230`. Clean VM base: `clean-ubuntu-2404-core-base-20261230`. Pre-change copies of edited files are under `/var/lmce-build/backup`.
