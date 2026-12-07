#!/bin/bash
# SYS-3.8 2026-12-07 (Systems Admin): pluto-boot-scripts postinst F13 fix.
#  The postinst block "Remove dash divertion of /bin/sh" is replaced by dash's supported switch
#  (debconf dash/sh=false, /bin/sh diverted by bash), so later bash/dash updates no longer fail.
#  (patches/sys3.8-binsh-bash/BootScripts-mkr_postinst-binsh.diff, applied to src/BootScripts/mkr_postinst.sh)
# Repacked from pluto-boot-scripts +sys3.4 (which carries F8, F9, F14); payload byte-identical,
# only DEBIAN/postinst and the version change.
set -e
M=~/mythfix; SRC=$M/src-root/src; W=$M/repack-work-3.8; OUT=$M/debs-sys3.8
P=pluto-boot-scripts; BASEV=2.0.0.45.13021827205+sys3.4; NEWV=2.0.0.45.13021827205+sys3.8
dpkg --compare-versions "$NEWV" gt "$BASEV"
rm -rf $W $OUT; mkdir -p $W/$P/DEBIAN $OUT
dpkg-deb -x /usr/pluto/deb-cache/${P}_${BASEV}_i386.deb $W/$P; dpkg-deb -e /usr/pluto/deb-cache/${P}_${BASEV}_i386.deb $W/$P/DEBIAN
patch -s $W/$P/DEBIAN/postinst < ~/sys3-revival/patches/sys3.8-binsh-bash/BootScripts-mkr_postinst-binsh.diff
bash -n $W/$P/DEBIAN/postinst
! grep -q 'mv /bin/sh.distrib /bin/sh' $W/$P/DEBIAN/postinst
sed -i "s/^Version: .*/Version: $NEWV/" $W/$P/DEBIAN/control
(cd $W/$P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $W/$P/DEBIAN/md5sums
fakeroot dpkg-deb -b $W/$P $OUT/${P}_${NEWV}_i386.deb >/dev/null
ls -l $OUT; md5sum $OUT/*.deb
