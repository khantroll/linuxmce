# I1 (I1a-I1e): new-installer/mce-install.sh: dead repository, sample media, MD lookup, device-0 network write

**Files:** src/new-installer/mce-install.sh

**Diff:** `mce-install.sh.diff` (unified diff against the file at ad6fca0e0c). Apply from the top of the tree with `patch -p1 < mce-install.sh.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

- I1a: `ConfigSources` no longer adds `deb.linuxmce.org`; packages come from the local repo.
- I1b: installs `lmce-sample-media` (the upstream rename) instead of `pluto-sample-media`.
- I1c: after creating the hybrid MD, looks up the MD controlled by this Core (`$Core_PK_Device`, newest first) instead of the first MD in the table (`LIMIT 1`). Device creation itself is kept, because it is what makes `Config_Device_Changes` install the MD package set (`lmce-md-meta`).
- I1d: the main flow no longer calls `Configure_Network_Options`, which hard-codes `Core_PK_Device="0"` and wrote network DeviceData 32/28/292 to a device 0 that does not exist. First boot writes the same settings to the real Core.
- I1e: new `DisableDeadRepos`, called at the start of `UpdateUpgrade`. It comments out (prefix `#sys3-deadrepo# `) any active `deb`/`deb-src` line naming `deb.linuxmce.org` in `sources.list` and `sources.list.d/*.list`, saving each file once as `<file>.pre-deadrepo`. Idempotent. Interim; I6/I8 are the follow-ups.

## Why

On a clean 14.04 the original installer stopped at `apt-get update` (deb.linuxmce.org returns 404), asked for a package that no longer exists, and on first boot produced a duplicate Core, a device-0 row and a broken `/etc/network/interfaces`.

## Log

Revival Log items 86-97 (I1a/I1b found in 86; root cause of the duplicate Core in 90-91; written up in 92; I1c revised in 94-95; I1e added in 96; full run 3 passed in 97).

## Tested

Full unattended install runs 3 and 4 on clean 14.04.6 i386 VMs; ISO install (item 107).

## In the built 14.04 artifacts?

Yes: the `installer/mce-install.sh` on `lmce-install-1404.iso` is this patch plus I7 (not I9).
