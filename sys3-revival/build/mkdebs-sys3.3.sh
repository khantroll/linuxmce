#!/bin/bash
# SYS-3.3 2026-12-07 (Systems Admin): repack pluto-boot-scripts and lmce-launch-manager from the
# original debs in /usr/pluto/deb-cache, replacing only the locally fixed files, so dpkg owns the fixes
# and a reinstall no longer reverts them. Maintainer scripts and all other files are byte-identical.
set -e
W=~/mythfix/repack-work; OUT=~/mythfix/debs-sys3.3
rm -rf $W $OUT; mkdir -p $W $OUT
repack() { # $1=pkg $2=origver $3=newver ; remaining args: relpath=srcfile
  local p=$1 ov=$2 nv=$3; shift 3
  local d=$W/$p; mkdir -p $d/DEBIAN
  dpkg-deb -x /usr/pluto/deb-cache/${p}_${ov}_i386.deb $d
  dpkg-deb -e /usr/pluto/deb-cache/${p}_${ov}_i386.deb $d/DEBIAN
  for m in "$@"; do rel=${m%%=*}; src=${m#*=}; install -m0755 "$src" "$d/$rel"; done
  sed -i "s/^Version: .*/Version: $nv/" $d/DEBIAN/control
  (cd $d && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs md5sum) > $d/DEBIAN/md5sums
  fakeroot dpkg-deb -b $d $OUT/${p}_${nv}_i386.deb >/dev/null
}
repack pluto-boot-scripts 2.0.0.45.13021827205 2.0.0.45.13021827205+sys3.3 \
  usr/pluto/bin/SetupUsers_Homes.sh=/usr/pluto/bin/SetupUsers_Homes.sh \
  usr/pluto/bin/Restart_MythBackend.sh=/usr/pluto/bin/Restart_MythBackend.sh
repack lmce-launch-manager 2.0.0.45.12081326353 2.0.0.45.12081326353+sys3.3 \
  usr/pluto/bin/LMCE_Launch_Manager=$HOME/mythfix/LMCE_Launch_Manager.dbfix
ls -l $OUT; md5sum $OUT/*.deb
