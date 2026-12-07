#!/bin/bash
# SYS-3.6 2026-12-07 (Systems Admin): F7 - mce-diskless-tools files.d/mythtv-fix aligns the MD image's
# mythtv UID/GID with the core's (runs from Diskless_Setup.sh: new MD, IP change, MD rename, restore). Superseded by +sys3.7.
#  Source change: src/UbuntuDiskless/files.d/mythtv-fix (patches/sys3.6-md-mythtv-ids/UbuntuDiskless-mythtv-fix-align-ids.diff)
#  Repacked from the ORIGINAL deb in /usr/pluto/deb-cache; file modes kept, maintainer scripts and
#  conffiles byte-identical, md5sums regenerated.
set -e
M=~/mythfix; SRC=$M/src-root/src
W=$M/repack-work-3.6; OUT=$M/debs-sys3.6
P=mce-diskless-tools; OLDV=2.0.0.45.13020527164; NEWV=$OLDV+sys3.6
dpkg --compare-versions "$NEWV" gt "$OLDV"
rm -rf $W $OUT; mkdir -p $W/$P/DEBIAN $OUT
dpkg-deb -x /usr/pluto/deb-cache/${P}_${OLDV}_i386.deb $W/$P; dpkg-deb -e /usr/pluto/deb-cache/${P}_${OLDV}_i386.deb $W/$P/DEBIAN
cat $SRC/UbuntuDiskless/files.d/mythtv-fix > $W/$P/usr/pluto/bin/files.d/mythtv-fix
bash -n $W/$P/usr/pluto/bin/files.d/mythtv-fix
sed -i "s/^Version: .*/Version: $NEWV/" $W/$P/DEBIAN/control
(cd $W/$P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $W/$P/DEBIAN/md5sums
fakeroot dpkg-deb -b $W/$P $OUT/${P}_${NEWV}_i386.deb >/dev/null
ls -l $OUT; md5sum $OUT/*.deb
