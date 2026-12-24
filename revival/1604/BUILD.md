# Building and installing LinuxMCE on Ubuntu 16.04 (xenial, i386)

This records how the 16.04 build, the local repository and the test systems were produced in December 2026. Item numbers refer to the Revival Log. It is a record of what was done, not a tested end-to-end script: the 16.04 systems so far are upgraded 14.04 systems, and a clean 16.04 install has not been tried yet.

## 1. Build host

- LMCE-build-1604 is a clone of the 14.04 build VM LMCE-build-1404, upgraded in place to Ubuntu 16.04.7 with do-release-upgrade (RemoveObsoletes off, so the 14.04 build packages stayed installed). VirtualBox: 2 CPUs, 4096 MB RAM. The disk was grown from 40 GB to 80 GB; /var/lmce-build was moved to a new partition mounted on /srv/lmcebuild and is bind-mounted back to /var/lmce-build (item 160). After the upgrade: GCC 5.4, dpkg-dev 1.18.4, debhelper 9, MySQL 5.7.33, kernel 4.4.0-210 (item 161).
- The toolkit layout is the same as for 14.04 (../1404/BUILD.md, steps 1-2): /usr/local/lmce-build is a symlink to /var/lmce-build/svn/trunk/src/Ubuntu_Helpers_NoHardcode, and /etc/lmce-build still points at conf-files/trusty-i386.
- The xenial settings are overrides appended to /etc/lmce-build/builder.custom.conf (items 162 and 168):

      build_name="xenial"
      build_version="1604"
      KVER="4.4.0-210-generic"   (plus KVER_SHORT, KVER_VERY_SHORT, KVER_LONG, KDIR for 4.4.0-210)
      out_dir, replacements_dir, mkr_dir -> out-1604, replacements-1604, MakeRelease-1604
      local_mirror_dir="/var/www-1604"

  local_mirror_dir was added so create-repo would not overwrite /var/www, which still holds the 14.04 repository (item 168).
- GCC 5 changed the libstdc++ C++11 ABI. 16.04-built programs cannot be mixed with 14.04-built LinuxMCE libraries, so the whole tree was rebuilt; 2,746 14.04 object files were removed first (item 162).

## 2. Source tree

- The build tree /var/lmce-build/svn/trunk is the 14.04 revival tree. At the start of the 16.04 build, the revival-1604 changes were applied to it as a patch made with git diff revival-1404..revival-1604 (174 files, item 162). Later fixes were made in the build tree and committed to the revival-1604 branch of the Git clone on the Xenos host.
- Git is not installed on the build VM. Commits are made in the sparse Git clone on Xenos.
- Two build-tree files, src/UbuntuDiskless/Diskless_CreateTBZ.sh and src/BootScripts/UpdateDebCache.sh, had lost the executable bit (0644; git has 100755), and MakeRelease copies the source mode. Their modes were restored to 0755 (item 179).

## 3. Build dependencies

Upstream build-maindebs.sh already knows xenial (Distro 23, version prefix 2.0.0.48) and excludes the game player, MAME, qOrbiter Android, DPMS monitor and ago-control bridge. Upstream also ships conf-files/xenial-i386/build-packages, but that list had not been applied because the VM came from the 14.04 build. Comparing it with the installed packages found missing entries, and these were installed with their dependencies: automake1.11, libcec-platform-dev, libola-dev, libsdl2-gfx-dev, libsdl2-mixer-dev, libsdl2-net-dev, libxml++2.6-dev, python-protobuf.socketrpc and ruby-dev (item 165). The CEC adaptor build failed until libcec-platform-dev was installed. libcdparanoia0-dev has no xenial package; libcdparanoia-dev was already installed.

## 4. Build databases

See build-db-changes.md. The xenial rows added to Package_Source and Package_Source_Compat needed psc_id values, or the sqlCVS dump stopped with "Missing psc_id" (item 167).

## 5. Build stages (as root)

work-1604/build1604.sh runs these in order, logging each to /var/lmce-build/logs/b1604-<stage>-<timestamp>.log:

    /usr/local/lmce-build/build-scripts/build-replacements.sh
    /usr/local/lmce-build/build-scripts/build-makerelease.sh
    /usr/local/lmce-build/build-scripts/import-databases.sh
    /usr/local/lmce-build/build-scripts/build-maindebs.sh

