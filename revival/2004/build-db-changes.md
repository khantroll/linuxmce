# `PK_Distro=25` (Ubuntu Focal) Build Database Changes

These database updates were applied to both `main_sqlcvs_utf8` and `pluto_main_build` on `LMCE-build-2004` and are not tracked directly in git.

## 1. Distro Registration & Compatibility Cloning

- Inserted `Distro` row `PK_Distro=25` (`Description='Ubuntu Focal'`, `FK_OperatingSystem=1`, `Installer='ConfirmDependencies_Debian.sh'`, `Confirmed=1`, `InstallerURL='installUbuntu.php'`).
- Cloned `Package_Compat` (103 rows) and `Package_Source_Compat` (581 rows) from `PK_Distro=24` (Ubuntu Bionic) to `PK_Distro=25`.

## 2. Ubuntu 20.04 (`focal`) Package Name Mappings (`Package_Source`)

Updated `Package_Source` / `Package_Source_Compat` for `FK_Distro=25` to point to Ubuntu 20.04 package names:

| `PK_Package_Source` | `FK_Package` | Focal Package Name | Repository |
|---:|---:|---|---|
| 4931 | 224 | `libapache2-mod-php7.4` | `20dev_ubuntu main` |
| 4932 | 231 | `php7.4-curl` | `20dev_ubuntu main` |
| 4933 | 265 | `php7.4-gd` | `20dev_ubuntu main` |
| 4934 | 232 | `php7.4-mysql` | `20dev_ubuntu main` |
| 4935 | 3 | `libmysqlclient21` | `20dev_ubuntu main` |
| 4936 | 933 | `libgsoap-2.8.91` | `20dev_ubuntu universe` |
| 4937 | 501 | `libdvdread7` | `20dev_ubuntu universe` |
| 4938 | 734 | `libexiv2-27` | `20dev_ubuntu main` |
| 4939 | 815 | `libowcapi-3.2-3` | `20dev_ubuntu universe` |
| 4940 | 41 | `libpng16-16` | `20dev_ubuntu main` |
| 4941 | 42 | `libpng-dev` | `20dev_ubuntu main` |
| 4942 | 166 | `libssl1.1` | `20dev_ubuntu main` |
| 4943 | 164 | `libstdc++-9-dev` | `20dev_ubuntu main` |
| 4944 | 541 | `libwxgtk3.0-gtk3-0v5` | `20dev_ubuntu universe` |
| 4945 | 835 | `vlc-bin` | `20dev_ubuntu universe` |

## 3. Clean-Install Dependency Cleanup

- Removed obsolete `libqjson0` dependency rows for `lmce-autotagger` (`FK_Package` 780/781) and `lmce-hue-controller` (`FK_Package` 862/863) after porting both components to Qt5 `QJsonDocument`.
- Kept `psc_dce_tables.last_psc_id` high-water marks in sync with inserted `Package_Source` / `Package_Compat` rows.
