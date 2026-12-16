# I2, I2b: install-helpers/install-common.sh: dead repository

**Files:** src/install-helpers/install-common.sh

**Diff:** `install-common.sh.diff` (unified diff against the file at ad6fca0e0c). Apply from the top of the tree with `patch -p1 < install-common.sh.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

- I2: `UpdateUpgrade` no longer re-adds `deb.linuxmce.org` through `AptSrc_AddSource`.
- I2b: the same `DisableDeadRepos` function as I1e, called at the start of `UpdateUpgrade`, for scripts that use this copy.

## Why

The dead repository made `apt-get update` fail and stopped the install.

## Log

Items 92 (I2) and 96 (I2b).

## Tested

Full runs 3 and 4.

## In the built 14.04 artifacts?

Yes: `lmce-install-scripts_2.0.0.47.26121030000+fix1404r4_i386.deb`.