Then get-closed-source-debs.sh (a no-op, the URL is empty) and create-repo.sh, which writes /var/www-1604.

Stops and fixes during the first build (items 163-167):

| Stop | Cause | Fix |
|---|---|---|
| logitechmediaserver | CPAN builder only knew Perl up to 5.20 | commit 9b401a6507 |
| CEC adaptor | libcec-platform-dev missing | installed (section 3) |
| Advanced IP Camera | bundled 2016 gSOAP plugin copies, stl.h include name | commit b8158d43f6 |
| sqlCVS dump | new xenial Package_Source rows had no psc_id | build database fix (item 167) |

Result (item 168): build-maindebs rc=0, 162 LinuxMCE packages at 2.0.0.48.26122230000 plus replacement packages. pluto-dcerouter depends on libmysqlclient20 (>= 5.7.11) and libstdc++6 (>= 5.2), so these are xenial builds. On a rerun, replacements are not skipped unless cache_replacements is set (item 164).

The local repository /var/www-1604 is a flat repository: .deb files plus Packages and Packages.gz, no dists/ and no signature. It now holds 275 .deb files. It is not served over HTTP on the build VM (no web server is listening there); files are copied between VMs with scp through the Xenos host.

Later rebuilds were single packages made with MakeRelease and repacked as root:root with fakeroot, then the repository index was regenerated (items 173, 177, 179, 180, 182).

## 6. Installing on the test core (upgrade path)

LMCE-up-1604 is a clone of the 14.04 test core LMCE-test-1404p, upgraded in place to 16.04.7 (item 159). The upgrade removed pluto-website-admin (it needed PHP 5), asterisk 11 and the LinuxMCE Asterisk packages, pluto-updatemedia and lmce-core. VirtualBox: 2 CPUs, 4096 MB RAM, NIC1 NAT (SSH forward 127.0.0.1:2231 to 22), NIC2 internal network lmce1604-lan.

The 16.04 packages were installed from a local copy of the repository (item 169):

1. Copy /var/www-1604 from the build VM to /srv/lmce1604 on the core.
2. Add /etc/apt/sources.list.d/lmce1604-local.list: deb [trusted=yes] file:/srv/lmce1604 ./
3. apt-get install strongswan lmce-asterisk (removes asterisk-config and openswan).
4. apt-get dist-upgrade lmce-core pluto-asterisk pluto-updatemedia pluto-website-admin.

Run a dry run first and only continue if it is clean. Result: 91 LinuxMCE packages installed, no missing libraries, MySQL, linuxmce, Apache and Asterisk active. Later rebuilt packages were copied into /srv/lmce1604 and /usr/pluto/deb-cache/ubuntu-xenial-i386, the cache was reindexed with UpdateDebCache.sh, and the packages were installed with apt or dpkg -i.

After replacing plug-in libraries, reboot the core: systemctl restart linuxmce does not restart DCERouter and leaves the old library loaded (item 177).

## 7. Clean 16.04 install (not yet done)

There is no 16.04 install ISO. src/new-installer/mce-install.sh sets PK_Distro only for intrepid (17), lucid (18), precise (20) and trusty (21); there is no xenial case (23), and its hosted-repository fallback fetches the trusty repository. A clean 16.04 core install therefore needs either installer changes for xenial or a manual install of Ubuntu 16.04 followed by the local-repository steps in section 6.

## 8. Diskless media director (moon32)

Items 178-182. On LMCE-up-1604:

- NIC2 is on the internal network lmce1604-lan. DeviceData 32 was set to eth0,dhcp|eth1,192.168.80.1,255.255.255.0, so eth1 is 192.168.80.1 and dhcpd listens on eth1. DeviceData 28 (DHCP ranges) must use the full form 192.168.80.2-192.168.80.128,192.168.80.129-192.168.80.199.
- The upgraded core had its LinuxMCE packages only in /usr/pluto/deb-cache/ubuntu-trusty-i386. The 16.04 repository was copied into ubuntu-xenial-i386 and reindexed, and lmce-snd-intel8x0-fix was copied from the trusty cache.
- The dhcpd AppArmor profile kept from 14.04 lacked "capability chown,"; it was added back (AppArmor stays enabled).
- Diskless_CreateTBZ.sh built /usr/pluto/install/PlutoMD-i386.tar.xz (761,786,368 bytes) and the default PXE image.

