#!/bin/bash
# Laeuft auf macOS 27 am Anmeldefenster und nach der Anmeldung. Schaltet HDR hoechstens zweimal um.
L=/Library/Mac27-Diagnose/farbmodus.log
js() { /usr/bin/osascript -l JavaScript /Library/Mac27-Diagnose/farbmodus.js "$@" 2>&1; }
um=0
for i in 1 2 3 4 5 6; do
  v=$(js pruefe); a=
  case "$v" in HDR*) if [ $um -lt 2 ]; then a=signal-hdr; um=$((um + 1)); fi;; esac
  r=$(js $a)
  n=$v; [ -z "$a" ] || n=$(js pruefe)
  echo "$(date '+%F %T') uid=$(id -u) Versuch $i: vorher $v; $r; jetzt $n" >> "$L"
  fertig=1
  case "$n" in SDR*) ;; HDR*) [ $um -ge 2 ] || fertig=0;; *) [ $i -ge 3 ] || fertig=0;; esac
  case "$r" in *"danach Modus"*"8 Bit"*|*"nichts zu tun"*) ;; *) fertig=0;; esac
  [ $fertig = 0 ] || exit 0
  sleep 5
done
