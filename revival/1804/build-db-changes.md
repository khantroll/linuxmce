# Build database changes for bionic (not in git)

`MakeRelease` reads package dependencies from the local `sqlCVS` databases (`main_sqlcvs_utf8` and `pluto_main_build`) on `LMCE-build-1804`. For the Ubuntu 18.04 (`bionic`, `i386`) build, Distro 24 (`Ubuntu Bionic`) was added based on Distro 23 (`Ubuntu Xenial`):

- Added `Distro` row `PK_Distro=24` (`Ubuntu Bionic`).
- Cloned and updated bionic rows in `Package_Source`, `Package_Source_Compat`, and `Package_Compat` for `FK_Distro=24`:
  - `Package_Source`: 4,108 initial rows -> **4,110 rows** after clean-install bionic renames.
  - `Package_Source_Compat`: 7,234 total rows, with **583 rows** for `FK_Distro=24` (matching `FK_Distro=23`'s 583 rows).
  - `Package_Compat`: 105 initial bionic rows + **2 rows** for `libdbi-perl` / `libdbd-mysql-perl`.
  - Assigned `psc_id` values above the existing maximum and updated `psc_dce_tables.last_psc_id` so `sqlCVS` dumps succeed during `build-maindebs.sh` and targeted `MakeRelease` runs.
- Pre-change backup on `LMCE-build-1804`: `/var/lmce-build/backup/pre-bionic-db-20261224.sql.gz` (20 MB).

## Applied `PK_Distro=24` clean-install DB updates (2026-12-24)

Applied to both `main_sqlcvs_utf8` and `pluto_main_build` on `LMCE-build-1804`:

```sql
-- 1. iproute (PK_Package=295) -> iproute2 for FK_Distro=24 (affects pluto-boot-scripts, pluto-qos)
INSERT IGNORE INTO Package_Source (PK_Package_Source, FK_Package, Name, FK_RepositorySource, Repository, psc_id, psc_frozen, psc_mod)
VALUES (4929, 295, 'iproute2', 24, '20dev_ubuntu main', 4791, 0, NOW());
UPDATE Package_Source_Compat SET FK_Package_Source = 4929, psc_mod = NOW()
WHERE FK_Package_Source = 4158 AND FK_Distro = 24;

-- 2. heirloom-mailx (PK_Package=885) -> s-nail for FK_Distro=24 (affects pluto-std-plugins, pluto-website-admin)
INSERT IGNORE INTO Package_Source (PK_Package_Source, FK_Package, Name, FK_RepositorySource, Repository, psc_id, psc_frozen, psc_mod)
VALUES (4930, 885, 's-nail', 24, '20dev_ubuntu universe', 4792, 0, NOW());
UPDATE Package_Source_Compat SET FK_Package_Source = 4930, psc_mod = NOW()
WHERE FK_Package_Source = 4778 AND FK_Distro = 24;

-- 3. Add missing Package_Compat rows for libdbi-perl (934) and libdbd-mysql-perl (935)
--    so MakeRelease emits them in pluto-system-database Depends
INSERT IGNORE INTO Package_Compat (PK_Package_Compat, FK_Package, FK_Distro, FK_OperatingSystem, psc_id, psc_frozen, psc_mod)
VALUES
  (1816, 934, NULL, 1, 1589, 0, NOW()),
  (1817, 935, NULL, 1, 1590, 0, NOW());
UPDATE Package_Source_Compat SET FK_OperatingSystem = NULL, psc_mod = NOW()
WHERE FK_Package_Source IN (4927, 4928) AND FK_Distro = 24;

-- 4. Keep sqlCVS high-water marks in sync
UPDATE psc_dce_tables SET last_psc_id = GREATEST(last_psc_id, 4792) WHERE Tablename = 'Package_Source';
UPDATE psc_dce_tables SET last_psc_id = GREATEST(last_psc_id, 1590) WHERE Tablename = 'Package_Compat';
```

These database changes are not tracked in git; reproduce them by exporting `main_sqlcvs_utf8` / `pluto_main_build` from `LMCE-build-1804` or reapplying the SQL above.
