# Building and installing LinuxMCE on Ubuntu 18.04 (bionic, i386)

## 1. Build host

- VM: `LMCE-build-1804` on Xenos (VirtualBox 7.2, `i386`, SSH forwarded to `127.0.0.1:2234`).
- OS: Ubuntu 18.04.6 LTS (`bionic`), kernel `4.15.0-213-generic` (`i686`).
- Toolchain and key system libraries:
  - GCC `7.5.0-3ubuntu1~18.04` (defaults to C++14)
  - OpenSSL `1.1.1-1ubuntu2.1~18.04.23`
  - MySQL `5.7.42-0ubuntu0.18.04.1` (`libmysqlclient-dev` 5.7.42)
  - PHP `7.2.24-0ubuntu0.18.04.17`
  - gSOAP `2.8.60-2build1`
  - `libcec-dev` `4.0.2+dfsg1-2ubuntu1.1`
  - Perl `5.26.1`

## 2. Source tree

- Path: `/var/lmce-build/svn/trunk`
- Branch: `revival-1804` (local commits `a10464babd` through the clean-install fix commit; not pushed to GitHub).
- Key source adjustments for bionic:
  - Bionic `PK_Distro=24` scaffolding and `bionic-i386/build-packages` (including `libcdparanoia-dev` and `libqt5opengl5-dev`).
  - C++14 compatibility under GCC 7.5: replaced explicit `std::make_pair<T1,T2>(...)` calls with `std::pair<T1,T2>(...)`, fixed implicit `bool` conversions (`VoiceMailMonitor`, `Proxy_Orbiter`, `Weather`, `qOrbiter`), and fixed flexible array member in `AirPlay_Streamer`.
  - Library API updates: `libpng16` (`<zlib.h>` + `-lpng`), `libcurl4` (removed `<curl/curlbuild.h>`), Tcl 8.6 (`-ltcl` / `-I/usr/include/tcl`), `libcec` 4.x API in `CEC_Adaptor`, and ONVIF stubs regenerated with gSOAP 2.8.60 in `Advanced_IP_Camera`.
  - Clean-install packaging fixes:
    - `src/database/mkr_postinst_mysql.sh`: restart `mysql` before creating/granting `'root'@'127.0.0.1'` so `/etc/mysql/conf.d/lmce.cnf` (`sql_mode=""`) is loaded first, and use `CREATE USER IF NOT EXISTS`.
    - `web/lmce-admin/mkr_postinst.sh`: `mkdir -p /usr/pluto/orbiter` before symlinking `/usr/pluto/orbiter/floorplans`.
    - `src/lmce-asterisk/root/usr/share/asterisk/sql/createdb.sql`: replace removed MySQL 5.6 `UPDATE mysql.user SET password=PASSWORD('lmce')` with MySQL 5.7-compatible `CREATE USER IF NOT EXISTS` / `ALTER USER` / `GRANT`.

## 3. Build databases

See `build-db-changes.md` for the `PK_Distro=24` (`Ubuntu Bionic`) rows and clean-install dependency updates applied to `main_sqlcvs_utf8` and `pluto_main_build` on `LMCE-build-1804`.

## 4. Build stages and APT repository (`/var/www-1804`)

1. Replacement packages (`/var/lmce-build/replacements-1804`): **76 `.deb`** packages built for bionic `i386` (including rebuilt `lmce-asterisk_0+0.3.5-1_i386.deb`).
2. Main packages (`build-maindebs.sh` / `MakeRelease` -> `/var/lmce-build/out-1804/tmp`): **162 `.deb`** packages compiled and packaged cleanly, with 6 targeted packages (`pluto-boot-scripts`, `pluto-qos`, `pluto-std-plugins`, `pluto-system-database`, `pluto-database-settings`, `pluto-website-admin`) rebuilt via `MakeRelease -k 116,211,220,234,294,407` after the DB and postinst fixes.
3. Static `Architecture: all` LinuxMCE asset packages (`/var/lmce-build/extras`, 787 MB total): staged 7 genuine upstream `Architecture: all` zero-dependency media/skin `.deb`s (`lmce-avwizard-sounds_2.0.0.47.9-lmce4~trusty1_all.deb`, `lmce-skins-basic/bluecrystal/slate/titanium/uita_2.0.0.47.9~lmce6~trusty1_all.deb`, `video-wizard-videos_2.0.0.47.9~lmce3~trusty1_all.deb`, copied read-only from `LMCE-build-1604:/var/lmce-build/replacements`).
4. Local APT repository (`create-repo.sh` -> `/var/www-1804`):
   - **245 `.deb` files** total (all verified valid).
   - **239 entries** in `/var/www-1804/Packages` and `Packages.gz` (6 xineliboutput packages have both `2yavdr2` and `2yavdr2~bionic1` `.deb` files; `Packages` indexes one per package name).
   - Verified zero remaining `iproute` or `heirloom-mailx` references in `/var/www-1804/Packages`.

