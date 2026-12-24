# Wird von ws-gate.sh direkt vor dem Start von WindowServer eingelesen (macOS 27).
# Immer GPU-Zeichnen wie Tahoe (Treiber freigeben, IOP und WSAA an). Das Glas-Flackern behebt rbdest.dylib im WindowServer (patch7.sh):
# macOS 27 meldet der Grafikkarte geaenderte Glas-Werte nicht. Die Datei glas-variante hat weiter Vorrang bei den CA-Schaltern.
# Zweiter Start in 3 Minuten: ohne Glas-Schalter und ohne die Glas-Korrektur. Dritter Start oder Freigabe gescheitert: Software-Zeichnen als Notnagel.
m27_d=${M27_DIR:-/Library/Mac27-Diagnose}; m27_r=${M27_ZAEHLER:-/var/run/mac27-ws-zeiten}; m27_p=${M27_PREFS:-/Library/Preferences/com.apple.CoreDisplay}
m27_j=${M27_JETZT:-$(/bin/date +%s)}; m27_n=1; m27_l=$m27_j
for m27_z in $(/bin/cat "$m27_r" 2>/dev/null); do
  case "$m27_z" in *[!0-9]*) continue;; esac
  if [ $((m27_j - m27_z)) -ge 0 ] && [ $((m27_j - m27_z)) -lt 180 ]; then m27_n=$((m27_n + 1)); m27_l="$m27_l $m27_z"; fi
done
echo "$m27_l" > "$m27_r" 2>/dev/null
m27_f="nicht versucht"; m27_g=1; [ "$m27_n" -lt 3 ] || m27_g=0
if [ "$m27_g" = 1 ]; then m27_f=$("$m27_d/freigeben" 2>&1) || { m27_f="$m27_f (Fehler)"; m27_g=0; }; fi
m27_set() { /usr/bin/defaults write "$m27_p" "$1" -bool "$2" 2>/dev/null; }
if [ "$m27_g" = 1 ]; then m27_set useIOP_onAMD true; m27_set enableWSAA_onAMD true; m27_v="GPU-Zeichnen wie Tahoe"
  if [ "$m27_n" -lt 2 ]; then
    m27_w="CA_BACKDROP_SCALE=1"
    [ ! -s "$m27_d/glas-variante" ] || m27_w=$(/usr/bin/grep -E '^CA_[A-Z0-9_]+=[0-9]+$' "$m27_d/glas-variante")
    for m27_z in $m27_w; do export "$m27_z"; done; m27_v="$m27_v, Glas:" ; for m27_z in $m27_w; do m27_v="$m27_v $m27_z"; done
  else export M27_HILFE_AUS=32; m27_v="$m27_v, ohne Glas-Schalter und Glas-Korrektur"; fi
else m27_set useIOP_onAMD false; m27_set enableWSAA_onAMD false; export CA_DISABLE_WINDOW_FLATTENING=1 M27_HILFE_AUS=32; m27_v="Software-Zeichnen"; fi
echo "$(/bin/date '+%F %T') dauerhaft, Starts in 3 min: $m27_n: $m27_v; Freigabe: $m27_f" >> "$m27_d/schalter.log" 2>/dev/null
/bin/sync
