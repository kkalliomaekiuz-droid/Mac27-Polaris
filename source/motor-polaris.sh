#!/bin/bash
# App "Mac27 Polaris": KDK, Kexte, Treiber, Bildfreigabe und Glas fuer AMD Polaris (RX 460 bis RX 590)
if [ "${1:-}" = kdk ]; then # motor.sh kdk <abbild>: Apples Entwicklerpaket pruefen und installieren
  set -u; export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C; T="${MAC27_TEST:-}"; [ -n "$T" ] || [ "$(id -u)" = 0 ] || { echo "ERROR: Administrator rights are required."; exit 1; }
  [ -f "${2:-}" ] || { echo "ERROR: The KDK image is missing"; exit 1; }; m="$(mktemp -d /private/tmp/mac27-kdk.XXXXXX)" || exit 1; trap 'hdiutil detach -quiet "$m" 2>/dev/null; rmdir "$m" 2>/dev/null' EXIT; echo "STEP Opening the KDK"
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$m" "$2" || { echo "ERROR: The KDK image cannot be opened (damaged or already open)."; exit 1; }
  p="$m/KernelDebugKit.pkg"; echo "STEP Checking Apple's signature"
  s="$(pkgutil --check-signature "$p" 2>&1)" && echo "$s" | grep -q 'Status: signed Apple Software' && echo "$s" | grep -q '1\. Software Update$' && echo "$s" | grep -q 'Apple Root CA' || { echo "ERROR: The package is not signed by Apple. Nothing was installed."; exit 1; }
  echo "  Apple's signature confirmed"; [ -z "$T" ] || { echo "DONE (test, not installed)"; exit 0; }
  echo "STEP Installing the KDK (takes a few minutes)"; installer -pkg "$p" -target / 2>&1 | tail -3; [ "${PIPESTATUS[0]}" = 0 ] || { echo "ERROR: Installing the KDK failed."; exit 1; }; echo "DONE"; exit 0
fi
. "$(dirname "$0")/gemeinsam.sh"
ALLE="treiber kexte bild glas"; L="$F/treiber.liste"
arbeit() { A="$(mktemp -d /private/var/tmp/mac27-polaris.XXXXXX)" || ab "cannot create a work folder"; }
auf() { hdiutil detach -quiet "$A/mnt" 2>/dev/null; case "$A" in /private/var/tmp/mac27-polaris.??????) rm -rf "$A";; esac; }
A=""; trap '[ -z "$A" ] || auf' EXIT
# ---- Treiber (Metal, OpenGL, Video): Apples Code aus dem Tahoe dieses Rechners, angepasst fuer macOS 27.
# 26.7.5 (25G450): Ergebnis per Pruefsumme bestaetigt. Jedes andere Tahoe 26: allgemeiner Weg (treiber_allgemein)
EIGEN="$D/treiber.liste" # Pruefsummen der Treiber, die auf diesem Rechner aus einem anderen Tahoe als 26.7.5 entstanden sind
treiber_da() { "$W" treiberpruef "$L" "$EXT" >/dev/null 2>&1 || { [ -f "$EIGEN" ] && "$W" treiberpruef "$EIGEN" "$EXT" >/dev/null 2>&1; }; }
status_treiber() { local t r; if treiber_da; then melde treiber ok "Installed, all checksums match"; return; fi; t="$("$W" treiberpruef "$L" "$EXT")"; r=$?; case $r in 2) melde treiber fehlt "Not installed";; *) melde treiber halb "$t";; esac; }
treiber_allgemein() { # jedes andere Tahoe 26: die Bibliotheken aus dessen Systemcache herausloesen, gegen macOS 27 pruefen, probeweise laden
  local c="/System/Volumes/Preboot/Cryptexes/OS/System/Library/dyld/dyld_shared_cache_x86_64" z="$SYS/System/Library/dyld/dyld_shared_cache_x86_64" p n=0; [ -f "${c}h" ] && c="${c}h"; [ -f "$z" ] || ab "The system cache of macOS 27 was not found. Nothing was changed."
  "$W" bilder "$c" > "$A/bilder" || ab "This Tahoe has no AMD drivers in its cache. Nothing was changed."; mkdir "$A/roh" "$A/f"; sag "  building the drivers from Tahoe $(sw_vers -productVersion) ($TB)"
  while read -r p; do n=$((n + 1)); [ -d "$A/t/${p%%/*}" ] || ab "$p belongs to an unknown driver. Nothing was changed."; mkdir -p "$A/t/${p%/*}" "$A/roh/$n"; ( "$W" auszug "$c" "/System/Library/Extensions/$p" "$A/roh/$n/${p##*/}" && codesign -f -s - "$A/roh/$n/${p##*/}" 2>/dev/null && "$W" laden "$A/roh/$n/${p##*/}" 2>"$A/f/$n.txt" && mv "$A/roh/$n/${p##*/}" "$A/t/$p" && : > "$A/f/$n" ) > "$A/f/$n.aus" 2>&1 & done < "$A/bilder"; wait
  n=0; while read -r p; do n=$((n + 1)); if [ ! -e "$A/f/$n" ]; then cat "$A/f/$n.aus" "$A/f/$n.txt" 2>/dev/null; ab "${p##*/} could not be built from this Tahoe. Nothing was changed."; fi; done < "$A/bilder"; sag "  $n libraries built and loaded as a test"
  local I=(); while read -r p; do I+=("$p"); done < "$A/bilder"; "$W" namen "$z" "$A/t" "${I[@]}" || ab "These drivers do not fit this macOS 27. Nothing was changed."
  ( cd "$A/t" && find . -type f | sed 's#^\./##' | sort | while read -r p; do echo "fest|$p|$(stat -f %z "$p")|$(shasum -a 256 < "$p" | cut -d' ' -f1)||"; done ) > "$A/treiber.liste"; "$W" treiberpruef "$A/treiber.liste" "$A/t" || ab "the built drivers are damaged. Nothing was changed."; }
