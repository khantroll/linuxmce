#!/bin/bash
# SYS-3.5 2026-12-07 (Systems Admin): F5 - pluto-mythtv-plugin postinst creates pluto_myth.Picture if missing.
#  Source change: src/MythTV_PlugIn/mkr_postinst.sh (patches/sys3.5-pluto-myth/MythTV_PlugIn-mkr_postinst-pluto_myth.diff)
#  New file:      /usr/pluto/database/pluto_myth-Picture.sql (= db/pluto_myth-reconstructed.sql)
#  Base:          pluto-mythtv-plugin +sys3 (mkdebs.sh). Payload byte-identical; postinst re-embedded from the
#                 patched mkr_postinst.sh the same way mkdebs.sh/MakeRelease.cpp do; md5sums generated.
set -e
SRC=~/mythfix/src-root/src; M=~/mythfix
W=$M/repack-work-3.5; OUT=$M/debs-sys3.5
OLDV="2.0.0.45.13030100000+sys3.cfbaf7bb"; NEWV="2.0.0.45.13030100000+sys3.cfbaf7bb.5"
dpkg --compare-versions "$NEWV" gt "$OLDV"
rm -rf $W $OUT; mkdir -p $W $OUT
P=pluto-mythtv-plugin; d=$W/$P
mkdir -p $d/DEBIAN; dpkg-deb -x $M/debs/${P}_${OLDV}_i386.deb $d; dpkg-deb -e $M/debs/${P}_${OLDV}_i386.deb $d/DEBIAN
install -D -m0644 $M/pluto_myth-reconstructed.sql $d/usr/pluto/database/pluto_myth-Picture.sql
tmpl=$SRC/MythTV_PlugIn/debian/postinst.ex; S=$SRC/MythTV_PlugIn/mkr_postinst.sh
{ echo '#!/bin/bash'
  while IFS= read -r line; do printf '%s\n' "$line"
    if [[ "$line" =~ ^\ *configure\) ]]; then echo "# $S"; cat "$S"; fi
  done < "$tmpl"; } > $d/DEBIAN/postinst
chmod 0755 $d/DEBIAN/postinst
sed -i "s/^Version: .*/Version: $NEWV/" $d/DEBIAN/control
(cd $d && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $d/DEBIAN/md5sums
fakeroot dpkg-deb -b $d $OUT/${P}_${NEWV}_i386.deb >/dev/null
bash -n $d/DEBIAN/postinst
ls -l $OUT; md5sum $OUT/*.deb
