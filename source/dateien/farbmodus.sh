#!/bin/bash
# Laeuft auf macOS 27 am Anmeldefenster und nach der Anmeldung.
L=/Library/Mac27-Diagnose/farbmodus.log
signal() { # sendet die Karte HDR? Feld dynamicRange im aktuellen Bildsignal: 2 HDR10, 4 und 8 Dolby, 10 HDR-Gamma
  /usr/sbin/ioreg -lw0 -r -c AMDFramebuffer 2>/dev/null | /usr/bin/sed -nE 's/.*"startup-timing" = <[0-9a-f]{150}[0-9a-f]{150}([0-9a-f]{4}).*/\1/p' | /usr/bin/grep -qE '^(0200|0400|0800|1000)$'; }
for i in 1 2 3 4 5 6; do
  a=; signal && a=signal-hdr
  r=$(/usr/bin/osascript -l JavaScript /Library/Mac27-Diagnose/farbmodus.js $a 2>&1)
  s=SDR; signal && s=HDR
  echo "$(date '+%F %T') uid=$(id -u) Versuch $i: vorher ${a:-signal-sdr}; $r; Signal jetzt $s" >> "$L"
  if [ $s = SDR ]; then case "$r" in *"HDR bleibt an"*) ;; *"danach Modus"*"8 Bit"*|*"nichts zu tun"*) exit 0;; esac; fi
  sleep 5
done