beschreibbar() { local p="$EXT/.mac27-$S"; mkdir "$p" 2>/dev/null && rmdir "$p"; }
installieren_treiber() {
  TB="${TEST:+${MAC27_TEST_BAU:-}}"; TB="${TB:-$(sw_vers -buildVersion)}"; local P1="$L"; case "$(sw_vers -productVersion)" in 26|26.*) ;; *) ab "Start this app in macOS 26 Tahoe. Nothing was changed.";; esac
  if [ $NEU = 0 ] && treiber_da; then sag "  already up to date"; return 0; fi
  arbeit; mkdir "$A/t"; local b l=""; for b in $(grep -v '^#' "$L" | cut -d'|' -f2 | cut -d/ -f1 | sort -u); do l="$l $b"; [ -d "/System/Library/Extensions/$b" ] || ab "$b is missing in Tahoe"; cp -RX "/System/Library/Extensions/$b" "$A/t/" || ab "cannot read $b"; done
  if [ "$TB" = 25G450 ]; then "$W" treiber "$L" "$R/differenzen" "$A/t" || ab "The drivers of this Tahoe do not match 26.7.5 (25G450). Nothing was changed."; else treiber_allgemein; P1="$A/treiber.liste"; fi
  local ro=0; if ! beschreibbar; then [ -z "$TEST" ] || ab "test folder is not writable"; ro=1; local dv; dv="$(diskutil info -plist "$SYS" | plutil -extract DeviceNode raw -o - -)"
    mount -uw "$SYS" 2>/dev/null; if ! beschreibbar; then diskutil unmount "$SYS" >/dev/null 2>&1; mkdir -p "$SYS"; mount -t apfs -o rw "$dv" "$SYS" || { diskutil mount "$dv" >/dev/null; ab "The system volume of macOS 27 cannot be made writable. Nothing was changed."; }; fi; beschreibbar || ab "The system volume of macOS 27 stays read-only. Nothing was changed."; fi
  for b in $l; do cp -RX "$A/t/$b" "$EXT/$b.neu-$S" || ab "$b: copying failed, the old drivers are unchanged"; [ -z "$OWN" ] || chown -R root:wheel "$EXT/$b.neu-$S"; done
  for b in $l; do weg "$EXT/$b"; mv "$EXT/$b.neu-$S" "$EXT/$b" || ab "$b was not installed, previous version: $b.vorher-$S"; done
  /bin/sync; "$W" treiberpruef "$P1" "$EXT" || ab "the drivers are damaged after copying"; if [ "$P1" != "$L" ]; then ordner "$D"; ein "$P1" "$EIGEN" 644; fi; [ $ro = 0 ] || mount -ur "$SYS" 2>/dev/null; auf; A=""; }
