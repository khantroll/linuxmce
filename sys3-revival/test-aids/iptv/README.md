# IPTV test tuner (MythTV 0.23 Network Recorder)

A software "tuner" for testing LinuxMCE's MythTV features (recording, Live TV,
scheduling, the save-to-LinuxMCE user job) in a VM with no capture card.
Set up on the core 2026-12-07 (Revival Log item 36). Not part of a normal install.

## What it is

- The core's MythTV is 0.23 (`0.23.0+fixes24158`, built `using_iptv`). Its IPTV
  card type is `FREEBOX`, shown in mythtv-setup as "Network Recorder". The card's
  `videodevice` is the URL of an M3U playlist, downloaded over HTTP when the
  backend starts. Entries are `#EXTINF:0,<channum> - <name>` followed by a
  `udp://`, `rtp://`, `rtsp://` or file stream URL. HTTP/HLS stream URLs are not
  supported before MythTV 0.27.
- `lmce-iptv-teststream.sh` loops an MPEG-2/MP2 transport stream to
  `udp://127.0.0.1:1234` with ffmpeg `-re` (real-time rate).
- `test.m3u` is served from `/var/www/lmce-iptv-test/test.m3u`.
- `iptv-test-tuner.sql` adds the video source, card, input and one channel,
  and has the removal statements.
- `tv_grab_lmce_test` is an XMLTV grabber that makes up guide listings for the
  test channel (XMLTV id `lmce-test-1.iptv.local`): 30-minute programs from
  midnight, cycling "LMCE Test News", "Weather", "Movie" and "Sports", each with
  a unique subtitle (its date and time) so recording rules see new episodes.
  No network access. It answers `--capabilities` with `baseline`, so
  mythfilldatabase calls it once per day with `--days 1 --offset N`.

## Install (core)

    mkdir -p /var/lib/lmce-iptv-test /var/www/lmce-iptv-test
    ffmpeg -i <any clip> -vcodec mpeg2video -b 2500k -g 12 -acodec mp2 -ab 128k \
      -ar 48000 -ac 2 -f mpegts /var/lib/lmce-iptv-test/test.ts
    install -m755 lmce-iptv-teststream.sh /usr/local/sbin/
    cp test.m3u /var/www/lmce-iptv-test/
    setsid /usr/local/sbin/lmce-iptv-teststream.sh </dev/null >/dev/null 2>&1 &
    install -m755 tv_grab_lmce_test /usr/local/bin/
    mysql mythconverg < iptv-test-tuner.sql
    restart mythtv-backend
    mythfilldatabase --sourceid <IPTV-Test sourceid> --max-days 7

After that, LinuxMCE's nightly guide update (`MythTvDailyFillDB.sh`, started by
the backend between 02:00 and 05:00) refreshes the test guide. It needs F23
(`pluto-mythtv-plugin` +sys3.cfbaf7bb.14); before that fix the nightly update
never ran on a core whose setup wizard never did an initial guide download.

The streamer is not started at boot. Start it again after a reboot with the
`setsid` line. Stop it: `pkill -f lmce-iptv-teststream; pkill -f 'ffmpeg -re'`.

## Check

- `/var/log/mythtv/mythbackend.log` shows `IPTVChan(N): Loaded 1 channels from http://127.0.0.1/lmce-iptv-test/test.m3u`.
- A manual recording rule (`record.type=1`, `search=5`) on chanid 2001, then
  `mythbackend --resched`, gives `Started recording` / `Finished recording`,
  a `recorded` row and a file in `/home/public/data/pvr/`, jobqueue
  "Successfully Completed" for `SaveMythRecording.sh`, and a `pluto_media.File` row.
- ffprobe reports a very long duration for the recording because the
  looped clip's timestamps restart on each loop. Expected with this test source.
- Guide: `tv_validate_file` on the grabber output says `Validated ok.`; after a fill,
  `SELECT COUNT(*),MAX(endtime) FROM program WHERE chanid=<chanid>` shows 48 rows
  per day. Set up 2026-12-07 (Revival Log item 38): a full nightly run filled
  through 2026-12-28.
- Live TV: choose the TV/Live TV menu on an Orbiter and tune channel 1
  "LMCE Test 1"; the test clip plays in a loop. Owner-verified 2026-12-07 on the
  core and on MD33.

## LinuxMCE sync

`MythTV_PlugIn::CMD_Sync_Providers_and_Cards` (`src/MythTV_PlugIn/MythTV_PlugIn.cpp`)
only adds or disables cards for LinuxMCE capture-card devices. For other cards it
gives an input-less card the `LMCE-Default` source and clears `hostname` only if a
card has no input. A tuner added in mythtv-setup or by this SQL survives a sync:
verified 2026-12-07 by sending command 824 to the MythTV Plug-In device.
The recovered wiki's MythTV page (rev. 2010-06-12) also documents adding cards
and video sources by hand in mythtv-setup.
