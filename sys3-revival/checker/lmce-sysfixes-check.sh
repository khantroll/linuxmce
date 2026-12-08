#!/bin/bash
# lmce-sysfixes-check.sh - READ-ONLY check that every SYS-3 revival fix is still in place.
# Run on the LinuxMCE 10.04 core as root:  sudo /usr/local/sbin/lmce-sysfixes-check.sh
# Run after any apt-get upgrade, package reinstall, MD image rebuild or LinuxMCE upgrade.
# Each line: PASS/FAIL, the Revival Log item, what was checked, and (on FAIL) how to re-apply.
# It changes nothing. Exit code = number of FAILs.
# Maintained by Systems Admin (OMB). Revival Log: Google Doc "LinuxMCE Revival Log". v8 2026-12-07 (sys3.14).
# Note: pluto-website-admin md5sums list var/www/lmce-admin/grabcoverart.sh, which its own postinst moves to /usr/pluto/bin; ignored.

FAILS=0
MD_ROOT=${MD_ROOT:-/usr/pluto/diskless/33}   # override: sudo MD_ROOT=/usr/pluto/diskless/<N> lmce-sysfixes-check.sh
pass() { printf 'PASS  %-9s %s\n' "$1" "$2"; }
fail() { printf 'FAIL  %-9s %s\n      -> %s\n' "$1" "$2" "$3"; FAILS=$((FAILS+1)); }
chk()  { # chk ITEM "description" "fix hint" command...
	local item=$1 desc=$2 hint=$3; shift 3
	if "$@" >/dev/null 2>&1; then pass "$item" "$desc"; else fail "$item" "$desc" "$hint"; fi
}
sql() { mysql -N pluto_main -e "$1" 2>/dev/null; }
pkgver() { dpkg-query -W -f='${Status} ${Version}' "$1" 2>/dev/null | sed -n 's/^install ok installed //p'; }
haspkg() { local v; v=$(pkgver "$1"); [[ "$v" == *"$2"* ]]; }

[[ $EUID -eq 0 ]] || { echo "Run as root (sudo)."; exit 99; }
echo "== LinuxMCE SYS-3 fix check on $(hostname) at $(date '+%F %T %Z') =="

# --- Access / base system (session 1, 2026-12-06) ---
chk S1-sudo  "linuxmce passwordless sudo (TEST VM ONLY)" "append 'linuxmce ALL=(ALL) NOPASSWD: ALL' as LAST line of /etc/sudoers via visudo" \
	grep -q '^linuxmce ALL=(ALL) NOPASSWD: ALL' /etc/sudoers
chk S1-fw    "Firewall table: core_input tcp 22 from 10.0.2.0/24" "INSERT Firewall row (or web admin > Advanced > Network > Firewall Rules), run Network_Firewall.sh" \
	test -n "$(sql "SELECT 1 FROM Firewall WHERE RuleType='core_input' AND SourcePort=22 AND SourceIP='10.0.2.0/24'")"
chk S1-fw    "iptables INPUT accepts ssh from 10.0.2.0/24" "/usr/pluto/bin/Network_Firewall.sh" \
	bash -c "iptables -S INPUT | grep -q -- '-s 10.0.2.0/24 -p tcp -m tcp --dport 22 -j ACCEPT'"
chk S1-apt   "sources.list uses old-releases for lucid" "restore /root/sysfixes-bak/apt-20261206 layout (old-releases lucid, -updates, -security)" \
	grep -q '^deb http://old-releases.ubuntu.com/ubuntu lucid ' /etc/apt/sources.list
chk S1-apt   "sources.list keeps local deb-cache" "add 'deb file:/usr/pluto/deb-cache ./' to /etc/apt/sources.list" \
	grep -q '^deb file:/usr/pluto/deb-cache ./' /etc/apt/sources.list