zurueck_treiber() { local b v n=0; for b in $(grep -v '^#' "$L" | cut -d'|' -f2 | cut -d/ -f1 | sort -u); do v="$(letzte "$EXT/$b")"; [ -n "$v" ] || continue; if ! beschreibbar; then mount -uw "$SYS" 2>/dev/null; beschreibbar || ab "The system volume is read-only"; fi; weg "$EXT/$b"; mv "$v" "$EXT/$b" || ab "$b"; n=$((n + 1)); done; [ $n -gt 0 ] && sag "  $n drivers set back to the previous version" || sag "  no previous version stored, the drivers stay"; }
# ---- Kexte: Apples unverknuepfte Kexte aus dem KDK plus drei kleine Aenderungen, neu gebunden gegen den Kern von macOS 27
kdk_ordner() { local b k o=/Library/Developer/KDKs; if [ -n "$TEST" ] && [ -n "${MAC27_KDK:-}" ]; then echo "$MAC27_KDK"; return 0; fi; b="$(sw_vers -buildVersion)"; for k in "$o/"*"_$b.kdk"; do [ -d "$k/System/Library/Extensions/AMDSupport.kext" ] && { echo "$k"; return 0; }; done
  while read -r k; do [ -d "$o/$k/System/Library/Extensions/AMDSupport.kext" ] && { echo "$o/$k"; return 0; }; done < <(ls "$o" 2>/dev/null | grep '^KDK_26.*\.kdk$' | sort -rV); return 1; }
status_kexte() { local t; t="$("$W" kcpruef "$KC" 2>&1)"; case $? in 0) if [ "$(cat "$N/bringup/graphics-path" 2>/dev/null)" = apple ]; then melde kexte ok "Installed, all AMD kexts patched"; else melde kexte halb "NullMoth is not set to Apple's drivers yet"; fi;; *) melde kexte fehlt "Not installed";; esac; }
weg_apple() { local t; [ "$(cat "$N/bringup/graphics-path" 2>/dev/null)" = apple ] && return 0; t="$(mktemp -t m27g)"; echo apple > "$t"; ein "$t" "$N/bringup/graphics-path" 644; }
installieren_kexte() {
  if [ $NEU = 0 ] && "$W" kcpruef "$KC" >/dev/null 2>&1; then sag "  already up to date"; weg_apple; return 0; fi
  local k e x o i; k="$(kdk_ordner)" || ab "The KDK is missing. Install the KDK first."; sag "  kexts from ${k##*/}"; e="$k/System/Library/Extensions"; [ -d "$ZIEL/Library/Extensions/NMXAudio.kext" ] || ab "NullMoth's NMXAudio.kext is missing"
  arbeit; mkdir "$A/k" "$A/mnt"; for x in AMD9500Controller AMDFramebuffer AMDRadeonServiceManager AMDRadeonX4000 AMDRadeonX4000HWServices AMDSupport AppleMCCSControl; do cp -RX "$e/$x.kext" "$A/k/" || ab "$x is missing in the KDK"; done; cp -RX "$ZIEL/Library/Extensions/NMXAudio.kext" "$A/k/" || ab "NMXAudio"
  for x in "$A/k/AMDRadeonX4000HWServices.kext/Contents/PlugIns/"*; do case "$x" in */AMDRadeonX4000HWLibs.kext) ;; */AMDRadeonX4?00HWLibs.kext) mv "$x" "$A/";; esac; done
  o="$A/k/AppleMCCSControl.kext/Contents/MacOS/AppleMCCSControl"; "$W" duenn "$o" "$o" || ab "AppleMCCSControl"
  "$W" flick "$A/k/AMD9500Controller.kext/Contents/MacOS/AMD9500Controller" __ZN17AMD9500Controller15powerUpHardwareEv 89 75 eb && "$W" flick "$A/k/AMDFramebuffer.kext/Contents/MacOS/AMDFramebuffer" __ZN14AMDFramebuffer22validateDetailedTimingEPvy 25e 0f8439080000 90e939080000 && "$W" flick "$A/k/AMDSupport.kext/Contents/MacOS/AMDSupport" __ZN13ATIController5startEP9IOService 1a4 c6809804000006 c6809804000005 || ab "This KDK does not match. Nothing was changed."
  chmod -R u+rwX,go+rX,go-w "$A/k"; hdiutil makehybrid -quiet -hfs -hfs-volume-name M27K -o "$A/k.dmg" "$A/k" || ab "cannot create the kext image"; "$W" besitzer "$A/k.dmg" "$(stat -f %u "$A/k/AMDSupport.kext")" "$(stat -f %g "$A/k/AMDSupport.kext")" >/dev/null && hdiutil attach -quiet -nobrowse -readonly -owners on -mountpoint "$A/mnt" "$A/k.dmg" || ab "cannot open the kext image"
  local I=(); for i in com.apple.kext.AMD9500Controller com.apple.kext.AMDFramebuffer com.apple.kext.AMDRadeonServiceManager com.apple.kext.AMDRadeonX4000 com.apple.kext.AMDRadeonX4000HWServices com.apple.kext.AMDRadeonX4000HWLibs com.apple.kext.AMDSupport com.apple.driver.AppleMCCSControl com.nullmoth.NMXAudio; do I+=(-b "$i"); done
  local c="$SYS/System/Library/KernelCollections"; kmutil create -n aux -a x86_64 -z --allow-missing-kdk -B "$c/BootKernelExtensions.kc" -S "$c/SystemKernelExtensions.kc" -A "$A/neu.kc" -r "$A/mnt" "${I[@]}" 2>&1 | grep -vE 'No variant|KextExcludeList'
  "$W" kcpruef "$A/neu.kc" || ab "The new kext collection is incomplete. Nothing was changed."; ordner "${KC%/*}"; ein "$A/neu.kc" "$KC" 744; weg_apple; auf; A=""; }
