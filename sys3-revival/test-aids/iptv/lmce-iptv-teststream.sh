#!/bin/sh
# SYS-3 test aid (2026-12-07): loop an MPEG-2 TS test clip as a UDP unicast "IPTV channel"
# for MythTV 0.23's Network Recorder (FREEBOX card type). Stop: pkill -f lmce-iptv-teststream
TS=/var/lib/lmce-iptv-test/test.ts
DEST="udp://127.0.0.1:1234?pkt_size=1316"
while true; do
  ffmpeg -re -i "$TS" -vcodec copy -acodec copy -f mpegts "$DEST" </dev/null >/dev/null 2>&1
  sleep 1
done
