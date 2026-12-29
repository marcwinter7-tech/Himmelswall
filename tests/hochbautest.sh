#!/bin/bash
# Der Hochbau im echten Spiel, ohne Bild, rund 40 Sekunden. Allein: durchlaufen, überspringen (sofort, mittendrin, ganz spät),
# Tasten im Film, Speichern mitten im Bau, Durchbruch danach. Zu viert als eigene Programme: Anna kauft, Ben schaut zu,
# Cem überspringt, Dana kommt mitten im Bau dazu. Einzelheiten und alle Angaben: oben in tests/hochbau_spiel.gd.
cd "$(dirname "$0")/.."
O="${TMP_TESTS:-$(mktemp -d)}/hochbau"; mkdir -p "$O"
PORT=$((${GRUNDPORT:-27000} + 3000))
STAND='--stand={"anfuehrer":[1],"muenzen":900}'
# allein im Zeitraffer mit festen Schritten, zu mehreren in echter Zeit (das Netz wartet in echten Sekunden)
allein() { local n=$1; shift; XDG_DATA_HOME="$O/$n" timeout 100 godot --headless --path . --fixed-fps 20 -s tests/hochbau_spiel.gd -- --regie --name="$n" "$STAND" "$@" > "$O/$n.log" 2>&1; }
rechner() { local n=$1; shift; XDG_DATA_HOME="$O/$n" timeout 100 godot --headless --path . -s tests/hochbau_spiel.gd -- --regie --name="$n" --port=$PORT "$@" > "$O/$n.log" 2>&1; }
allein Lauf --dauer=18 --platz=0 --speichern=3 --wackeln=0 --blitze=0 --grafik_bei=5 --durchbruch &
allein Sofort --dauer=6 --leertaste=0.1,0.9 &
allein Mitte --dauer=18 --leertaste=4.0,4.05,6.0 &
allein Spaet --dauer=18 --leertaste=13.3 &
allein Tasten --dauer=18 --tasten &
wait
rechner Anna --host "$STAND" --kaeuft --kauf=8 --dauer=26 &
sleep 1.5
rechner Ben --join=127.0.0.1 --farbe=1 --dauer=60 &
rechner Cem --join=127.0.0.1 --farbe=2 --leertaste=3.0 --dauer=60 &
for i in $(seq 300); do grep -aq "HB EREIGNIS" "$O/Anna.log" 2>/dev/null && break; sleep 0.1; done
sleep 3
rechner Dana --join=127.0.0.1 --farbe=3 --dauer=60 &
wait
S=0
nicht() { echo "HOCHBAUTEST FEHLER: $1"; S=1; }
grep -aE "SCRIPT ERROR|ERROR:|Parse Error" "$O"/*.log | grep -av "resources still in use" | head -5 | grep . && nicht "Fehlermeldungen im Lauf"
for n in Lauf Sofort Mitte Spaet Tasten Anna Ben Cem Dana; do grep -aq "^HOCHBAU gut" "$O/$n.log" || nicht "$n: $(grep -a "^HOCHBAU" "$O/$n.log" || echo "kam nicht bis zum Ende")"; done
dauer() { grep -a "^HB FILMDAUER" "$O/$1.log" | cut -d' ' -f3; }
for n in Lauf Tasten Anna Ben; do awk -v d="$(dauer $n)" 'BEGIN { exit !(d > 13.2 && d < 13.7) }' || nicht "$n: der Film lief $(dauer $n) s statt 13,3"; done
for n in Sofort Mitte Cem; do awk -v d="$(dauer $n)" 'BEGIN { exit !(d >= 0 && d < 5) }' || nicht "$n: Überspringen hat den Film nicht beendet ($(dauer $n) s)"; done
grep -aq "^HB GESPEICHERT .*stock=2" "$O/Lauf.log" || nicht "mitten im Bau wurde nicht gespeichert"
A="$(grep -ao "plan=[0-9-]*" "$O/Anna.log")"
for n in Ben Cem; do [ -n "$A" ] && [ "$A" = "$(grep -ao "plan=[0-9-]*" "$O/$n.log")" ] || nicht "$n hat einen anderen Plan als Anna"; done
grep -aq "^HB DRIN phase=bau stock=2 unten=-23.00 baut=false" "$O/Dana.log" || nicht "Dana kam nicht mitten im Bau auf die fertige Mauer: $(grep -a "^HB DRIN" "$O/Dana.log")"
[ $S = 0 ] && echo "HOCHBAUTEST gut: allein 5 Läufe, zu viert mit Überspringen und spätem Gast"
exit $S
