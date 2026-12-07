#!/bin/bash
# SYS-3.4 2026-12-07 (Systems Admin): repack from ORIGINAL debs in /usr/pluto/deb-cache.
#  pluto-boot-scripts  = sys3.3 fixes (SetupUsers_Homes.sh, Restart_MythBackend.sh) + Timezone_Detect.sh (Engineer patch + SA tweak)
#  pluto-website-admin = installationSettings.php writes Installation.FK_City (Engineer patch)
# File modes are preserved (files patched in place); maintainer scripts byte-identical; md5sums regenerated.
set -e
W=~/mythfix/repack-work-3.4; OUT=~/mythfix/debs-sys3.4; P=~/patches-sys3.4
rm -rf $W $OUT; mkdir -p $W $OUT
unpack() { local d=$W/$1; mkdir -p $d/DEBIAN; dpkg-deb -x /usr/pluto/deb-cache/$1_$2_i386.deb $d; dpkg-deb -e /usr/pluto/deb-cache/$1_$2_i386.deb $d/DEBIAN; }
build() { local d=$W/$1; sed -i "s/^Version: .*/Version: $2/" $d/DEBIAN/control
  (cd $d && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $d/DEBIAN/md5sums
  fakeroot dpkg-deb -b $d $OUT/$1_$2_i386.deb >/dev/null; }
unpack pluto-boot-scripts 2.0.0.45.13021827205
B=$W/pluto-boot-scripts/usr/pluto/bin
cat /usr/pluto/bin/SetupUsers_Homes.sh   > $B/SetupUsers_Homes.sh
cat /usr/pluto/bin/Restart_MythBackend.sh > $B/Restart_MythBackend.sh
patch -s $B/Timezone_Detect.sh < $P/sys3.4-Timezone_Detect.diff
build pluto-boot-scripts 2.0.0.45.13021827205+sys3.4
unpack pluto-website-admin 2.0.0.45.13022227209
patch -s $W/pluto-website-admin/var/www/lmce-admin/operations/users_settings/installationSettings.php < $P/sys3.4-installationSettings-FK_City.diff
build pluto-website-admin 2.0.0.45.13022227209+sys3.4
ls -l $OUT; md5sum $OUT/*.deb
