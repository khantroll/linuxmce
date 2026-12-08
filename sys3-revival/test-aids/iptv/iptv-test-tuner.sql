-- SYS-3 test aid: one MythTV 0.23 "Network Recorder" (cardtype FREEBOX) tuner with one channel.
-- Run on the master backend: mysql mythconverg < iptv-test-tuner.sql ; then: restart mythtv-backend
-- Back up first: mysqldump mythconverg videosource capturecard cardinput channel record > pre.sql
INSERT INTO videosource (name,xmltvgrabber,freqtable,useeit) VALUES ('IPTV-Test','tv_grab_lmce_test','default',0);
SET @src=LAST_INSERT_ID();
-- Playlist as a local file (2026-12-07, Revival Log item 42): an http:// URL raced Apache at boot
-- (backend starts first under Upstart; "Loaded 0 channels"). MythTV 0.23 reads file:// URLs directly.
INSERT INTO capturecard (videodevice,cardtype,hostname,defaultinput,signal_timeout,channel_timeout)
  VALUES ('file:///var/www/lmce-iptv-test/test.m3u','FREEBOX','dcerouter','MPEG2TS',1000,3000);
SET @card=LAST_INSERT_ID();
INSERT INTO cardinput (cardid,sourceid,inputname,externalcommand,tunechan,startchan,displayname,dishnet_eit,recpriority,quicktune)
  VALUES (@card,@src,'MPEG2TS','','','1','IPTV-Test',0,0,0);
INSERT INTO channel (chanid,channum,sourceid,callsign,name,xmltvid,visible,useonairguide,tvformat)
  VALUES (@src*1000+1,'1',@src,'LMCETEST1','LMCE Test 1','lmce-test-1.iptv.local',1,0,'Default');
-- Guide listings: install -m755 tv_grab_lmce_test /usr/local/bin/ ; then mythfilldatabase --sourceid <src>
-- (LinuxMCE's nightly MythTvDailyFillDB.sh refreshes it once F23 is installed).

-- Removal (keeps recordings; delete them in MythTV or LinuxMCE first if wanted):
-- SET @src=(SELECT sourceid FROM videosource WHERE name='IPTV-Test');
-- DELETE FROM channel WHERE sourceid=@src;
-- DELETE capturecard FROM capturecard JOIN cardinput USING (cardid) WHERE cardinput.sourceid=@src;
-- DELETE FROM cardinput WHERE sourceid=@src;
-- DELETE FROM videosource WHERE sourceid=@src;
-- DELETE FROM record WHERE title='SYS-3 IPTV test';
