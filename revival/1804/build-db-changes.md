# Build database changes for bionic (not in git)

`MakeRelease` reads package dependencies from the local `sqlCVS` databases (`main_sqlcvs_utf8` and `main_sqlcvs_ubuntu`) on `LMCE-build-1804`. For the Ubuntu 18.04 (`bionic`, `i386`) build, Distro 24 (`Ubuntu Bionic`) was added based on Distro 23 (`Ubuntu Xenial`):

- Added `Distro` row `PK_Distro=24` (`Ubuntu Bionic`).
- Cloned and updated bionic rows in `Package_Source`, `Package_Source_Compat`, and `Package_Compat` for `FK_Distro=24`:
  - `Package_Source`: 4,108 total rows.
  - `Package_Source_Compat`: 7,234 total rows, with **583 rows** for `FK_Distro=24` (matching `FK_Distro=23`'s 583 rows).
  - `Package_Compat`: 105 bionic rows.
  - Assigned `psc_id` values above the existing maximum and updated `psc_dce_tables.last_psc_id` so `sqlCVS` dumps succeed during `build-maindebs.sh`.
- Pre-change backup on `LMCE-build-1804`: `/var/lmce-build/backup/pre-bionic-db-20261224.sql.gz` (20 MB).

## Follow-up `PK_Distro=24` DB updates identified by clean-room install

The `LMCE-clean-1804` clean-room test identified these bionic package-dependency updates to apply to `Package_Source` / `Package_Source_Compat` (`FK_Distro=24`) before the next rebuild:

- `iproute` -> `iproute2`
- `heirloom-mailx` -> `s-nail`
- Add `libdbi-perl` and `libdbd-mysql-perl` to `pluto-system-database` runtime dependencies.

These database changes are not tracked in git; reproduce them by exporting `main_sqlcvs_utf8` / `main_sqlcvs_ubuntu` from `LMCE-build-1804` or reapplying the `PK_Distro=24` updates.
