# sqlCVS gap report: 10.04 seed vs the 2016 (14.04 build) schema

Status: measured 2026-12-08 on the build VM LMCE-build-1404. Steps 1 (schema), 2 (release
rows) and 3 (trusty package sources) are done: see "Applied" below. The rest of this file is the to-do list for the delta SQL in this folder.

## How it was measured

- **Seed:** `main_sqlcvs_utf8` on the build VM, a straight import of `pluto_main` from the 10.04
  core's 2026-12-07 baseline dump (MySQL 5.1.73 to 5.5.62). See Revival Log item 52.
- **2016 reference:** all 235 `src/pluto_main/Define_*.h` headers at linuxmce/linuxmce commit
  `ad6fca0e0c` (2016-02-13, the closest public commit to the 14.04 build `2.0.0.47.201602141633`).
  sql2cpp writes these headers from the master sqlCVS database. They give:
  - every table and its column names (`"Table.Column"` strings), in `columns-2016.tsv` (2,517 rows);
  - the named ID constants (`#define DEVICETEMPLATE_..._CONST 2256`), in `defines-2016.tsv`
    (10,040 rows).
- **Comparison:** both files loaded into MySQL (scratch database `gapwork` on the build VM) and
  joined against `information_schema` and each table's `PK_<Table>`.
- **Limits:**
  - Only rows that have a named constant appear in the headers, so this finds missing **IDs**, not
    every missing row. Link tables (e.g. `DeviceTemplate_DeviceData`, `Package_Source_Compat`) carry
    no constants and need a separate pass.
  - Column types and defaults are not in the headers. Take them from `Table_*.cpp` or from usage.

## Results

### Tables

- In 2016 but not in the seed: **`Package_Version`** (`FK_Package`, `FK_Version`, `Comments`, plus
  the six `psc_*` columns).
- In the seed but not in 2016: none.

### Columns missing from existing tables (13)

| Table | Missing columns |
|---|---|
| `Firewall` | `Bantime`, `Description`, `Disabled`, `ExtIF`, `IntIF`, `Matchname`, `Offline`, `Place`, `RPolicy` |
| `InstallWizard_Distro` | `FK_DeviceTemplate_Required` |
| `Users` | `Connect_to`, `Use_VPN`, `VPN_Ip` |

The seed has no columns the 2016 headers lack.

### Named IDs missing from the seed: 631 rows in 22 tables

| Table | Missing | Notes |
|---|---|---|
| DesignObj | 228 | Orbiter screens and objects (UI) |
| Text | 126 | UI strings |
| DeviceTemplate | 100 | 1708, 1905, 1906 and 2240-2344: Hue, ChromeCast, AirPlay, CEC adaptor/remotes, qOrbiter/qMD, Raspberry Pi qMD, OMX/VLC players, Weather, CUPS, JSON plugin, ISY994i, SmartThings, Webfilter/Proxy, Media Identifier ... |
| Command | 34 | |
| Variable | 29 | |
| Button | 28 | |
| DeviceData | 15 | |
| Event | 13 | |
| Screen | 11 | |
| MediaType | 10 | |
| RepositorySource | 7 | 24 Ubuntu Mirrors, 25 Ubuntu LinuxMCE Addons, 26 VideoLAN, 27 Slimdevices, 28 Local debcache, 29 Ubuntu Security, 30 yavdr PPA |
| DeviceCategory | 7 | |
| CommandParameter | 6 | |
| Size | 4 | |
| Distro | 4 | 20 Ubuntu Precise, 21 Ubuntu Trusty, 22 Raspbian Jessie, 23 Ubuntu Xenial |
| Criteria | 3 | 2 Watching Media, 3 Stop Watching, 4 event |
| Template | 1 | 43 Weather Scenarios |
| PnpProtocol | 1 | 6 Interactor |
| OperatingSystem | 1 | 4 Ubuntu Linux |
| EventParameter | 1 | 76 Language |
| Directory | 1 | 11 xml |
| DataGrid | 1 | 105 Swap Disks |

Full list: `missing-ids.tsv` (table, ID, constant name).

### Not measurable from the headers

- `Version`: the headers hold no IDs. The seed's newest row is PK 57, `2.0.0.44`. Add `2.0.0.47`.
- `Package` and `Package_Source` / `Package_Source_Compat`: no constants. Trusty rows come from the
  recovered 14.04 index (`dvd-1404-20160215/lmce-1404-linuxmce-index.tsv`) and
  `conf-files/trusty-i386/`.
- `myth_sqlcvs` and `lmce_game`: empty placeholders on the build VM (see SQLCVS-SUBSTITUTE.md).

## What this means for the first build

Most of the 631 rows are UI and device templates for features that came after 2013. The core build
needs far fewer. In priority order:

