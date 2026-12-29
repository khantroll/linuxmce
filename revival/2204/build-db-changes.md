# `PK_Distro=26` (Ubuntu Jammy) Build Database Changes

Applied to both `main_sqlcvs_ubuntu` and `pluto_main_build` on `LMCE-build-2204`; not tracked directly in git.

## 1. Distro registration

- `Distro` row `PK_Distro=26` (`Ubuntu Jammy`).
- Cloned `Package_Compat` (103 rows) and `Package_Source_Compat` (581 rows) from `PK_Distro=25` (Ubuntu Focal).

## 2. Jammy package names (`Package_Source`)

| `PK_Package_Source` | `FK_Package` | Jammy package |
|---:|---:|---|
| 4946 | 224 | `libapache2-mod-php8.1` |
| 4947 | 231 | `php8.1-curl` |
| 4948 | 265 | `php8.1-gd` |
| 4949 | 232 | `php8.1-mysql` |
| 4950 | 933 | `libgsoap-2.8.117` |
| 4951 | 501 | `libdvdread8` |
| 4952 | 815 | `libowcapi-3.2-4` |
| 4953 | 166 | `libssl3` |
| 4954 | 164 | `libstdc++-11-dev` |

## 3. `Package_Directory_File`

- Qt build commands use `QT_SELECT=5` (rows 1961 and 2179, previously `QT_SELECT=4`).
- Added jammy (`FK_Distro=26`) rows for the Z-Wave package: 2367 (`ZWave`, directory 911, `psc_id` 2190) and 2368 (`mkr_*.sh`, directory 855, `psc_id` 2191).
- Rows 2365/2366 (focal Z-Wave rows) given `psc_id` 2188/2189 so sqlCVS exports them.
- `psc_*` high-water marks kept in sync with the inserted rows.
