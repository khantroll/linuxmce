#!/bin/bash
# SYS-3 2026-12-06: rebuild LinuxMCE 10.04 MythTV integration debs, replicating MakeRelease
# (pluto_main.Package 133/134/726/678 + MakeRelease.cpp mkr_* -> maintainer-script embedding).
set -e
SRC=~/mythfix/src-root/src
OUT=~/mythfix/debs
VER="2.0.0.45.13030100000+sys3.cfbaf7bb"
MAINT="LinuxMCE SYS-3 rebuild <root@dcerouter>"
rm -rf $OUT; mkdir -p $OUT

# Embed an mkr_* script into a dh_make-style maintainer script the way MakeRelease.cpp does
# (inserted right after the "configure)" / "install|upgrade)" case label).
embed() { # $1=template-kind $2=label-regex $3=src-script $4=dest
  local tmpl="$SRC/MythTV_PlugIn/debian/$1.ex"
  { echo '#!/bin/bash'
    while IFS= read -r line; do
      printf '%s\n' "$line"
      if [[ "$line" =~ $2 ]]; then echo "# $3"; cat "$3"; fi
    done < "$tmpl"; } > "$4"
  chmod 0755 "$4"
}

mk() { # $1=pkg $2=Depends $3=Description
  local d=$OUT/$1
  mkdir -p $d/DEBIAN
  cat > $d/DEBIAN/control <<C
Package: $1
Version: $VER
Section: misc
Priority: optional
Architecture: i386
Maintainer: $MAINT
Depends: $2
Description: $3
 Rebuilt on 2026-12-06 from github.com/linuxmce/linuxmce commit cfbaf7bb
 (2013-03-01, MythTV dirs identical to 2013-01-12 / std-plugins r27065)
 for LinuxMCE 10.04 with stock Ubuntu MythTV 0.23 (protocol 56).
C
}

# ---- lmce-windowutils (Package 678) ----
P=lmce-windowutils; mk $P "libx11-6, libxext6, libxmu6, libxmuu1, libxtst6, libmysqlclient16" "LinuxMCE WindowUtils Library"
mkdir -p $OUT/$P/usr/pluto/lib; install -m0755 $SRC/WindowUtils/libWindowUtils.so $OUT/$P/usr/pluto/lib/
embed postinst '^ *configure\)' $SRC/so_postinst/mkr_postinst.sh $OUT/$P/DEBIAN/postinst

# ---- lmce-mythtv-scripts (Package 726) ----
P=lmce-mythtv-scripts; mk $P "bash" "Pluto MythTV Scripts"
mkdir -p $OUT/$P/usr/pluto/bin; install -m0755 $SRC/MythTV_Player/SaveMythRecording.sh $OUT/$P/usr/pluto/bin/
embed preinst 'install\|upgrade\)' $SRC/MythTV_Player/mkr_preinst-lmce-mythtv-scripts.sh $OUT/$P/DEBIAN/preinst

# ---- pluto-mythtv-plugin (Package 134) ----
P=pluto-mythtv-plugin; mk $P "libmysqlclient16, mysql-server, libstdc++6, zlib1g, libssl0.9.8, pluto-dcecommon, mythtv-backend, mythtv-database, mythweb, lmce-mythtv-scripts" "Pluto MythTV Plugin"
mkdir -p $OUT/$P/usr/pluto/bin $OUT/$P/home/mythtv
install -m0755 $SRC/MythTV_PlugIn/MythTV_PlugIn.so $OUT/$P/usr/pluto/bin/
for f in $SRC/MythTV_PlugIn/Tribune*.sh $SRC/MythTV_PlugIn/DataDirect*.sh $SRC/MythTV_PlugIn/MythTvInitialFillDB.sh \
         $SRC/MythTV_PlugIn/Restart_Backend_With_SchemaLock.sh $SRC/MythTV_PlugIn/MythTvSyncDB.sh \
         $SRC/MythTV_PlugIn/MythTvDailyFillDB.sh $SRC/MythTV_PlugIn/MythTvCommon.sh $SRC/MythTV_PlugIn/mythtv_setup.pl; do
  install -m0755 $f $OUT/$P/usr/pluto/bin/; done
install -m0644 $SRC/MythTV_PlugIn/master_iconmap.xml $OUT/$P/home/mythtv/
embed postinst '^ *configure\)' $SRC/MythTV_PlugIn/mkr_postinst.sh $OUT/$P/DEBIAN/postinst
embed postrm 'purge\|remove\|upgrade\|failed-upgrade\|abort-install\|abort-upgrade\|disappear\)' $SRC/MythTV_PlugIn/mkr_postrm.sh $OUT/$P/DEBIAN/postrm

# ---- pluto-mythtv-player (Package 133) ----
P=pluto-mythtv-player; mk $P "libqt3-mt, defoma, fontconfig, libaudio2, libexpat1, libfontconfig1, libglib2.0-0, libglib2.0-data, liblcms1, libmng1, libxcursor1, libxft2, pkg-config, ucf, libmp3lame0, xmltv-util, pluto-boot-scripts, mythtv-backend, mythtv-frontend, libxvmc1, xterm, lmce-windowutils, lmce-mythtv-scripts, scrot, libxtst6, libmysqlclient16" "Pluto MythTV Player"
mkdir -p $OUT/$P/usr/pluto/bin
install -m0755 $SRC/MythTV_Player/MythTV_Player $SRC/MythTV_Player/TuneToChannel.sh $SRC/MythTV_Player/launchMythSetup.sh $OUT/$P/usr/pluto/bin/
embed postinst '^ *configure\)' $SRC/MythTV_Player/mkr_postinst.sh $OUT/$P/DEBIAN/postinst

cd $OUT
for P in lmce-windowutils lmce-mythtv-scripts pluto-mythtv-plugin pluto-mythtv-player; do
  [ -f $P/DEBIAN/postinst ] || true
  # SYS-3 2026-12-07: write DEBIAN/md5sums like dh_md5sums does, so debsums can verify the install.
  (cd $P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $P/DEBIAN/md5sums
  chmod 0644 $P/DEBIAN/md5sums
  fakeroot dpkg-deb --build $P ${P}_${VER}_i386.deb >/dev/null
done
ls -la *.deb; md5sum *.deb
for d in *.deb; do dpkg-deb -I "$d" md5sums >/dev/null || { echo "no md5sums in $d"; exit 1; }; done
