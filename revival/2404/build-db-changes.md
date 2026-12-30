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