1. **Schema first:** `Package_Version` and the 13 columns. sql2cpp and the code that uses
   `Firewall`, `Users` and `InstallWizard_Distro` will expect them. Types come from the 2016
   `Table_*.cpp` files.
2. **Distro, OperatingSystem, RepositorySource, Version:** needed for MakeRelease to select trusty
   packages.
3. **Package rows for trusty:** Package_Source_Compat for distro 21, from the Lucid (18) rows
   checked against the recovered index.
4. **DeviceTemplate / Command / Event / DeviceData / CommandParameter / DeviceCategory** rows that
   core and MD code references: generated headers must match for the code to compile and behave.
   Row details (descriptions, links) come from the code and the recovered wiki.
5. **UI (DesignObj, Text, Button, Screen, Variable, Size):** needed for Orbiter generation; can be
   added after the first package build if the build does not need them.

## Applied

| Script | What | Applied | Result |
|---|---|---|---|
| `01-schema.sql` | `Package_Version`; the 13 columns; `Firewall.SourcePort`/`DestinationPort` to varchar; 22 widened columns (21 `Define`, `Version.VersionName`) | 2026-12-08, build VM, snapshots `pre-sqlcvs-delta-01-schema` / `sqlcvs-delta-01-schema` (Revival Log 54) | 0 errors; layout equals 2016 (2,517 columns, 0 diffs); build-style `mysqldump` OK |
| `02-release-rows.sql` | OperatingSystem 4; Distro 20-23; RepositorySource 24-30; RepositorySource_URL for 24, 25, 27, 28, 29 | 2026-12-08, snapshots `pre-sqlcvs-delta-02-release-rows` / `sqlcvs-delta-02-release-rows` (Revival Log 56) | 0 errors; no Distro/OperatingSystem/RepositorySource ID from 2016 still missing; `mysqldump` OK |
| `03-package-sources.sql` | 252 LinuxMCE `Package_Source` rows copied 21 to 25; 30 source-24 rows for third-party packages renamed in trusty; 565 `Package_Source_Compat` rows for OS 1 / distro 21; 6 `Package_Compat` rows for distro 21 | 2026-12-08, snapshots `pre-sqlcvs-delta-03-package-sources` / `sqlcvs-delta-03-package-sources` | Applied with exit 0; 0 orphan compat rows; 0 duplicate `psc_id`; 252 LinuxMCE packages pass MakeRelease's source + compat checks for trusty; every third-party trusty name is in the Ubuntu 14.04 archive, is provided by a package in it, or is in the 2016 LinuxMCE repo; dump exit 0 |

### What the 2016 build scripts showed (for step 3)

From `src/Ubuntu_Helpers_NoHardcode/build-scripts/` at `ad6fca0e0c`:

- `build-maindebs.sh` runs MakeRelease for trusty with **`-o 21 -r 25`** (Distro Trusty, RepositorySource
  25 "Ubuntu LinuxMCE Addons"); precise used 20/25, lucid 18/21. It renames **Version row 1** to
  `2.0.0.47.<yymmdd><rev>`, so no new Version row is needed (row 1 exists in the seed).
- `import-databases.sh` runs `DELETE FROM Package_Version`, which needs the table from step 1.
- `MakeRelease.cpp` resolves dependencies under sources 20, 21, 1, 5, 24, 29, 25, 27.

So step 3 is: every LinuxMCE package built for trusty needs a `Package_Source` row under source 25
(the seed has 314 rows under 21, the lucid equivalent) and `Package_Source_Compat` rows for distro 21
(the seed has 634 for lucid, 18). Third-party dependencies need sources and compat rows for trusty
package names, which come from the recovered 14.04 index and the 14.04 archive.


### Step 3: trusty package sources (`03-package-sources.sql`)

Generated by `tools/gen_step3.py` from the files in `inputs-03/`, so it can be rebuilt and
reviewed rather than hand-edited. Rules, all from 2016 `MakeRelease.cpp` and the recovered index:

- **LinuxMCE packages (A):** every source-21 row with Lucid or NULL-distro compat is copied to source
  25, keeping `Repository`, `Version`, `Parms`, `Replaces`, `Conflicts` and `Provides`, **only if** the
  binary is in the 2016 trusty index (`inputs-03/lmce-1404-linuxmce-index.tsv`) or it is the source
  package of an included binary. 252 copied. One rename from the index: `mce-diskless-tools` to
  `lmce-diskless-tools`.
- **37 LinuxMCE packages not shipped for trusty in 2016** get no trusty rows (Hulu, SDLMess, Monster
  skins and database, ATI drivers, VideoLAN client/server/plugin, vloopback, pwc and firewire camera
  drivers, av7110, `pluto-zwave-lighting`, `pluto-mythtv-includes`, `asterisk-perl` and their source
  packages). See `03-package-sources-review.tsv` (`mce_skipped`).
- **SVN rows (B):** the 20 source-8 rows with Lucid compat for included packages get distro-21 compat
  (MakeRelease looks these up when it builds from source).
