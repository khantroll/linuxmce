# I5: build-replacements.sh: build chan-sccp-b again

**Files:** src/Ubuntu_Helpers_NoHardcode/build-scripts/build-replacements.sh

**Diff:** `build-replacements.sh.diff` (unified diff against the file at ad6fca0e0c). Apply from the top of the tree with `patch -p1 < build-replacements.sh.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

Restores the commented-out `Build_Replacement_Package chan-sccp-b ubuntu/asterisk/chan-sccp-b_V4.2` line. Needs `asterisk` installed on the build host.

## Why

`lmce-core` depends on `lmce-asterisk`, which depends on `chan-sccp-b`, so `lmce-core` could not be installed.

## Log

Items 86 and 92.

## Tested

Package built and installed on the test VMs.

## In the built 14.04 artifacts?

The package in the repo (`chan-sccp-b_4.2.0-4lmce1~trusty1_i386.deb`) was built by hand from the same source in item 86, before this script change. In the branch the diff is applied on top of the trusty build-order change (see `../../build-patches/`).
