#!/bin/bash
# SYS-3.11 2026-12-07 (Systems Admin): pluto-storage-devices F20 fix.
#  StorageDevices_DVD.sh (shares an MD's optical drive as Optical_<dev>$ for the core) now remounts the disc
#  when dvd_unique_id returns nothing or the share directory is not mounted, instead of sharing an empty dir.
#  (patches/sys3.11-dvd-share-remount/PlutoStorageDevices-StorageDevices_DVD-remount.diff, applied to
#   src/PlutoStorageDevices/StorageDevices_DVD.sh; the diff also applies to the fork branch source)
# Repacked from pluto-storage-devices 2.0.0.45.12100126516 (deb-cache); only StorageDevices_DVD.sh and the version change.
set -e
M=~/mythfix; W=$M/repack-work-3.11; OUT=$M/debs-sys3.11
P=pluto-storage-devices; BASEV=2.0.0.45.12100126516; NEWV=2.0.0.45.12100126516+sys3.11
D=~/sys3-revival/patches/sys3.11-dvd-share-remount/PlutoStorageDevices-StorageDevices_DVD-remount.diff
F=usr/pluto/bin/StorageDevices_DVD.sh
dpkg --compare-versions "$NEWV" gt "$BASEV"
rm -rf $W $OUT; mkdir -p $W/$P/DEBIAN $OUT
dpkg-deb -x /usr/pluto/deb-cache/${P}_${BASEV}_i386.deb $W/$P; dpkg-deb -e /usr/pluto/deb-cache/${P}_${BASEV}_i386.deb $W/$P/DEBIAN
patch -s --no-backup-if-mismatch $W/$P/$F < $D
bash -n $W/$P/$F
! ls $W/$P/usr/pluto/bin/*.orig 2>/dev/null
grep -q 'SYS-3.11 F20' $W/$P/$F
grep -q 'mountpoint -q' $W/$P/$F
sed -i "s/^Version: .*/Version: $NEWV/" $W/$P/DEBIAN/control
(cd $W/$P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $W/$P/DEBIAN/md5sums
fakeroot dpkg-deb -b $W/$P $OUT/${P}_${NEWV}_i386.deb >/dev/null
ls -l $OUT; md5sum $OUT/*.deb
