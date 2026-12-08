# Trusty designer recovery and MakeRelease trial

The February 2016 i386 DVD database supplied the designer catalog. Its `psc_designer_tables`
registry lists 41 tables. The overlay also imports seven static Page Setup, Quick Start,
template and criteria-list tables and reconnects the three template-to-UI link tables. The
export excludes SQLCVS history and installation-specific records. The candidate is a clone
of the step 4b staging database on LMCE-build-1404.

## Designer validation

`lmce_2016_ui_reference` contains 48 original tables. `tools/stage_05_ui.py` applies those
definitions transactionally to `lmce_2016_step5_candidate`. Build the reference tables from
the candidate schema so their column order is identical. All 48 had matching native MySQL
checksums after application. Checksums for eight protected tables, including devices,
users, Orbiters and installation-specific criteria, matched the step 4b clone.

The overlay recovered all 426 missing named UI IDs and template 43. The three historical
Criteria IDs 2, 3 and 4 were absent from the DVD database. The candidate has 296 screens,
3,291 design objects and 77,298 design-variation parameter rows. It restores 59 template
design mappings and 10 template media design mappings. `tools/verify_05_ui.sql` checks the
screen, design variation, template and setup-page relationships.

The [2016 ScreenMap implementation](https://github.com/linuxmce/linuxmce/blob/ad6fca0e0c6af2bb744ad32dca2798deb0a7db93/src/OrbiterGen/ScreenMap.cpp)
resolves the design objects by screen, UI, skin and template. Orbiter rendering also needs
an installation fixture and skin graphics. The SQL test covers the recovered relationships.

## Building the tools

The bootstrap uses Ubuntu 14.04 i386 and source commit
`ad6fca0e0c6af2bb744ad32dca2798deb0a7db93`. The source slice includes `src/pluto_main`,
`src/PlutoUtils`, `src/SerializeClass`, `src/DCE`, `src/MakeRelease`,
`src/MakeRelease_PrepFiles`, `src/VIPShared`, `src/Gen_Devices`, `src/db_wrapper`,
`src/mysql_wrapper`, `src/version.h`, `src/RA/RA_Config.h` and `src/sql2cpp`. The packaging
trial also uses `src/Setup_CaptureCards`.

Install the Trusty build packages `build-essential`, `libmysqlclient-dev`, `libx11-dev`,
`libxmu-dev`, `liblzo2-dev` and `libattr1-dev`. Packaging uses `debhelper`, `dh-make`
and `fakeroot`. Use the [Trusty release documentation](https://documentation.ubuntu.com/release-notes/14.04/)
for the base compiler and MySQL versions. The bootstrap follows the dependency order in the
[original build script](https://github.com/linuxmce/linuxmce/blob/ad6fca0e0c6af2bb744ad32dca2798deb0a7db93/src/Ubuntu_Helpers_NoHardcode/build-scripts/build-makerelease.sh).
The build runs as a regular user and uses the source tree's local libraries.

The source checkout on Windows needed an archive-only `core.protectNTFS=false` override
because the pinned tree includes a directory ending in a dot outside the selected source slice.
The archive was extracted on Linux. The initial APT call timed out during configuration, and
`dpkg --configure -a` finished the transaction. The first compile exposed the missing
`RA/RA_Config.h` header, which was added from the pinned commit.

On `lmce-build-1404`, `tools/bootstrap_05_make_release.sh` also required:
- `src/Orbiter/PlutoGraphic.h` from commit `ad6fca0e0c` (included by `DCE/DataGrid.h`),
- `PlutoUtils` and `DCE` built with `-f Makefile.bootstrap` to break the `libPlutoUtils.so` / `libDCECommon.so` cycle, followed by relinking `libPlutoUtils.so` against `libDCECommon.so` before linking `sql2cpp`.

All three binaries (`MakeRelease`, `MakeRelease_PrepFiles`, `sql2cpp`) compiled and linked with
no missing libraries.

## Smoke test and cross-references

- Both `tools/verify_05_ui.sql` (9 UI integrity checks) and `tools/verify_04b.sql` (11 template/package relationship checks + 6 Trusty package checks) returned 0 broken links on `lmce_2016_step5_candidate`.
- `tools/smoke_05_make_release.sh` (using `readlink -f` on Trusty) ran `MakeRelease` against `lmce_2016_step5_candidate` via a read-only `lmcereader@localhost` account:
  - Selection check (`-c -k 133,134,154,801,888,927`): selected all 6 packages (`PK_Package_Source` 4503, 4505, 4461, 4606, 4781, 4871) without committing DB changes.
  - Package build (`-k 580`): `dpkg-buildpackage returned 0`, producing `pluto-capture-card-scripts_2.0.0.0_i386.deb` (SHA256 `1a30a56baa5745b807b397fe5b43cb854c4ee0a681fead7453645a0291eac698`) with all 13 scripts matching `src/Setup_CaptureCards/*.sh` byte-for-byte.
- Recovered wiki cross-reference: [Building LinuxMCE 1204](https://archives.nedragaardkeep.quest/linuxmce/wiki/p/Building_LinuxMCE_1204.html) (`build-makerelease.sh` -> `import-databases.sh` -> `build-maindebs.sh`).
