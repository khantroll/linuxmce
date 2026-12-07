#!/bin/bash
# SYS-3.12 2026-12-07 (Systems Admin): pluto-std-plugins F21 fix.
#  Media_Plugin::MediaInserted now returns (with an LV_CRITICAL log) when the event's sender is unknown to the
#  router (pDeviceFrom NULL), instead of segfaulting DCERouter. Happens when a disc drive device is created
#  after the router started, e.g. an MD gets a new optical drive.
#  (patches/sys3.12-media-plugin-null-guard/Media_Plugin-MediaInserted-null-guard-2013-01-11.diff;
#   the -branch.diff variant applies to the sys3-revival-1004 source)
# Repacked from pluto-std-plugins 2.0.0.45.13011127065 (deb-cache); only usr/pluto/bin/Media_Plugin.so and the version change.
# Usage: mkdebs-sys3.12.sh <Media_Plugin.so built by build-media-plugin-sys3.12.sh>
set -e
SO=${1:?built Media_Plugin.so}
M=~/mythfix; W=$M/repack-work-3.12; OUT=$M/debs-sys3.12
P=pluto-std-plugins; BASEV=2.0.0.45.13011127065; NEWV=2.0.0.45.13011127065+sys3.12
F=usr/pluto/bin/Media_Plugin.so
dpkg --compare-versions "$NEWV" gt "$BASEV"
strings -a "$SO" | grep -q 'SYS-3.12 F21'
rm -rf $W $OUT; mkdir -p $W/$P/DEBIAN $OUT
dpkg-deb -x /usr/pluto/deb-cache/${P}_${BASEV}_i386.deb $W/$P; dpkg-deb -e /usr/pluto/deb-cache/${P}_${BASEV}_i386.deb $W/$P/DEBIAN
[ "$(md5sum < $W/$P/$F | cut -c1-32)" = c67bce345495dafed539f8cefddc20d5 ]
install -m 644 "$SO" $W/$P/$F
sed -i "s/^Version: .*/Version: $NEWV/" $W/$P/DEBIAN/control
(cd $W/$P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $W/$P/DEBIAN/md5sums
fakeroot dpkg-deb -b $W/$P $OUT/${P}_${NEWV}_i386.deb >/dev/null
ls -l $OUT; md5sum $OUT/*.deb
