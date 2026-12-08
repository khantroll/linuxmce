-- 01-schema.sql: bring main_sqlcvs_utf8 (10.04 seed) to the 2016 / 14.04-build table layout.
-- Source of truth: sql2cpp-generated src/pluto_main/Table_*.cpp at linuxmce/linuxmce ad6fca0e0c
-- (2016-02-13). The generated code reads "select * from <Table>" by position (row[N]), so column
-- ORDER must match 2016 exactly; every ADD below uses AFTER/FIRST for that reason.
-- Type mapping used (sql2cpp): long int -> int(11); string(N) -> varchar(N);
-- string(65535) -> text; string(16777215) -> mediumtext; string(-1) -> longtext.
-- Defaults and NULL-ability from each table's SetDefaultValues().
-- Idempotence: NOT idempotent. Run once on a seed at snapshot sqlcvs-seed-1004-loaded. Verify
-- with tools/compare_layout.py layout-2016.tsv <information_schema dump>: no output = match.
-- Applied 2026-12-08 on LMCE-build-1404 (Revival Log item 54): 0 errors, 0 diffs.
SET NAMES utf8;
USE main_sqlcvs_utf8;

-- 1. Missing table (2016 Table_Package_Version.cpp): which packages belong to which release.
CREATE TABLE `Package_Version` (
  `FK_Package` int(11) NOT NULL DEFAULT '0',
  `FK_Version` int(11) NOT NULL DEFAULT '0',
  `Comments` longtext,
  `psc_id` int(11) DEFAULT NULL,
  `psc_batch` int(11) DEFAULT NULL,
  `psc_user` int(11) DEFAULT NULL,
  `psc_frozen` tinyint(1) DEFAULT '0',
  `psc_mod` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `psc_restrict` int(11) DEFAULT NULL,
  PRIMARY KEY (`FK_Package`,`FK_Version`),
  UNIQUE KEY `psc_id` (`psc_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

-- 2. Firewall: 9 new columns, SourcePort/DestinationPort become strings (port lists/ranges).
ALTER TABLE `Firewall`
  ADD COLUMN `Place` int(11) NOT NULL DEFAULT '0' AFTER `PK_Firewall`,
  ADD COLUMN `Matchname` text AFTER `Place`,
  ADD COLUMN `IntIF` varchar(8) DEFAULT NULL AFTER `Matchname`,
  ADD COLUMN `ExtIF` varchar(8) DEFAULT NULL AFTER `IntIF`,
  MODIFY COLUMN `SourcePort` varchar(10) DEFAULT NULL,
  MODIFY COLUMN `DestinationPort` varchar(25) NOT NULL DEFAULT '0',
  ADD COLUMN `Disabled` int(11) NOT NULL DEFAULT '0' AFTER `RuleType`,
  ADD COLUMN `Offline` int(11) NOT NULL DEFAULT '0' AFTER `Disabled`,
  ADD COLUMN `RPolicy` text AFTER `Offline`,
  ADD COLUMN `Description` text AFTER `RPolicy`,
  ADD COLUMN `Bantime` int(11) NOT NULL DEFAULT '0' AFTER `Description`;

-- 3. InstallWizard_Distro: required device template per wizard step/distro.
ALTER TABLE `InstallWizard_Distro`
  ADD COLUMN `FK_DeviceTemplate_Required` int(11) DEFAULT NULL AFTER `FK_Distro`;

-- 4. Users: VPN fields.
ALTER TABLE `Users`
  ADD COLUMN `Use_VPN` int(11) NOT NULL DEFAULT '0' AFTER `RequirePinToSelect`,
  ADD COLUMN `VPN_Ip` varchar(15) NOT NULL DEFAULT '0' AFTER `Use_VPN`,
  ADD COLUMN `Connect_to` varchar(4) NOT NULL DEFAULT '' AFTER `VPN_Ip`;

-- 5. Widened columns. `Define` feeds the generated *_CONST names; 2016 names are longer.
ALTER TABLE `CommMethod` MODIFY COLUMN `Define` varchar(20) DEFAULT NULL;
ALTER TABLE `DesignObj` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `DesignObjType` MODIFY COLUMN `Define` varchar(30) NOT NULL;
ALTER TABLE `DeviceCategory` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `Directory` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `Distro` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `Effect` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `EffectType` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `MediaType` MODIFY COLUMN `Define` varchar(50) DEFAULT NULL;
ALTER TABLE `OperatingSystem` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `PackageType` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `ParameterType` MODIFY COLUMN `Define` varchar(20) NOT NULL;
ALTER TABLE `Pipe` MODIFY COLUMN `Define` varchar(50) DEFAULT NULL;
ALTER TABLE `PnpLevel` MODIFY COLUMN `Define` varchar(255) DEFAULT NULL;
ALTER TABLE `PnpProtocol` MODIFY COLUMN `Define` varchar(20) DEFAULT NULL;
ALTER TABLE `RepositoryType` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `Screen` MODIFY COLUMN `Define` varchar(40) DEFAULT NULL;
ALTER TABLE `Size` MODIFY COLUMN `Define` varchar(50) DEFAULT NULL;
ALTER TABLE `StabilityStatus` MODIFY COLUMN `Define` varchar(30) NOT NULL;
ALTER TABLE `Template` MODIFY COLUMN `Define` varchar(255) DEFAULT NULL;
ALTER TABLE `UI` MODIFY COLUMN `Define` varchar(30) DEFAULT NULL;
ALTER TABLE `Version` MODIFY COLUMN `VersionName` varchar(40) NOT NULL;
