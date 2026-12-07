#!/bin/bash
# SYS-3.2 2026-12-06 (8:2x PM CST): pluto-mythtv-player only, with patches/sys3.2-MythTV_Player-reconnect-backoff-and-stop.diff.
# Derived from mkdebs.sh (SYS-3): rebuild LinuxMCE 10.04 MythTV integration debs, replicating MakeRelease
# (pluto_main.Package 133/134/726/678 + MakeRelease.cpp mkr_* -> maintainer-script embedding).
set -e
SRC=~/mythfix/src-root/src
OUT=~/mythfix/debs-sys3.2
VER="2.0.0.45.13030100000+sys3.cfbaf7bb+sys3.2"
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
 sys3.2: network-control reconnect with backoff; Stop Media no longer
 starved by the LiveTV startup loop; no "Reset the backend?" prompt when
 mythconverg has no capture cards or the stream was already stopped.
C
}

# ---- pluto-mythtv-player (Package 133) ----
P=pluto-mythtv-player; mk $P "libqt3-mt, defoma, fontconfig, libaudio2, libexpat1, libfontconfig1, libglib2.0-0, libglib2.0-data, liblcms1, libmng1, libxcursor1, libxft2, pkg-config, ucf, libmp3lame0, xmltv-util, pluto-boot-scripts, mythtv-backend, mythtv-frontend, libxvmc1, xterm, lmce-windowutils, lmce-mythtv-scripts, scrot, libxtst6, libmysqlclient16" "Pluto MythTV Player"
mkdir -p $OUT/$P/usr/pluto/bin
install -m0755 $SRC/MythTV_Player/MythTV_Player $SRC/MythTV_Player/TuneToChannel.sh $SRC/MythTV_Player/launchMythSetup.sh $OUT/$P/usr/pluto/bin/
embed postinst '^ *configure\)' $SRC/MythTV_Player/mkr_postinst.sh $OUT/$P/DEBIAN/postinst

cd $OUT
for P in pluto-mythtv-player; do
  [ -f $P/DEBIAN/postinst ] || true
  # SYS-3 2026-12-07: write DEBIAN/md5sums like dh_md5sums does, so debsums can verify the install.
  (cd $P && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs -d '\n' md5sum) > $P/DEBIAN/md5sums
  chmod 0644 $P/DEBIAN/md5sums
  fakeroot dpkg-deb --build $P ${P}_${VER}_i386.deb >/dev/null
done
ls -la *.deb; md5sum *.deb
for d in *.deb; do dpkg-deb -I "$d" md5sums >/dev/null || { echo "no md5sums in $d"; exit 1; }; done
