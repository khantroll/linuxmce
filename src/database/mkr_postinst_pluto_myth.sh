echo
. /usr/pluto/bin/Config_Ops.sh || :
/usr/pluto/bin/Debug_LogKernelModules.sh "$0" || :
PROCESS="upgrade"
# Check if we have an existing install, by verifying the DeviceTemplate table exists
mysql $MYSQL_DB_CRED pluto_myth -e "Select 1"||PROCESS="install"
if [ $PROCESS = "install" ]; then
	
	(
		cd /usr/pluto/database
		if [ -f myth.sqlcvs ]; then
			/usr/pluto/bin/sqlCVS $PLUTO_DB_CRED -n -D pluto_myth -r myth import
		else
			# SYS-3: myth.sqlcvs is lost (private schema.linuxmce.org DB); create the
			# reconstructed pluto_myth.Picture table instead (Revival Log items 20, 78)
			mysql $MYSQL_DB_CRED < pluto_myth-Picture.sql
		fi
	) || exit $?
	
	/usr/pluto/bin/Debug_LogKernelModules.sh "$0" || :
	
	Q="CREATE USER IF NOT EXISTS '$MySqlUser'@'localhost' IDENTIFIED BY '$MySqlPassword'; GRANT ALL PRIVILEGES ON pluto_myth.* TO '$MySqlUser'@'localhost';"
	mysql $MYSQL_DB_CRED -e "$Q"
	
	Q="CREATE USER IF NOT EXISTS '$MySqlUser'@'127.0.0.1' IDENTIFIED BY '$MySqlPassword'; GRANT ALL PRIVILEGES ON pluto_myth.* TO '$MySqlUser'@'127.0.0.1';"
	mysql $MYSQL_DB_CRED -e "$Q"
	
	Q="FLUSH PRIVILEGES;"
	mysql $MYSQL_DB_CRED -e "$Q"
fi

