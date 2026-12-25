#!/bin/bash

. /usr/pluto/bin/Utils.sh
. /usr/pluto/bin/Config_Ops.sh || :

/usr/pluto/bin/Debug_LogKernelModules.sh "$0" || :

#enable MySQL networking
if [[ -e /etc/mysql/mysql.conf.d/mysqld.cnf ]] ; then
	MyCnf=/etc/mysql/mysql.conf.d/mysqld.cnf
else
	MyCnf=/etc/mysql/my.cnf
fi
DefTableType=innodb
if ! BlacklistConfFiles "$MyCnf" ;then
	if [ ! -e "${MyCnf}.pbackup" ] ;then
		cp "$MyCnf" "$MyCnf".pbackup || :
	fi
	sed -i "s/^skip-networking/#skip-networking/; s/^skip-innodb/#skip-innodb/;" "$MyCnf"
	sed -i 's/^bind-address.*$/bind-address=0.0.0.0/; s/\(^log.*=.*$\)/#\1/g' "$MyCnf"
	sed -i 's/^expire_logs_days/#expire_logs_days/g' "$MyCnf"
	grep -q '^skip-name-resolve' "$MyCnf" || sed -i 's/^\[mysqld\].*$/[mysqld]\nskip-name-resolve/g' "$MyCnf"

	cat <<-EOF > /etc/mysql/conf.d/lmce.cnf
		[mysqld]
		# Make sure we have a UTF-8 functioning system
		init_connect='SET NAMES utf8; SET collation_connection = utf8_general_ci;' # Set UTF8 for connection
		character-set-server=utf8
		collation-server=utf8_general_ci
		skip-character-set-client-handshake  # Tells to server to ignore client's charset for connetion
		skip-name-resolve
		skip-external-locking
		innodb-flush-log-at-trx-commit = 2
		bind-address=0.0.0.0
		# MySQL 5.7 (16.04) defaults to strict mode with ONLY_FULL_GROUP_BY; LinuxMCE queries were written for the permissive mode of MySQL 5.5 (14.04)
		sql_mode=""
		EOF

	if mysqld --version 2>/dev/null | grep -qE 'Ver 8\.'; then
		cat <<-EOF >> /etc/mysql/conf.d/lmce.cnf
		default-authentication-plugin=mysql_native_password
		skip-log-bin
		EOF
	else
		cat <<-EOF >> /etc/mysql/conf.d/lmce.cnf
		query_cache_limit=16M
		query_cache_size=128M
		# MySQL 5.7 (16.04) turned the cache off by default; LinuxMCE startup makes thousands of small queries
		query_cache_type=1
		EOF
	fi

	# Restart MySQL first so /etc/mysql/conf.d/lmce.cnf (sql_mode="") is active on MySQL 5.7+
	service mysql restart

	Q="CREATE USER IF NOT EXISTS 'root'@'127.0.0.1' IDENTIFIED BY '';"
	mysql $MYSQL_DB_CRED -e "$Q"
	Q="GRANT ALL PRIVILEGES ON pluto_main.* to 'root'@'127.0.0.1';"
	mysql $MYSQL_DB_CRED -e "$Q"
	Q="FLUSH PRIVILEGES;"
	mysql $MYSQL_DB_CRED -e "$Q"
fi
