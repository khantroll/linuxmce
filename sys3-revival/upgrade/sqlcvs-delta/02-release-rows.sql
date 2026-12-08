-- 02-release-rows.sql: release reference rows the 14.04 (trusty) build needs.
-- Run after 01-schema.sql. Applied rows get new psc_id values (max+1, ...) so sqlCVS-style dumps keep
-- them; psc_batch/psc_user stay NULL (no sqlCVS server exists to issue a batch).
--
-- Evidence (linuxmce/linuxmce ad6fca0e0c, 2016-02-13):
-- * IDs and names: src/pluto_main/Define_Distro.h, Define_OperatingSystem.h, Define_RepositorySource.h.
-- * src/Ubuntu_Helpers_NoHardcode/build-scripts/build-maindebs.sh: trusty builds run
--   MakeRelease -o 21 (Distro) -r 25 (RepositorySource); precise 20/25, xenial 23, raspbian jessie 22.
--   The same script renames Version row 1 to 2.0.0.47.<yymmdd><rev>, so NO new Version row is needed.
-- * src/MakeRelease/MakeRelease.cpp: dependencies are looked up under RepositorySource
--   20,21,1,5,24,29,25,27; source 25 is built like 21 (CreateSource_PlutoDebian). MakeRelease
--   follows Package_Source -> RepositorySource -> FK_RepositoryType, so a Package_Source row pointing at
--   a missing RepositorySource would dereference NULL.
-- * src/NewMD_interactor/disked/90_start_interactor.sh and src/BootScripts/linuxmce: 20 Precise,
--   21 Trusty, 22 Raspbian Jessie, 23 Xenial.
-- * URLs: 24 = same archive as 20; 25 = same repo as 21 (the recovered trusty index came from
--   deb.linuxmce.org); 27 "deb http://debian.slimdevices.com/ stable" and 28 "deb file:/usr/pluto/deb-cache"
--   from 2016 scripts; 29 security.ubuntu.com from 2016 scripts. 26 (VideoLAN) and 30 (yavdr PPA): no
--   surviving URL, so no URL row (ConfirmDependencies handles a source without URLs).
-- Column values not recorded anywhere (Installer, InstallerURL, flags) copy the nearest existing row:
-- Ubuntu distros copy 18 Lucid, Raspbian Jessie copies 19 Raspian Wheezy. FK_OperatingSystem stays 1
-- (Linux) like every existing Linux distro so that OS-level compat rows keep matching; 4 "Ubuntu
-- Linux" is added because the 2016 code defines it, but nothing found in the code depends on it.
SET NAMES utf8;
USE main_sqlcvs_utf8;
START TRANSACTION;

-- Operating system 4
INSERT INTO OperatingSystem (PK_OperatingSystem, Description, Define, psc_id)
SELECT 4, 'Ubuntu Linux', NULL, IFNULL(MAX(psc_id),0)+1 FROM OperatingSystem;

-- Distros 20-23
INSERT INTO Distro (PK_Distro, Description, Define, FK_OperatingSystem, Installer, KickStartCD, Binaries,
  SourceCode, Confirmed, Core, MediaDirector, Orbiter, InstallerURL, psc_id)
SELECT n.id, n.descr, NULL, s.FK_OperatingSystem, s.Installer, s.KickStartCD, s.Binaries, s.SourceCode,
  s.Confirmed, s.Core, s.MediaDirector, s.Orbiter, s.InstallerURL, (SELECT MAX(psc_id) FROM Distro) + n.seq
FROM (SELECT 20 id, 'Ubuntu Precise' descr, 18 src, 1 seq UNION ALL
      SELECT 21, 'Ubuntu Trusty', 18, 2 UNION ALL
      SELECT 22, 'Raspbian Jessie', 19, 3 UNION ALL
      SELECT 23, 'Ubuntu Xenial', 18, 4) n
JOIN Distro s ON s.PK_Distro = n.src;

-- Repository sources 24-30 (all package repositories, type 1)
INSERT INTO RepositorySource (PK_RepositorySource, FK_OperatingSystem, FK_Distro, FK_RepositoryType,
  Description, Define, Instructions, psc_id)
SELECT n.id, 1, NULL, 1, n.descr, NULL, NULL, (SELECT MAX(psc_id) FROM RepositorySource) + n.seq
FROM (SELECT 24 id, 'Ubuntu Mirrors' descr, 1 seq UNION ALL
      SELECT 25, 'Ubuntu LinuxMCE Addons', 2 UNION ALL
      SELECT 26, 'VideoLAN Organization', 3 UNION ALL
      SELECT 27, 'Slimdevices', 4 UNION ALL
      SELECT 28, 'Local debcache', 5 UNION ALL
      SELECT 29, 'Ubuntu Security', 6 UNION ALL
      SELECT 30, 'yavdr Ubuntu PPA', 7) n;

-- URLs for the sources with surviving evidence
INSERT INTO RepositorySource_URL (FK_RepositorySource, FK_Country, URL, psc_id)
SELECT n.rs, NULL, n.url, (SELECT MAX(psc_id) FROM RepositorySource_URL) + n.seq
FROM (SELECT 24 rs, 'deb http://archive.ubuntu.com/ubuntu/' url, 1 seq UNION ALL
      SELECT 25, 'deb http://deb.linuxmce.org/ubuntu', 2 UNION ALL
      SELECT 27, 'deb http://debian.slimdevices.com/ stable', 3 UNION ALL
      SELECT 28, 'deb file:/usr/pluto/deb-cache', 4 UNION ALL
      SELECT 29, 'deb http://security.ubuntu.com/ubuntu/', 5) n;

COMMIT;