- **Third-party (C):** MakeRelease writes `Depends:` from any type-1 source row with compat for the
  distro, so these need compat rows, not source-25 rows.
  - 263 names exist in trusty unchanged (checked with `apt-cache madison` on 14.04, all components
    and pockets) or are in the 2016 LinuxMCE repo (`ffmpeg`, `hal`, `ruby1.8`, `ola`, `eibd-server`,
    `logitechmediaserver`, `mce-launcher`, `mtx-pluto`, `id-my-disc`, `pluto-ra`, `libhal-dev`), or are
    virtual names a trusty package provides (`cdrecord`, `dhcp3-server`, `libcdparanoia0-dev`,
    `libcurl3-dev`, `x-window-system-core`). They get compat on the existing row.
  - 30 renamed in trusty get a new source-24 (Ubuntu Mirrors) row with the trusty name, e.g.
    `libavcodec52` to `libavcodec54`, `libmysqlclient16` to `libmysqlclient18`, `libtiff4` to
    `libtiff5`, `smbfs` to `cifs-utils`, `libmyth-0.23-0` to `libmyth-0.27-0`, `bcusdk` to
    `eibd-server`. Full list in the review file (`tp_renamed`).
  - **27 have no trusty equivalent** and get no trusty rows (review list, `tp_no_equivalent`): Qt3
    (`libqt3-*`, `qt3-dev-tools`), GTK 1.2, libhid, `defoma`, `xdialog`, `xfce4-mcs-manager`, `frox`,
    `lshwd`, `libxtrap-dev`, `xlibs-static-dev`, `v4l2-firmware`/`v4l2-modules`, `lmcevdr`,
    `vdr-plugin-vompserver`, `asterisk-sounds-extra`, `libft-perl`, `php-image-graph`,
    `libtcltk-ruby1.8`, `liblinphone1-lmce-dev`. If a trusty build fails on a missing dependency
    that one of these used to satisfy, the fix goes in a later delta, not by hand.
- **Package_Compat (D):** the 6 distro-18 rows whose package now has trusty sources are mirrored to 21.

**Lesson:** `apt-cache show` also succeeds for virtual and leftover names. The first apply used it and
put compat on 12 names with no trusty package. It was caught by checking the sample `Depends:` for
`pluto-dcerouter`, backed out exactly (all new rows have IDs above the pre-step-3 maximums
4071 / 5156 / 1133) and re-applied after switching to `apt-cache madison`.

**Not covered here (later steps):** about 80 `lmce-*` packages in the 2016 index (qOrbiter, CEC
adaptor, Hue, AirPlay, Weather, OMX/VLC players and others) have no `Package` row in the seed at
all. They arrive with their DeviceTemplates in step 4.

### Column types and order (second pass, 2026-12-08)

The headers give names only, so all 235 generated `Table_*.cpp` files at `ad6fca0e0c` were also
parsed (`tools/cpp_layout.py`, result `layout-2016.tsv`: position, C type, max length, default,
NULL). This matters because the generated code reads `select * from <Table>` by **position**
(`row[N]`), so a column in the wrong place silently shifts every later field.
`tools/compare_layout.py` found, beyond the names above:

- `Firewall.SourcePort` int to varchar(10) NULL, `Firewall.DestinationPort` int to varchar(25)
  (port lists and ranges);
- 22 text columns widened: `Define` in 21 tables (it becomes the `*_CONST` names, which grew
  longer) and `Version.VersionName` 22 to 40;
- no ordering differences among existing columns.

To re-check any database: dump `information_schema.columns` for it as
`table, position-1, column, data_type, max_length, default, nullable` (tab-separated) and run
`python tools/compare_layout.py layout-2016.tsv that.tsv`. No output means the layout matches.

## Reproduce

On the build VM, as root:

```sh
mysql --local-infile=1 -e "CREATE DATABASE IF NOT EXISTS gapwork;
 CREATE TABLE gapwork.d2016 (tbl varchar(64), name varchar(255), id int, PRIMARY KEY(tbl,id,name));
 LOAD DATA LOCAL INFILE 'defines-2016.tsv' INTO TABLE gapwork.d2016;
 CREATE TABLE gapwork.c2016 (tbl varchar(64), col varchar(64), PRIMARY KEY(tbl,col));
 LOAD DATA LOCAL INFILE 'columns-2016.tsv' INTO TABLE gapwork.c2016;"
# missing IDs for one table T:
mysql -N -e "select d.id,d.name from gapwork.d2016 d left join main_sqlcvs_utf8.T m
 on m.PK_T=d.id where d.tbl='T' and m.PK_T is null"
```

Rebuilding the TSVs from the headers: for each `Define_<T>.h`, `#define NAME <number>` lines give
`defines-2016.tsv`, and `"<T>.<Column>"` strings give `columns-2016.tsv`.
