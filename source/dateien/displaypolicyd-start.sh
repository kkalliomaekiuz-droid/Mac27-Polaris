#!/bin/bash
# Startet Apples displaypolicyd unter macOS 27. launchd lehnt Apples eigenen Eintrag ab ("cannot be loaded on this hardware").
echo "$(/bin/date '+%F %T') displaypolicyd an"
exec ${M27_DPD:-/usr/libexec/displaypolicyd} -k 1
