# `PK_Distro=27` (Ubuntu Noble) Build Database Changes

Applied on `LMCE-build-2404`; not tracked directly in git.

## 1. Distro registration

- `Distro` row `PK_Distro=27` (`Ubuntu Noble`) cloned from 26 in `pluto_main_build`, `main_sqlcvs_ubuntu`, `pluto_main` and `main_sqlcvs_utf8`.
- Cloned `Package_Compat` (103 rows) and `Package_Source_Compat` (581 rows) from `PK_Distro=26` (Ubuntu Jammy).

## 2. Missing sqlCVS ids

- The cloned distro 27 rows had no `psc_id`: `Package_Compat` 103 rows, `Package_Source_Compat` 581 rows; `Package_Directory_File` rows 2365/2366 (distro 25) also had none. sqlCVS dump of package 211 failed with "Missing psc_id".
- Assigned next free ids in all four databases: `Package_Compat` 1799-1901, `Package_Directory_File` 2188-2189, `Package_Source_Compat` 9231-9811; `psc_dce_tables.last_psc_id` updated.

## 3. Noble package names (`Package_Source`, `pluto_main_build`)

| `PK_Package_Source` | `FK_Package` | Noble package | Distro 27 compat row |
|---:|---:|---|---:|
| 4955 | 224 | `libapache2-mod-php8.3` | 10499 |
| 4956 | 231 | `php8.3-curl` | 10500 |
| 4957 | 265 | `php8.3-gd` | 10501 |
| 4958 | 232 | `php8.3-mysql` | 10503 |
| 4959 | 437 | `libsqlite3-0` (was `libsqlite0`) | 10465 |

`psc_id` 4817-4821. `pluto-website-admin` and `pluto-asterisk` rebuilt afterwards.

## 4. Noble dependency names for ConfirmDependencies (2026-12-30)

The clean Core logged `01 Error processing package` for NetCat, Apache PHP module, PHP CURL, PHP MySQL, PHP GD, ALSA libraries, libflacX and libsqlite0. The installed `pluto_main` still mapped distro 27 to the jammy names, and netcat, libasound2 and libflac8 have no installable noble package under those names. The php8.3 and libsqlite3-0 rows from section 3 existed only in `pluto_main_build`.

Applied to `pluto_main_build`, `main_sqlcvs_ubuntu`, `pluto_main` and `main_sqlcvs_utf8` on `LMCE-build-2404`, and to `pluto_main` on `LMCE-clean-2404`. Database rows are not tracked in git.

New `Package_Source` rows:

| `PK_Package_Source` | `FK_Package` | Noble package | `psc_id` |
|---:|---:|---|---:|
| 4960 | 235 | `netcat-openbsd` | 4822 |
| 4961 | 12 | `libasound2t64` | 4823 |
| 4962 | 412 | `libflac12t64` | 4824 |

Rows 4955-4959 (section 3) were copied into the three databases that lacked them, with their existing `psc_id` 4817-4821.

Distro 27 `Package_Source_Compat` rows repointed:

| `PK_Package_Source_Compat` | `FK_Package_Source` now | Package |
|---:|---:|---|
| 10018 | 4961 | `libasound2t64` |
| 10107 | 4960 | `netcat-openbsd` |
| 10444 | 4962 | `libflac12t64` |
| 10465 | 4959 | `libsqlite3-0` |
| 10499 | 4955 | `libapache2-mod-php8.3` |
| 10500 | 4956 | `php8.3-curl` |
| 10501 | 4957 | `php8.3-gd` |
| 10503 | 4958 | `php8.3-mysql` |

`psc_dce_tables.last_psc_id` for `Package_Source` set to 4824 where it was lower. Backups: `/tmp/sys42/<db>-pre-noble-deps-20261230.sql` on the build VM and `/tmp/sys42/clean-pluto_main-pre-noble-deps-20261230.sql` on the clean VM.

## 5. MD ConfirmDependencies still requested Lucid package names (2026-12-31)

Rows 4961 (libasound2t64, package 12) and the distro 27 compat row 10018 were already present. Package 15 (SDL ALSA support) on distro 27 already points at libsdl1.2debian (compat row 10126). No new Package_Source row was required.

Device 19 was recorded as PK_Distro 18 (Ubuntu Lucid), and device 1's distro device data is also 18 even though /etc/pluto.conf has PK_Distro = 27. Diskless_Setup.sh generated activation.sh with ConfirmDependencies -o 18, which baked in libasound2 and libsdl1.2debian-all.

Diskless_Setup.sh now uses the Core PK_Distro from /etc/pluto.conf when the MD distro differs, and updates the MD device data. Regenerated activation for device 19 with distro 27 requests libasound2t64 and libsdl1.2debian.


## 6. Remaining MD dependency names (2026-12-31)

Applied to pluto_main on the 24.04 Core. Database rows are not tracked in git. Backup of the tables after the change: /tmp/pluto_main-after-md-deps-20261231.sql on the Core.

| PK_Package_Source | FK_Package | Noble package | Distro 27 compat row |
|---:|---:|---|---:|
| 4963 | 41 | libpng16-16t64 (was libpng16-16, which has no noble candidate; t64 provides libpng16-16) | 10120 |
| 4964 | 348 | liblinphone11t64 (was liblinphone5; MD SimplePhone needs liblinphone.so.11) | 10085 |
| 4965 | 873 | libcec6 (was libcec4) | 10498 |

Package 15, SDL ALSA support, already maps distro 27 to libsdl1.2debian (compat row 10126). libsdl1.2debian-all is not requested when ConfirmDependencies uses distro 27.

ConfirmDependencies -o 27 -f -d 19 install on the MD now requests libpng16-16t64, liblinphone11t64, libcec6, and libsdl1.2debian. Those packages are already installed on the MD.

## 7. MD mythtv account and ypbind (2026-12-31)

No database rows changed.

mythtv-common failed on the MD with chown invalid user UNKNOWN:mythtv. The postinst copies the owner of /etc/mythtv/config.xml with stat -c %U:%G and chowns to that name. The Core file is owned by mythtv uid 122. The diskless image created mythtv as uid 112, and uid 122 had no passwd entry, so %U was UNKNOWN. mythtv-fix already tries to align the MD mythtv uid with the Core, but it runs during diskless setup, before mythtv-common creates the user.

Separately, pluto-mythtv-player postinst addRootUser rewrote the mythtv group line to the end of /etc/group, after +:::. With group: compat, local entries after that marker are ignored, so gid 122 had no name. The Core NIS maps do not contain the mythtv user or the mythtv group, so ypbind cannot supply that name.

On the running MD, mythtv is now uid 122 gid 122, local files previously owned by uid 112 were chowned to 122:122, and the mythtv group line is immediately before +:::. getent group mythtv returns mythtv:x:122:root, /home/mythtv shows mythtv:mythtv, and rerunning the mythtv-common postinst exits 0. Source change: addRootUser inserts the mythtv group before the compat marker.

ypbind: the MD is a NIS client (NISCLIENT=true, nsswitch compat, + entries). ypbind was disabled, and pluto_sysadmin-test did not resolve. After enabling and starting ypbind, getent passwd pluto_sysadmin-test returns the NIS account. Orbiter itself started without ypbind, but shared pluto users need it. files.d/nis-client now enables ypbind.service in the diskless image.
