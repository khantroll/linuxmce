-- SYS-3 2026-12-06: RECONSTRUCTED pluto_myth schema (deviation).
-- Original came from sqlCVS repository "myth" (myth.sqlcvs, dumped at build time from the
-- private myth_sqlcvs DB on schema.linuxmce.org; see pluto_main.Package 134 Package_Directory_File
-- and src/database/mkr_postinst_pluto_myth.sh). That dump is not in the GitHub mirrors or the archive.
-- Columns inferred from every pluto_myth reference in linuxmce.git@cfbaf7bb
-- (src/MythTV_PlugIn/MythTV_PlugIn.cpp lines ~1387, 2688, 2702, 2911, 3080-3097): only table Picture,
-- columns EK_Picture, chanid, seriesid, programid. Types follow mythconverg 0.23 (channel.chanid int,
-- program.seriesid/programid varchar(64)) and pluto_media.Picture.PK_Picture int. psc_* columns follow
-- the sqlCVS convention so a later real import can replace this table.
CREATE DATABASE IF NOT EXISTS pluto_myth;
USE pluto_myth;
CREATE TABLE IF NOT EXISTS `Picture` (
  `EK_Picture` int(11) NOT NULL,
  `chanid` int(10) unsigned DEFAULT NULL,
  `seriesid` varchar(64) DEFAULT NULL,
  `programid` varchar(64) DEFAULT NULL,
  `psc_id` int(11) DEFAULT NULL,
  `psc_batch` int(11) DEFAULT NULL,
  `psc_user` int(11) DEFAULT NULL,
  `psc_frozen` tinyint(1) DEFAULT '0',
  `psc_mod` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `psc_restrict` int(11) DEFAULT NULL,
  KEY `chanid` (`chanid`), KEY `seriesid` (`seriesid`), KEY `programid` (`programid`), KEY `EK_Picture` (`EK_Picture`)
) ENGINE=MyISAM DEFAULT CHARSET=utf8;
