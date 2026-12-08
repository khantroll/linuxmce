# Replacing schema.linuxmce.org (sqlCVS) for the 14.04 build

Status: research finding, 2026-12-08. Nothing built yet.

## The question

The 14.04 build (`src/Ubuntu_Helpers_NoHardcode/build-scripts/import-databases.sh`) runs
`mysqldump` against `$sqlcvs_host` (`schema.linuxmce.org` in builder.conf) for six databases:
`main_sqlcvs_utf8`, `myth_sqlcvs`, `pluto_media`, `pluto_security`, `pluto_telecom`, `lmce_game`.
The host answers 403 and there is no active community to ask for a dump. Can another
Plutohome/LinuxMCE sqlCVS server be used instead?

## Answer

No other public sqlCVS server exists, and we do not need one.

- The original Plutohome server (sqlcvs.plutohome.com) has been gone since about 2008. Its
  data would be older than what we already hold. The Wayback Machine was partly offline during
  the 2026-12-08 check; no captures of it or of LinuxMCE database packages turned up.
- "sqlCVS" is a MySQL database plus the `sqlCVS` tool that versions it. The build only needs
  a MySQL server it can `mysqldump`. We can run that ourselves on the build VM, set
  `sqlcvs_host=localhost` in `/etc/lmce-build/builder.custom.conf` and seed it from what we have.

## What we already have (verified on the 10.04 core, read-only)

| Source | Contents | Use |
|---|---|---|
| `/usr/pluto/database/*.sqlcvs` (packages pluto-system/local/media/security/telecom-database) | sqlCVS repository dumps: constants, dce (9.5 MB), designer (12 MB), document, ir, website (2013-01-30) and local, media, security, telecom (2012-08-13), plus city.dump | The same format the build's database packages ship. Import with the `sqlCVS` tool (options `create`, `dump`, `import`) into a fresh `main_sqlcvs_utf8`. Backed up as usr-pluto-database-1004.tar.gz (Drive, sha256 923a2441...88a2). |
| `pluto_main` on the core | 234 tables, 1,129 `psc_*` tracking columns, the `psc_<repo>_*` repository tables (schema versions: constants 4, dce 46, designer 39, document 1, ir 4, local 52, website 2), Package 727 rows, Package_Source 3,491, Package_Source_Compat 4,460, Distro up to 19 (Raspbian Wheezy), Version up to 2.0.0.44 | A full client copy of main_sqlcvs as of 2013, plus this house's own devices (strip those before use). |
| `pluto_media`, `pluto_security`, `pluto_telecom` on the core | 43 / 11 / 19 tables with psc columns | Direct seeds for the three same-named build databases. |
| Repo at commit ad6fca0e0c: `src/pluto_main/` (750 files), `src/pluto_media`, `src/pluto_security`, `src/pluto_telecom`, `src/lmce_game` | sql2cpp-generated `Table_*.cpp/h` and `Define_*.h`, generated from the master database at the time | The 2016 table and column layout, and the 2016 ID constants, e.g. `Define_Distro.h`: 20 Ubuntu Precise, 21 Ubuntu Trusty, 22 Raspbian Jessie, 23 Ubuntu Xenial. |
| `src/sqlCVS/` in the repo, and `/usr/pluto/bin/sqlCVS` on the core | The sqlCVS tool (create / listen / dump / import / list-repositories ...) | Builds and manages the substitute. |
| Recovered 14.04 index (`dvd-1404-20160215/lmce-1404-linuxmce-index.tsv`) | Every LinuxMCE package name and version on the 14.04 DVD | Tells us which Package rows must exist for trusty. |

## The gap (2013 -> 2016)

What the 10.04 data lacks, and where to get it:

1. Distro rows 20-23 (exact IDs and names from `Define_Distro.h`).
2. `Package_Source_Compat` rows for Distro 21 (trusty). Start by copying the Lucid (18) rows and
   adjusting against the recovered index and `conf-files/trusty-i386/` package lists.
3. Version row for 2.0.0.47.
4. Device templates, commands, events and parameters added 2013-2016: diff the 10.04 tables
   against `Define_*.h` at ad6fca0e0c to list missing IDs. Names come from the defines; details
   (parameters, packages) from the code that uses them. Only what core + MD + MythTV needs, at first.
5. Table/column changes: compare the 10.04 schema with the 2016 `Table_*.cpp` field lists; add
   missing columns.
6. `myth_sqlcvs`: not on the 10.04 core (only `pluto_myth`, 1 table). Check MakeRelease and the
   MythTV plugin sources for what it must contain; may be close to empty.
7. `lmce_game`: lmce-game-db is installed on 10.04 but holds no database. Rebuild from
   `src/lmce_game` table classes; the game feature is not in the first-pass scope.

## Plan

1. On the build VM, install MySQL, import the core's `pluto_main` (from the 2026-12-07 baseline
   dump on Drive) as `main_sqlcvs_utf8`, remove this house's device rows, and import
   pluto_media/security/telecom.
2. Script the gap fixes above as SQL (kept in this repo, `upgrade/sqlcvs-delta/`).
3. Point `sqlcvs_host` at localhost and run `import-databases.sh`.
4. Success test: `build-makerelease.sh` and `build-maindebs.sh` produce the core + MD packages
   named in the recovered index.

Effort: still the largest single item in the 14.04 build, but bounded. It is a diff-and-fill
job against data we hold, not a reconstruction from nothing.

## Note on running sqlCVS without arguments

On 2026-12-08, `/usr/pluto/bin/sqlCVS` with no arguments was run on the 10.04 core to read its
help. It printed "Updating repository ... schema version from: N" for every repository, then
waited at an interactive menu (the call timed out). Verified after: no sqlCVS process left, all
repository schema versions unchanged, newest pluto_main table update time still 2013-02-23.
Always pass an explicit command (`sqlCVS -?` for help) and never run it against the frozen
reference again.
