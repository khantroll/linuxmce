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
- Branch: `revival-1804` (local commits `a10464babd` through `7e2c69fb1d`, plus this documentation commit; not pushed to GitHub).
- Key source adjustments for bionic:
  - Bionic `PK_Distro=24` scaffolding and `bionic-i386/build-packages` (including `libcdparanoia-dev` and `libqt5opengl5-dev`).
  - C++14 compatibility under GCC 7.5: replaced explicit `std::make_pair<T1,T2>(...)` calls with `std::pair<T1,T2>(...)`, fixed implicit `bool` conversions (`VoiceMailMonitor`, `Proxy_Orbiter`, `Weather`, `qOrbiter`), and fixed flexible array member in `AirPlay_Streamer`.
  - Library API updates: `libpng16` (`<zlib.h>` + `-lpng`), `libcurl4` (removed `<curl/curlbuild.h>`), Tcl 8.6 (`-ltcl` / `-I/usr/include/tcl`), `libcec` 4.x API in `CEC_Adaptor`, and ONVIF stubs regenerated with gSOAP 2.8.60 in `Advanced_IP_Camera`.

## 3. Build databases

See `build-db-changes.md` for the `PK_Distro=24` (`Ubuntu Bionic`) rows added to `main_sqlcvs_utf8` and `main_sqlcvs_ubuntu` on `LMCE-build-1804`.

## 4. Build stages and APT repository (`/var/www-1804`)

1. Replacement packages: **76 `.deb`** packages built for bionic `i386`.
2. Main packages (`build-maindebs.sh` / `MakeRelease`): **162 `.deb`** packages compiled and packaged cleanly.
3. Local APT repository (`create-repo.sh` -> `/var/www-1804`):
   - **238 `.deb` files** total (all verified valid and non-empty with `dpkg-deb -I`).
   - **232 entries** in `/var/www-1804/Packages` and `Packages.gz` (6 xineliboutput packages have both `2yavdr2` and `2yavdr2~bionic1` `.deb` files; `Packages` indexes one per package name).
   - Verified key packages: `lmce-core`, `lmce-hybrid`, `lmce-md-meta`, `pluto-dcerouter`, `lmce-advanced-ip-camera`, `lmce-cec-adaptor`, `pluto-xine-player`, `pluto-orbiter`, `pluto-mythtv-player`, `pluto-mythtv-plugin`, `pluto-website-admin`, `pluto-system-database`, `pluto-database-settings`, `ruby1.8`, `logitechmediaserver`, and `vdr`.

## 5. Clean-room Core install test (`LMCE-clean-1804`)

- VM: `LMCE-clean-1804` (`18be016a-22ad-46a7-897a-c5e57928022a`), fresh Ubuntu 18.04.6 LTS `i386` (`4.15.0-213-generic`), `eth0` NAT (SSH `127.0.0.1:2235`) + `eth1` internal network `lmce1804-clean-lan`.
- Repo staging: `/var/www-1804` copied to `/srv/lmce1804` and added as a trusted local APT source.
- Temporary dependency shim (`lmce-1804-clean-test-shims` v1.0):
  - `Depends: iproute2, s-nail`
  - `Provides: iproute, heirloom-mailx, lmce-avwizard-sounds, lmce-skins-basic, lmce-skins-bluecrystal, lmce-skins-slate, lmce-skins-titanium, lmce-skins-uita, video-wizard-videos`
  - With this shim installed, `apt-get install -s lmce-core` exited `0` with `604` packages to install and `0` broken dependencies.
