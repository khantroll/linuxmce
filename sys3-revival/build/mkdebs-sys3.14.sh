#!/bin/bash
# SYS-3.14 2026-12-07 (Systems Admin): F23 - pluto-mythtv-plugin MythTvCommon.sh: the nightly guide update
#  (MythTvDailyFillDB.sh) no longer waits forever when MythTvInitialFillDB.sh has never run.
#  Source change: src/MythTV_PlugIn/MythTvCommon.sh (patches/sys3.14-mythfill-wait/MythTV_PlugIn-MythTvCommon-initial-wait.diff)
#  Base:          pluto-mythtv-plugin +sys3.cfbaf7bb.5 from /usr/pluto/deb-cache (F5 postinst kept).
#                 Only usr/pluto/bin/MythTvCommon.sh changes; file modes and maintainer scripts kept; md5sums regenerated.
set -e
M=~/mythfix; SRC=$M/src-root/src
W=$M/repack-work-3.14; OUT=$M/debs-sys3.14
P=pluto-mythtv-plugin
OLDV="2.0.0.45.13030100000+sys3.cfbaf7bb.5"; NEWV="2.0.0.45.13030100000+sys3.cfbaf7bb.14"
dpkg --compare-versions "$NEWV" gt "$OLDV"
grep -q 'SYS-3.14, F23' $SRC/MythTV_PlugIn/MythTvCommon.sh   # patch applied to the source tree
rm -rf $W $OUT; mkdir -p $W/$P/DEBIAN $OUT
dpkg-deb -x /usr/pluto/deb-cache/${P}_${OLDV}_i386.deb $W/$P; dpkg-deb -e /usr/pluto/deb-cache/${P}_${OLDV}_i386.deb $W/$P/DEBIAN
cat $SRC/MythTV_PlugIn/MythTvCommon.sh > $W/$P/usr/pluto/bin/MythTvCommon.sh
bash -n $W/$P/usr/pluto/bin/MythTvCommon.sh
sed -i "s/^Version: .*/Version: $NEWV/" $W/$P/DEBIAN/control
(cd $W/$P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $W/$P/DEBIAN/md5sums
fakeroot dpkg-deb -b $W/$P $OUT/${P}_${NEWV}_i386.deb >/dev/null
ls -l $OUT; md5sum $OUT/*.deb
