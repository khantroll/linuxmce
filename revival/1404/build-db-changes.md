# Build database changes (not files in git)

MakeRelease reads its package definitions from MySQL (`pluto_main_build`, built by `import-databases.sh` from the local sqlCVS databases) and dumps the `*.sqlcvs` data files with sqlCVS at build time. The upstream sqlCVS server (schema.linuxmce.org) is gone, so the build databases were reconstructed locally and then changed as below. None of these databases are in git; they exist only on the build VM.

## 1. Local sqlCVS substitute (items 48-60)

Seeded from database dumps of a working 10.04 core, then brought up to the 2016 schema in steps 1-5 (schema, release rows, Trusty package sources, dictionaries, recovered original 14.04 DVD catalogue, 2016 UI/designer overlay). Scripts, inputs and reports: branch `sys3-revival-1004`, folder `sys3-revival/upgrade/sqlcvs-delta/` and `sys3-revival/upgrade/SQLCVS-SUBSTITUTE.md`.

## 2. MythTV plugin data file (item 78)

`Package_Directory_File` row 1198 (Package_Directory 523, `pluto/database` <- `src/database`, package 134) changed from `File=myth.sqlcvs` with MakeCommand `sqlCVS $PLUTO_BUILD_CRED -r myth -D myth_sqlcvs_ubuntu dump` to `File=pluto_myth-Picture.sql` with an empty MakeCommand, in `pluto_main_build`, `main_sqlcvs_utf8` and `main_sqlcvs_ubuntu`. Goes with `build-patches/pluto_myth-reconstructed-schema.diff`.

## 3. House data removed (items 79-81, approved by Jeffrey 2026-12-10)

The seed still held the 10.04 house's own installation data, which made the sqlCVS integrity check fail and would have shipped that data in the public `local`/`media` packages.

- Deleted every row with `psc_id IS NULL` from the `psc_local_tables` tables in `main_sqlcvs_utf8`, `main_sqlcvs_ubuntu` and `pluto_main_build` (CachedScreens, CommandGroup and its link tables, Criteria/CriteriaParm/CriteriaParmNesting, Device and its link tables, EntertainArea, EventHandler, Image, Installation, Installation_Users, Orbiter, Room, Users, Firewall, Package_Device, Device_QuickStart, PnpQueue), and from the `psc_media_tables` tables in `pluto_media` (Attribute, File, File_Attribute, Picture and others). Row counts per table are in item 81.
- Loaded `src/lmce_game_update/lmce_game.sql` into the empty `lmce_game` database so `game.sqlcvs` can be dumped.
- Extended the sqlCVS skip lists on the dump MakeCommands: `DeviceTemplate:FK_Users_Maintainer,Package_Users:FK_Users` (system and local dumps) and `CoverArtScan:FK_File` (media dump). Upstream already used `sqlCVS -s` for other foreign keys.
- Result: all 17 sqlCVS dump MakeCommands rc=0; personal-data grep on local.sqlcvs: 0 hits; build run 11 succeeded (item 82).

## Reproducibility gap

A clean checkout of this branch does not contain the build databases. To rebuild without the build VM, the cleaned databases (`main_sqlcvs_utf8`, `main_sqlcvs_ubuntu`, `pluto_media`, `pluto_security`, `pluto_telecom`, `lmce_game`, `myth_sqlcvs`) would need to be exported from LMCE-build-1404 and stored somewhere private. The backups in `/var/lmce-build/backup/item81-*` on the build VM were taken **before** the house-data removal and must not be published.