LMCE-MD-1604: Ubuntu (32-bit), 2048 MB RAM, 1 CPU, no disk, NIC1 on lmce1604-lan, boot from network. The MD announces itself, gets device 32 "Generic PC as MD" with children 33-41, and boots its NFS root /usr/pluto/diskless/32 as moon32 (192.168.80.2).

16.04 diskless fixes, all packaged:

| Problem | Fix | Package |
|---|---|---|
| Interactor initrd read eth0 before it was configured | DisklessInteractor calls configure_networking first | lmce-diskless-tools |
| Default PXE image picked the leftover 4.4.0-148 kernel | pick the newest installed kernel; ip=dhcp and IPAPPEND 2 | lmce-diskless-tools |
| /bin/umount wrapper wrote to /etc/mtab, a symlink on 16.04 | write only when it is not a symlink | pluto-storage-devices |
| MD mythbackend could not log in to the database | files.d/mythtv-mysql.txt writes config.xml with Host dcerouter | lmce-diskless-tools |
| networking.service failed (NIC named enp0s3; static eth0 already configured) | net.ifnames=0 biosdevname=0 on the PXE command line; iface eth0 inet manual | lmce-diskless-tools |
| slave mythbackend could not write /home/public/data/pvr | systemd drop-in After=remote-fs.target nis.service; align MD mythtv UID/GID with the core | lmce-diskless-tools |
| Core-to-MD SSH refused | remove legacy cipher lines, allow ssh-dss (stopgap) | pluto-boot-scripts |

Existing MD roots are not rebuilt by installing a package: after installing the fixed lmce-diskless-tools, the files.d steps for the MD (interfaces, mythtv-fix, mythtv-mysql.txt) and SSH_Keys.sh were run again, and the PXE file for the MD's MAC was updated (items 180, 182).

## 9. Component notes

- MySQL 5.7: /etc/mysql/conf.d/lmce.cnf sets query_cache_type=1 and sql_mode="" (commits 89f8f29fec, 98de346242). MySQL 8 has no query cache, so drop that line when moving on.
- systemd: the pluto-boot-scripts postinst installs /etc/systemd/system/linuxmce.service.d with After/Wants=mysql.service and TimeoutStartSec=20min.
- PHP 7.0: web/lmce-admin/.htaccess loads include/php7-compat.inc.php with auto_prepend_file. For root@localhost the shim connects over TCP to 127.0.0.1, because MySQL 5.7 root uses auth_socket and refuses www-data on the socket.
- strongSwan 5.3.5 replaced Openswan. When VPN is off, Network_Setup.sh restores the stock strongSwan ipsec.conf and ipsec.secrets if they are missing. VPN enabled has not been tested.
- Asterisk 13.1.0: the packaged modules.conf has noload => res_pjsip_sdp_rtp.so, because res_pjsip cannot load without pjsip.conf and LinuxMCE uses chan_sip. If lmce-asterisk is installed over asterisk-config, check that /etc/asterisk/*.conf are the LinuxMCE files and not left as .dpkg-dist (item 172).
- MythTV 0.28 (Ubuntu xenial-updates, 2:0.28.0+fixes.20160413, schema 1344): the LinuxMCE MythTV plug-in uses protocol 88 and token XmasGift. The 0.27.5 packages built as LinuxMCE replacements cannot install on xenial (they need fonts-droid and php5). MythTV 0.28 reads /etc/mythtv/config.xml, not mysql.txt.

## 10. Snapshots and rollback

Take snapshots of these VMs offline only: a live snapshot of LMCE-build-1604 once hung and never finished (item 162). Current rollback points:

| VM | Current snapshot | UUID | Snapshots in chain |
|---|---|---|---|
| LMCE-up-1604 | pre-1604-acceptance-20261224 | 7b374e91-287d-469c-8c38-90e3209564da | 16 |
| LMCE-build-1604 | pre-md-ssh-net-pvr-20261224 | 81df612e-f04a-4729-bdbd-9fa740d2fc95 | 9 |
| LMCE-MD-1604 | none (diskless) | - | 0 |

Restore with VBoxManage snapshot <vm> restore <name> while the VM is powered off. Earlier named snapshots are listed in the Revival Log items. The unattached 2 MB differencing disk F:\LinuxMCE\VMs\LMCE-build-1604\Snapshots\{3c7950b3-cdde-4f78-b57b-987794fb95e6}.vdi is left alone.