# --- Rebuilt MythTV packages (session 1 sec. B, Item 3+4) ---
for p in pluto-mythtv-plugin lmce-mythtv-scripts lmce-windowutils; do
	chk MythTV "$p is the +sys3 rebuild ($(pkgver $p))" "apt-get install $p (from /usr/pluto/deb-cache)" haspkg $p '+sys3'
done
chk MythTV "pluto-mythtv-player is +sys3.2 ($(pkgver pluto-mythtv-player))" "apt-get install pluto-mythtv-player  (Item 17; +sys3.2 = reconnect/backoff/stop fix)" \
	haspkg pluto-mythtv-player '+sys3.2'
chk MythTV "pluto_myth.Picture table exists (reconstructed)" "apt-get install --reinstall pluto-mythtv-plugin (+sys3.cfbaf7bb.5 postinst creates it), or import pluto_myth-reconstructed.sql (F5)" \
	test -n "$(mysql -N -e 'SHOW TABLES IN pluto_myth LIKE "Picture"' 2>/dev/null)"
chk Item17 "core MythTV Player device 32 enabled" "UPDATE Device SET Disabled=0 WHERE PK_Device=32; quick reload router" \
	test "$(sql 'SELECT Disabled FROM Device WHERE PK_Device=32')" = 0
chk Item17 "MythTV_Player -d 32 process running" "check /var/log/pluto/32_MythTV_Player.log; reload router" \
	pgrep -f 'MythTV_Player -d 32'

# --- Boot scripts / launch manager packaged as +sys3.3 (Items 11, 2, 5, 14) ---
chk Item18 "pluto-boot-scripts is +sys3.10 = sys3.4 fixes + F13 postinst + F18 sambahelper + F19 passdb ($(pkgver pluto-boot-scripts))" "apt-get install pluto-boot-scripts (deb-cache)" haspkg pluto-boot-scripts '+sys3.10'
chk Item18 "pluto-website-admin is +sys3.4 ($(pkgver pluto-website-admin))" "apt-get install pluto-website-admin (deb-cache)" haspkg pluto-website-admin '+sys3.4'
chk Item18 "Timezone_Detect.sh keeps stored location (SYS-3.4 fix)" "reinstall pluto-boot-scripts +sys3.4" \
	grep -q 'SYS-3.4: the detected city differs' /usr/pluto/bin/Timezone_Detect.sh
chk Item18 "web admin location save writes Installation.FK_City" "reinstall pluto-website-admin +sys3.4" \
	grep -q 'FK_Country=?,FK_City=?' /var/www/lmce-admin/operations/users_settings/installationSettings.php
chk Item14 "lmce-launch-manager is +sys3.3 ($(pkgver lmce-launch-manager))" "apt-get install lmce-launch-manager (deb-cache)" haspkg lmce-launch-manager '+sys3.3'
for p in pluto-boot-scripts lmce-launch-manager pluto-website-admin; do
	chk Item14 "$p files match dpkg md5sums" "apt-get install --reinstall $p" \
		bash -c "cd / && md5sum -c --quiet /var/lib/dpkg/info/$p.md5sums 2>&1 | grep FAILED | grep -v grabcoverart.sh | grep -q . && exit 1 || exit 0"
done
chk Item2    "Restart_MythBackend.sh has restart||start (Upstart) fix" "reinstall pluto-boot-scripts +sys3.3" \
	grep -q 'service mythtv-backend restart >/dev/null 2>&1 || service mythtv-backend start' /usr/pluto/bin/Restart_MythBackend.sh
chk Item11   "SetupUsers_Homes.sh restores shadow 640 after rewrite" "reinstall pluto-boot-scripts +sys3.3" \
	grep -q 'SYS-3 2026-12-07: mv leaves shadow 0644' /usr/pluto/bin/SetupUsers_Homes.sh
chk Item11   "core /etc/shadow is 640 root:shadow" "chown root:shadow /etc/shadow; chmod 640 /etc/shadow" \
	test "$(stat -c '%a %U:%G' /etc/shadow)" = "640 root:shadow"