zurueck_kexte() { local v g; v="$(letzte "$KC")"; if [ -z "$v" ]; then sag "  no previous version stored, the kexts stay"; return 0; fi; weg "$KC"; mv "$v" "$KC" || ab "cannot restore the kext collection"; g="$(letzte "$N/bringup/graphics-path")"; if [ -n "$g" ]; then weg "$N/bringup/graphics-path"; mv "$g" "$N/bringup/graphics-path"; fi; sag "  the previous kext collection is back"; }
# ---- Bildfreigabe: Treiber vor dem Start der Anzeige freigeben, GPU-Zeichnen an, 8 statt 10 Bit
WG="$N/bringup/ws-gate.sh"; ALT='start_windowserver() { exec "$WS" "$@"; }'; HAK='start_windowserver() { [ -r /Library/Mac27-Diagnose/schalter.sh ] && . /Library/Mac27-Diagnose/schalter.sh; exec "$WS" "$@"; }'; CD="$P/com.apple.CoreDisplay.plist"
cd_an() { [ "$(plutil -extract useIOP_onAMD raw -o - "$CD" 2>/dev/null)" = true ] && [ "$(plutil -extract enableWSAA_onAMD raw -o - "$CD" 2>/dev/null)" = true ]; }
haken_da() { grep -qxF "$HAK" "$WG"; }
status_bild() { local f; for f in freigeben schalter.sh displaypolicyd-start.sh farbmodus.sh farbmodus.js; do z gleich "$F/$f" "$D/$f"; done; z gleich "$F/com.mac27.displaypolicyd.plist" "$LD/com.mac27.displaypolicyd.plist"; z gleich "$F/com.mac27.farbmodus.plist" "$LA/com.mac27.farbmodus.plist"; zk haken_da; z cd_an; stand bild $J $G; }
haken() { local t; t="$(mktemp -t m27ws)"; A1="$1" B1="$2" perl -pe 'chomp; $_ = $ENV{B1} if $_ eq $ENV{A1}; $_ .= "\n"' "$WG" > "$t" && bash -n "$t" && grep -qxF "$2" "$t" || ab "cannot adapt ws-gate.sh"; ein "$t" "$WG" 755; }
installieren_bild() { local f t; haken_da || [ "$(grep -cxF "$ALT" "$WG")" = 1 ] || ab "This version of NullMoth's ws-gate.sh is unknown. Nothing was changed."; ordner "$D"
  for f in freigeben displaypolicyd-start.sh farbmodus.sh; do ein "$F/$f" "$D/$f" 755; done; for f in schalter.sh farbmodus.js; do ein "$F/$f" "$D/$f" 644; done
  ein "$F/com.mac27.displaypolicyd.plist" "$LD/com.mac27.displaypolicyd.plist" 644; ein "$F/com.mac27.farbmodus.plist" "$LA/com.mac27.farbmodus.plist" 644
  if ! cd_an; then t="$(mktemp -t m27cd)"; if [ -f "$CD" ]; then cp "$CD" "$t"; else plutil -create xml1 "$t"; fi; for f in useIOP_onAMD enableWSAA_onAMD; do plutil -replace $f -bool true "$t" || ab "CoreDisplay"; done; ein "$t" "$CD" 644; fi
  haken_da || haken "$ALT" "$HAK"; }
zurueck_bild() { if haken_da; then haken "$HAK" "$ALT"; fi; weg "$LD/com.mac27.displaypolicyd.plist"; weg "$LA/com.mac27.farbmodus.plist"; weg "$CD"; }
# ---- Glas: WindowServer meldet der Karte geaenderte Glas-Werte (Flackern)
status_glas() { z gleich "$F/rbdest.dylib" "$N/lib/rbdest.dylib"; zk env_da WindowServer; stand glas $J $G; }
installieren_glas() { hilfe_an; env_an WindowServer; }
zurueck_glas() { env_aus WindowServer; }
lauf
