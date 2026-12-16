# I7: Install from the media repository

**Files:** src/new-installer/mce-install.sh, src/UbuntuDiskless/Diskless_CreateTBZ.sh

**Diff:** `i7-media-repo.diff` (unified diff against the file at ad6fca0e0c; Applies on top of I1 (`../I1-mce-install/mce-install.sh.diff`).). Apply from the top of the tree with `patch -p1 < i7-media-repo.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

New `SeedLocalRepo`, run before `CreatePackagesFiles`: finds a `lmce-repo` folder on the install media (`$LMCE_MEDIA_REPO`, `/cdrom`, `/media/*`, `/mnt/*`, `/var/lmce-repo`), copies every `.deb` into `/usr/pluto/deb-cache/<distro>-<release>-<arch>` and indexes it. The media director image (`Diskless_CreateTBZ.sh`) no longer lists `deb.linuxmce.org`.

## Why

With deb.linuxmce.org gone, the installer had no package source except what was copied into the cache by hand. Jeffrey chose install media plus a hosted repo (item 100).

## Log

Items 100 and 102.

## Tested

Full run 4 and the ISO install (item 107).

## In the built 14.04 artifacts?

The `mce-install.sh` part is on the install ISO. The `Diskless_CreateTBZ.sh` part is not in the built packages; it was applied by hand on LMCE-test-1404c in item 114.