chk Item5    "LMCE_Launch_Manager is the DBResult NULL-fix build" "reinstall lmce-launch-manager +sys3.3" \
	test "$(md5sum < /usr/pluto/bin/LMCE_Launch_Manager | cut -d' ' -f1)" = f6ff59a55b91bbab6951213f619b6853
chk Item14   "pluto.conf PlutoVersion (info) = $(sed -n 's/^PlutoVersion *= *//p' /etc/pluto.conf)" "-" true

# --- /bin/sh (Item 15) ---
chk Item15 "/bin/sh -> bash" "echo 'dash dash/sh boolean false' | debconf-set-selections; dpkg-reconfigure -f noninteractive dash" \
	test "$(readlink /bin/sh)" = bash
chk Item15 "debconf dash/sh = false" "echo 'dash dash/sh boolean false' | debconf-set-selections" \
	bash -c "debconf-show dash | grep -q 'dash/sh: false'"
chk F13    "/bin/sh diverted by bash (bash/dash updates do not collide on /bin/sh)" "apt-get install --reinstall pluto-boot-scripts (+sys3.8, F13)" \
	test "$(dpkg-divert --listpackage /bin/sh)" = bash

# --- Samba helper account (F18) ---
chk F18   "sambahelper is a system account (UID < 1000): $(getent passwd sambahelper | cut -d: -f1,3)" "apt-get install pluto-boot-scripts (+sys3.9), then /usr/pluto/bin/SetupUsers_Homes.sh (also runs at boot)" \
	bash -c 'u=$(getent passwd sambahelper | cut -d: -f3); [[ -n "$u" && "$u" -lt 1000 ]]'
chk F18   "smbpasswd sambahelper UID = its Unix UID (Samba can map it; no 'smbpasswd database is corrupt')" "/usr/pluto/bin/SetupUsers_Homes.sh (pluto-boot-scripts +sys3.9)" \
	bash -c 'test "$(awk -F: '"'"'$1=="sambahelper"{print $2}'"'"' /etc/samba/smbpasswd)" = "$(id -u sambahelper)"'
chk F19   "Samba reads /etc/samba/smbpasswd (passdb backend = smbpasswd)" "Network_Setup.sh sets it on the core; SetupUsers_Homes.sh (pluto-boot-scripts +sys3.10) adds it when missing" \
	bash -c "testparm -sv 2>/dev/null | grep -q '^[[:space:]]*passdb backend = smbpasswd'"
chk F20   "pluto-storage-devices is +sys3.11: StorageDevices_DVD.sh remounts a shared disc when its ID is empty or the dir is unmounted ($(pkgver pluto-storage-devices))" "apt-get install pluto-storage-devices (deb-cache)" \
	bash -c "[[ '$(pkgver pluto-storage-devices)' == *'+sys3.11'* ]] && grep -q 'SYS-3.11 F20' /usr/pluto/bin/StorageDevices_DVD.sh"
chk F21   "pluto-std-plugins is +sys3.12: Media_Plugin ignores Media Inserted from a device the router does not know instead of crashing DCERouter ($(pkgver pluto-std-plugins))" "apt-get install pluto-std-plugins (deb-cache); reload the router" 	bash -c "[[ '$(pkgver pluto-std-plugins)' == *'+sys3.12'* ]] && grep -aq 'SYS-3.12 F21' /usr/pluto/bin/Media_Plugin.so"

# --- NFS / clock (Items 3, 4) ---
chk Item4 "NEED_IDMAPD is yes or empty (empty = Lucid autodetect; /etc/exports present -> idmapd starts)" "set NEED_IDMAPD=yes or leave it empty, never 'no' (F11)" \
	bash -c "grep -qE '^NEED_IDMAPD=(yes)?\$' /etc/default/nfs-common && grep -q '^[[:space:]]*/' /etc/exports"
