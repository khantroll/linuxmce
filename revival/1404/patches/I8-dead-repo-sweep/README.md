# I8: Sweep of remaining deb.linuxmce.org references

**Files:** install-helpers/install-all, UbuntuDiskless/Diskless_CreateTBZ.sh (raspbian line), Ubuntu_Helpers_NoHardcode/build-scripts/{makedvd.sh,finalizedvd.sh,import-win32bins.sh}, Ubuntu_Helpers_NoHardcode/update-repo.sh, mce-installer/src/mce-installer-NvidiaDrivers.sh, web/lmce-admin/orbiter.php, web/lmce-admin/operations/myDevices/orbiters/orbitersWin.php

**Diff:** `i8-dead-repo-sweep.diff` (unified diff against the file at ad6fca0e0c). Apply from the top of the tree with `patch -p1 < i8-dead-repo-sweep.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

Dead host lines disabled or replaced: the DVD preseed uses `file:///cdrom/lmce-repo`; `update-repo.sh` is retired with a pointer to `build-repo-1404.sh`; the Windows-binary fetch needs an explicit `LMCE_WIN32_URL`; the Orbiter APK links are neutral. Archive scripts under `new-installer/archive/` and the `fremantle` files are left as history. The `RepositorySource_URL` rows stay; I6 skips them.

## Why

Item 95 (Jeffrey's requirement): remove every active reference to the dead repository.

## Log

Item 103.

## Tested

Shell syntax check only.

## In the built 14.04 artifacts?

No. Source only; not in the built packages or the ISO.
