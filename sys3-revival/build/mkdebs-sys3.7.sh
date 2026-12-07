#!/bin/bash
# SYS-3.7 2026-12-07 (Systems Admin): mce-diskless-tools with two files.d hook fixes. The hooks run from
# Diskless_Setup.sh (new MD via New_PnP_MD.sh, internal IP change, MD rename, restore, clean-DB install).
#  F7  files.d/mythtv-fix : align the MD image's mythtv UID/GID with the core's and re-own its files
#                           (patches/sys3.6-md-mythtv-ids/UbuntuDiskless-mythtv-fix-align-ids.diff)
#  F17 files.d/nis-client : keep the bare NIS include lines (+::::::, +::::::::, +:::) last in the MD's
#                           passwd/shadow/group (patches/sys3.7-nis-include-last/UbuntuDiskless-nis-client-include-last.diff)
# Supersedes +sys3.6 (F7 only). Repacked from the ORIGINAL deb in /usr/pluto/deb-cache; file modes kept,
# maintainer scripts and conffiles byte-identical, md5sums regenerated.
set -e
M=~/mythfix; SRC=$M/src-root/src
W=$M/repack-work-3.7; OUT=$M/debs-sys3.7
P=mce-diskless-tools; OLDV=2.0.0.45.13020527164; NEWV=$OLDV+sys3.7
dpkg --compare-versions "$NEWV" gt "$OLDV+sys3.6"
rm -rf $W $OUT; mkdir -p $W/$P/DEBIAN $OUT
dpkg-deb -x /usr/pluto/deb-cache/${P}_${OLDV}_i386.deb $W/$P; dpkg-deb -e /usr/pluto/deb-cache/${P}_${OLDV}_i386.deb $W/$P/DEBIAN
for f in mythtv-fix nis-client; do
  cat $SRC/UbuntuDiskless/files.d/$f > $W/$P/usr/pluto/bin/files.d/$f
  bash -n $W/$P/usr/pluto/bin/files.d/$f
done
sed -i "s/^Version: .*/Version: $NEWV/" $W/$P/DEBIAN/control
(cd $W/$P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $W/$P/DEBIAN/md5sums
fakeroot dpkg-deb -b $W/$P $OUT/${P}_${NEWV}_i386.deb >/dev/null
ls -l $OUT; md5sum $OUT/*.deb