chk Item4 "idmapd running" "start idmapd" bash -c "status idmapd | grep -q start/running"
chk Item3 "ntpd has a selected peer" "service ntp restart; check ntpq -pn" bash -c "ntpq -pn | grep -q '^\*'"

# --- Location (Item 16) ---
chk Item16 "Installation City/State/FK_Country/FK_City all set ($(sql "SELECT CONCAT_WS('/',City,State,FK_Country,FK_City) FROM Installation WHERE PK_Installation=1"))" \
	"UPDATE Installation SET City=..,State=..,FK_Country=..,FK_City=<PK_City> (web admin does not write FK_City)" \
	test -n "$(sql "SELECT 1 FROM Installation WHERE PK_Installation=1 AND City<>'' AND State<>'' AND FK_Country>0 AND FK_City>0")"
chk Item16 "Timezone_Detect.sh last boot found location set (no reset)" "set FK_City (see Item 16); check /var/log/pluto/timezone.log" \
	bash -c "tail -n 1 /var/log/pluto/timezone.log | grep -q '^( [1-9][0-9]* ) ( [1-9][0-9]* ) ( [^)]*[^ )][^)]* ) ( [^ )]'"

# --- MD image hooks (mce-diskless-tools) ---
chk F22 "files.d/nis-client uses 'sed -r -i' (upstream 'sed -ir' never deleted 4-digit-UID accounts and left passwd.<pid>r files)" "apt-get install mce-diskless-tools (+sys3.13, F22)" \
	bash -c "! grep -qE '^[[:space:]]*sed -ir' /usr/pluto/bin/files.d/nis-client && grep -qE '^[[:space:]]*sed -r -i' /usr/pluto/bin/files.d/nis-client"

# --- MythTV nightly guide update (F23) ---
chk F23 "MythTvCommon.sh: nightly guide update does not wait forever when the initial guide download never ran ($(pkgver pluto-mythtv-plugin))" "apt-get install pluto-mythtv-plugin (+sys3.cfbaf7bb.14, F23)" 	bash -c "grep -q 'SYS-3.14, F23' /usr/pluto/bin/MythTvCommon.sh && ! grep -A1 '^function WaitUntilMythTvInitialRunXMinutesOld' /usr/pluto/bin/MythTvCommon.sh | grep -q 'STARTTIME=.date'"

# --- Local repository ---
for p in pluto-mythtv-player pluto-boot-scripts lmce-launch-manager pluto-mythtv-plugin pluto-website-admin pluto-storage-devices pluto-std-plugins mce-diskless-tools; do
	v=$(pkgver $p)
	chk Repo "deb-cache index carries $p $v" "cd /usr/pluto/deb-cache && dpkg-scanpackages -m . /dev/null | tee Packages | gzip -c > Packages.gz" \
		bash -c "zcat /usr/pluto/deb-cache/Packages.gz | grep -A1 -x 'Package: $p' | grep -qx 'Version: $v'"
done

