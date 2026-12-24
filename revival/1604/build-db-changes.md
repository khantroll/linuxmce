# Build database changes for xenial (not in git)

MakeRelease reads package dependencies from the local sqlCVS databases. The 14.04 build databases are described in ../1404/build-db-changes.md. For the 16.04 build, the xenial rows (Distro 23, "Ubuntu Xenial") were changed on LMCE-build-1604 (items 161, 162 and 167):

- Corrected xenial dependency names in main_sqlcvs_utf8, tables Package_Source and Package_Source_Compat: 14 renames (for example libmysqlclient18 to libmysqlclient20, php5-* to php7.0-*, libtiff4-dev to libtiff5-dev, bluez-utils to bluez, libgsoap4 to libgsoap8), added libwxgtk3.0-0v5, added xenial rows for 17 packages whose names did not change, and dropped xenial rows for libsvga1/-dev, libxp6/-dev and libmyodbc, which are not in xenial. Row counts: Package_Source 4083 to 4098, Package_Source_Compat 6638 to 6651. Backup: /var/lmce-build/backup/pkgsource-pre-xenial-20261222.sql.
- Gave the new rows psc_id values above the existing maximum, in primary-key order, in both main_sqlcvs_utf8 and main_sqlcvs_ubuntu, and raised psc_dce_tables.last_psc_id to match. Without psc_id the sqlCVS dump in build-maindebs stopped with "Missing psc_id". Backups: /var/lmce-build/backup/main_sqlcvs_utf8-pkgsrc-pre-pscid-20261222.sql.gz and main_sqlcvs_ubuntu-pkgsrc-pre-pscid-20261222.sql.gz.

MakeRelease silently drops dependencies that have no row for the distro, so these rows decide which dependencies the 16.04 packages get. LinuxMCE packages that had trusty rows but no xenial rows (qOrbiter, nvidia drivers, dpms, libcec3, diskless-debootstrap-image and others) were left as upstream had them.

These database changes are not in git. To reproduce the build, the databases have to be exported from LMCE-build-1604 or the changes above applied again.
