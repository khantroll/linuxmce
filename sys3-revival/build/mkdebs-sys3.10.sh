#!/bin/bash
# SYS-3.10 2026-12-07 (Systems Admin): pluto-boot-scripts F19 fix.
#  SetupUsers_Homes.sh (runs at every boot on the core and on MDs) now adds "passdb backend = smbpasswd"
#  to smb.conf [global] when no passdb backend is set (MDs), so Samba reads the smbpasswd file it writes.
#  (patches/sys3.10-md-samba-passdb/BootScripts-SetupUsers_Homes-passdb.diff, applied to
#   src/BootScripts/SetupUsers_Homes.sh on top of the F9 and F18 changes)
# Repacked from pluto-boot-scripts +sys3.9 (F8, F9, F13, F14, F18); only SetupUsers_Homes.sh and the version change.
set -e
M=~/mythfix; W=$M/repack-work-3.10; OUT=$M/debs-sys3.10
P=pluto-boot-scripts; BASEV=2.0.0.45.13021827205+sys3.9; NEWV=2.0.0.45.13021827205+sys3.10
D=~/sys3-revival/patches/sys3.10-md-samba-passdb/BootScripts-SetupUsers_Homes-passdb.diff
dpkg --compare-versions "$NEWV" gt "$BASEV"
rm -rf $W $OUT; mkdir -p $W/$P/DEBIAN $OUT
dpkg-deb -x /usr/pluto/deb-cache/${P}_${BASEV}_i386.deb $W/$P; dpkg-deb -e /usr/pluto/deb-cache/${P}_${BASEV}_i386.deb $W/$P/DEBIAN
patch -s --no-backup-if-mismatch $W/$P/usr/pluto/bin/SetupUsers_Homes.sh < $D
bash -n $W/$P/usr/pluto/bin/SetupUsers_Homes.sh
! ls $W/$P/usr/pluto/bin/*.orig 2>/dev/null
grep -q 'SYS-3.10 F19' $W/$P/usr/pluto/bin/SetupUsers_Homes.sh
grep -q 'SYS-3.9 F18' $W/$P/usr/pluto/bin/SetupUsers_Homes.sh                       # F18 still present
grep -q 'chown root:shadow /etc/shadow' $W/$P/usr/pluto/bin/SetupUsers_Homes.sh   # F9 still present
sed -i "s/^Version: .*/Version: $NEWV/" $W/$P/DEBIAN/control
(cd $W/$P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $W/$P/DEBIAN/md5sums
fakeroot dpkg-deb -b $W/$P $OUT/${P}_${NEWV}_i386.deb >/dev/null
ls -l $OUT; md5sum $OUT/*.deb