## 5. Clean-room Core install verification (`LMCE-clean-1804`)

- VM: `LMCE-clean-1804` (`18be016a-22ad-46a7-897a-c5e57928022a`), fresh Ubuntu 18.04.6 LTS `i386` (`4.15.0-213-generic`), `eth0` NAT (SSH `127.0.0.1:2235`) + `eth1` internal network `lmce1804-clean-lan`.
- **Pass 1 (initial discovery, snapshot `post-clean-1804-test-20261224`):** Used temporary shim `lmce-1804-clean-test-shims` and identified the 5 clean-install packaging bugs above.
- **Pass 2 (zero-shim, zero-workaround retest, snapshot `post-clean-1804-retest-20261224`):**
  - Restored `LMCE-clean-1804` to `clean-ubuntu-1804-base-20261224`, copied refreshed `/var/www-1804` (245 `.deb`s) to `/srv/lmce1804`, configured `/etc/apt/sources.list.d/lmce-local.list`.
  - `apt-get update && apt-get install -s lmce-core`: exit `0`, **614 newly installed**, **0 broken dependencies**, **no shim packages**.
  - `DEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" install -y lmce-core`: **exit code `0`** in a single pass with zero manual interventions.
  - Verified post-install state:
    - `dpkg --audit`: **0 issues**.
    - Installed LinuxMCE packages: **60 genuine packages** (`14` `lmce*` + `45` `pluto*` + `1` `video-wizard-videos`, `0` shims).
    - Zero occurrences of `ERROR 1054`, `ERROR 1133`, `Can't locate DBI.pm`, or `floorplans` missing-dir errors in `/tmp/lmce-1804-retest.log`.
    - MySQL 5.7.42 (`sql_mode=""`): `pluto_main` (234 tables; 2,272 DeviceTemplates, 848 Packages), `pluto_media` (43), `pluto_security` (11), `pluto_telecom` (19), `asterisk` (13, `asteriskuser@localhost` via `mysql_native_password`).
    - Apache 2.4.29 + PHP 7.2.24: `http://127.0.0.1/lmce-admin/` and `index.php?section=userHome` returned `HTTP/1.1 200 OK`, zero PHP fatal/parse errors.
    - Active services: `mysql`, `apache2`, `bind9`, `asterisk`; `/usr/pluto/bin/DCERouter` `ldd` clean.

## 6. Snapshots and rollback

Take VirtualBox snapshots offline only.

| VM | Snapshot | UUID | Depth |
|---|---|---|---|
| LMCE-build-1804 | `clean-ubuntu-1804-build-base-20261224` | `827d84ad-2c71-41f6-bf30-6c39c9424804` | 1 |
| LMCE-build-1804 | `pre-bionic-scaffold-20261224` | `b89de09a-d03e-4df4-9d43-635f4077d01b` | 2 |
| LMCE-build-1804 | `pre-bionic-maindebs-20261224` | `666cba86-c18f-4a17-9d00-04c873b228bd` | 3 |
| LMCE-build-1804 | `pre-bionic-clean-install-fixes-20261224` | `acba7acb-5852-4164-93c8-8d5b30c71c20` | 4 |
| LMCE-clean-1804 | `clean-ubuntu-1804-base-20261224` | `4e4b8b7c-5fda-49fc-b942-e7c32214858c` | 1 |
| LMCE-clean-1804 | `post-clean-1804-test-20261224` | `35ae3713-aa0d-4d4a-a2b3-4ee37160c250` | 2 |
| LMCE-clean-1804 | `post-clean-1804-retest-20261224` | `ae149850-987c-4dab-aa3b-9796e654fee3` | 2 (sibling) |

Restore with `VBoxManage snapshot <vm> restore <name>` while the VM is powered off.