# --- Media Director image (moon33) ---
if [[ -d $MD_ROOT/etc ]]; then
	CORE_MYTH="$(getent passwd mythtv | cut -d: -f3):$(getent group mythtv | cut -d: -f3)"
	chk MD-UID "MD image mythtv UID:GID matches core ($CORE_MYTH)" "cd /usr/pluto/bin/files.d && ./mythtv-fix --root $MD_ROOT --device <MD device> (mce-diskless-tools +sys3.6/+sys3.7, F7; also runs from Diskless_Setup.sh: new MD, internal IP change, MD rename, restore)" \
		bash -c "test \"\$(awk -F: '\$1==\"mythtv\"{print \$3\":\"\$4}' $MD_ROOT/etc/passwd)\" = '$CORE_MYTH' && grep -q '^mythtv:x:${CORE_MYTH#*:}:' $MD_ROOT/etc/group"
	chk F17    "MD image: no local account below the NIS include line (+...) except pluto_* (SetupUsers_Homes.sh re-adds those; NIS serves them too)" "cd /usr/pluto/bin/files.d && ./nis-client --root $MD_ROOT --device <MD device> --template <tpl> (mce-diskless-tools +sys3.7, F17)" \
		bash -c "for f in passwd shadow group; do awk '/^[+]:*\$/{p=1;next} p && !/^pluto_/{b=1} END{exit b}' $MD_ROOT/etc/\$f || exit 1; done"
	chk F22    "MD image /etc has no stray passwd.<pid>r files from the old nis-client" "move $MD_ROOT/etc/*.<digits>r to a backup folder (harmless leftovers)" \
		bash -c "! ls $MD_ROOT/etc | grep -qE '^(passwd|shadow|group)\.[0-9]+r\$'"
	chk Item2  "MD image /etc/shadow is 640 root:shadow" "chgrp shadow + chmod 640 $MD_ROOT/etc/shadow" \
		test "$(stat -c '%a %U:%G' $MD_ROOT/etc/shadow)" = "640 root:shadow"
	for p in pluto-mythtv-player pluto-boot-scripts lmce-launch-manager pluto-storage-devices; do
		mv_=$(chroot $MD_ROOT dpkg-query -W -f='${Version}' $p 2>/dev/null)
		case $p in pluto-mythtv-player) want='+sys3.2';; pluto-boot-scripts) want='+sys3.10';; pluto-storage-devices) want='+sys3.11';; *) want='+sys3.3';; esac
		chk MD-pkg "MD image $p ${mv_:-not installed} has $want" "on MD: apt-get install $p" bash -c "[[ '$mv_' == *'$want'* ]]"
	done
	chk Item15 "MD image /bin/sh -> bash" "on MD: debconf dash/sh=false + dpkg-reconfigure dash" test "$(readlink $MD_ROOT/bin/sh)" = bash
	chk F13    "MD image /bin/sh diverted by bash, debconf dash/sh = false" "on MD: apt-get install --reinstall pluto-boot-scripts (+sys3.8, F13)" \
		bash -c "test \"\$(chroot $MD_ROOT dpkg-divert --listpackage /bin/sh)\" = bash && LC_ALL=C chroot $MD_ROOT debconf-show dash 2>/dev/null | grep -q 'dash/sh: false'"
	chk F11    "MD image will start idmapd (NEED_IDMAPD not 'no' and nfs4 mounts in fstab -> Lucid autodetect)" "on MD: set NEED_IDMAPD=yes or empty in /etc/default/nfs-common" \
		bash -c "! grep -q '^NEED_IDMAPD=no' $MD_ROOT/etc/default/nfs-common && grep -q '[[:space:]]nfs4[[:space:]]' $MD_ROOT/etc/fstab"
	chk F18    "MD image sambahelper is a system account (UID < 1000; 1000+ belong to core users via NIS): $(awk -F: '$1=="sambahelper"{print $1":"$3}' $MD_ROOT/etc/passwd)" "on MD: apt-get install pluto-boot-scripts (+sys3.9) and reboot (SetupUsers_Homes.sh fixes it at boot)" \
		bash -c "u=\$(awk -F: '\$1==\"sambahelper\"{print \$3}' $MD_ROOT/etc/passwd); [[ -n \"\$u\" && \"\$u\" -lt 1000 ]]"
	chk F19    "MD image smb.conf sets passdb backend = smbpasswd (else Samba 3.4 defaults to tdbsam and ignores smbpasswd; the core cannot mount the MD's Optical_*\$ share)" "on MD: apt-get install pluto-boot-scripts (+sys3.10) and reboot (SetupUsers_Homes.sh adds it at boot)" \
		grep -q '^[[:space:]]*passdb backend = smbpasswd' $MD_ROOT/etc/samba/smb.conf
fi

echo "== $FAILS failure(s) =="
exit $FAILS
