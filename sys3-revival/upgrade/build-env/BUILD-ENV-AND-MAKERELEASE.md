# Step 6: trusty i386 build environment and toolkit MakeRelease

Build VM: `LMCE-build-1404` (Ubuntu 14.04 i386). Source: LinuxMCE commit `ad6fca0e0c`, exported with
`git archive` (no `.git`, no SVN metadata).

## 6a. Build environment (snapshot `build-env-ready`)

- Source staged at `/var/lmce-build/svn/trunk` (the toolkit's `${svn_dir}/${svn_branch_name}`).
- `/usr/local/lmce-build` -> `src/Ubuntu_Helpers_NoHardcode`;
  `/etc/lmce-build` -> `src/Ubuntu_Helpers_NoHardcode/conf-files/trusty-i386`.
  `install.sh` builds the `/etc/lmce-build` link target from `Arch`, which came out with a trailing
  newline; the link was created by hand with the correct target.
- `builder.custom.conf` (this folder): local sqlCVS (`sqlcvs_host=localhost`), local build DB, no DVD
  builds, fake win32 binaries, 2 make jobs.
- `/usr/local/bin/svn` (this folder, `svn-info-shim.sh`): answers only `svn info` with a fixed revision
  `30000` so `version-helper.sh` works; any other subcommand fails loudly. `svn.linuxmce.org` is dead.
- Installed the `trusty-i386/build-packages` list (1,244 packages) from archive.ubuntu.com, except
  `dvb-s2api-liplianin-headers` and `libeibclient-dev`, which the toolkit builds from source.
- `/var/lmce-build/MakeRelease` pre-populated with the Step 5 bootstrap binaries.

## 6b. Toolkit `build-makerelease.sh` (snapshot `toolkit-makerelease-built`)

First run failed in `SerializeClass`: `mkdir -p ../lib: File exists`. `pluto_main`'s Makefile copies its
library to `../lib` without creating the directory first, so with no `src/lib` it wrote a regular file
named `lib`. An SVN checkout has `src/lib` and `src/bin` as directories, but git does not store empty
directories. Fix: delete the stray file and run `mkdir -p src/lib src/bin` before the stage.

Second run: exit 0 in 23 minutes (pluto_main 21.7 min). Built pluto_main, PlutoUtils, SerializeClass,
LibDCE, WindowUtils, MakeRelease, MakeRelease_PrepFiles and copied them to `/var/lmce-build/MakeRelease`.

Smoke test `smoke_06_toolkit_makerelease.sh /var/lmce-build/svn/trunk lmcereader <scratch>` (this folder;
Step 5's test pointed at `main_sqlcvs_utf8`): passed. Selected all 6 test packages
(133,134,154,801,888,927 -> sources 4503, 4505, 4461, 4606, 4781, 4871) without DB writes; built
`pluto-capture-card-scripts_2.0.0.0_i386.deb` with all 13 scripts byte-identical to
`src/Setup_CaptureCards/*.sh`.

## Next

`import-databases.sh` (dumps local sqlCVS DBs, runs MakeRelease_PrepFiles, builds `pluto_main_build`),
then `build-replacements.sh` for the third-party trees, then `build-maindebs.sh`.