- Live install findings (`DEBIAN_FRONTEND=noninteractive apt-get install -y lmce-core`):
  1. `bind9` conffile prompt on `/etc/bind/named.conf.options` aborted dpkg without `--force-confdef --force-confold`.
  2. `pluto-database-settings` postinst ran `GRANT ALL PRIVILEGES ON pluto_main.* to 'root'@'127.0.0.1';` *before* `service mysql restart`, failing with `ERROR 1133 (42000)` under MySQL 5.7's default `NO_AUTO_CREATE_USER` and leaving `lmce.cnf` (`sql_mode=""`) unloaded, which cascaded into `pluto-security-database`, `pluto-media-database`, and `pluto-telecom-database` schema import failures.
  3. `pluto-system-database` postinst failed at `/usr/pluto/bin/update2utf8.pl` with `Can't locate DBI.pm in @INC` (missing `libdbi-perl` and `libdbd-mysql-perl`).
  4. `pluto-website-admin` postinst failed on `ln -sf ... /usr/pluto/orbiter/floorplans` because `/usr/pluto/orbiter` did not exist on a core-only install.
  5. `lmce-asterisk` postinst emitted non-fatal `ERROR 1054 (42S22): Unknown column 'password' in 'field list'` (MySQL 5.7 removed `mysql.user.password`).
  6. Non-fatal warnings observed: `nis.postinst` waited ~3 min for `ypbind -broadcast` timeout (no NIS server on LAN); `radvd` and `wide-dhcpv6-client` failed to start on unconfigured IPv6; `pluto-boot-scripts` `dpkg-divert` mismatch on `/bin/sh`; `pluto-text-to-speech` attempted nested `apt-get` for `festvox-kallpc16k` before `pluto_main` existed; `samba-ad-dc.service` masked.
- Reversible recovery tested on `LMCE-clean-1804`:
  1. `service mysql restart` (applied `/etc/mysql/conf.d/lmce.cnf`, confirmed `@@sql_mode = ""`) and dropped partial DBs.
  2. Installed `libdbi-perl` and `libdbd-mysql-perl` and ran `dpkg-reconfigure pluto-local-database`.
  3. `mkdir -p /usr/pluto/orbiter` and `DEBIAN_FRONTEND=noninteractive dpkg --force-confdef --force-confold --configure -a`.
- Post-recovery verification:
  - `dpkg --audit`: **0 issues**.
  - Installed LinuxMCE packages: **53 real packages** (`8` `lmce*` + `45` `pluto*`), plus `lmce-1804-clean-test-shims` (`54` total).
  - MySQL 5.7.42: `pluto_main` (234 tables; 2,272 DeviceTemplates, 848 Packages), `pluto_media` (43), `pluto_security` (11), `pluto_telecom` (19).
  - Apache 2.4.29 + PHP 7.2.24: `http://127.0.0.1/lmce-admin/`, `index.php?section=wizard&rightSection=login` (2,812 bytes), and `index.php?section=userHome` all returned `HTTP 200 OK`, zero fatal PHP errors.
  - Active services: `mysql`, `apache2`, `bind9`, `asterisk`; `/usr/pluto/bin/DCERouter` `ldd` clean.

## 6. Snapshots and rollback

Take VirtualBox snapshots offline only.

| VM | Snapshot | UUID | Depth |
|---|---|---|---|
| LMCE-build-1804 | `clean-ubuntu-1804-build-base-20261224` | `827d84ad-2c71-41f6-bf30-6c39c9424804` | 1 |
| LMCE-build-1804 | `pre-bionic-scaffold-20261224` | `b89de09a-d03e-4df4-9d43-635f4077d01b` | 2 |
| LMCE-build-1804 | `pre-bionic-maindebs-20261224` | `666cba86-c18f-4a17-9d00-04c873b228bd` | 3 |
| LMCE-clean-1804 | `clean-ubuntu-1804-base-20261224` | `4e4b8b7c-5fda-49fc-b942-e7c32214858c` | 1 |
| LMCE-clean-1804 | `post-clean-1804-test-20261224` | `35ae3713-aa0d-4d4a-a2b3-4ee37160c250` | 2 |

Restore with `VBoxManage snapshot <vm> restore <name>` while the VM is powered off.
