#!/bin/bash
# Prüft bei jeder Brockenart, ob der sichtbare Splitter dort sitzt, wo die Regeln ihn treffen. Rund 50 Sekunden.
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d); trap 'rm -r "${o:?}"' EXIT
arten="laeufer panzerling werfer anfuehrer1 anfuehrer2 anfuehrer3"
for a in $arten; do
	XDG_DATA_HOME=$o/$a timeout 200 xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 30 -s werkzeuge/splitterprobe.gd -- --art="$a" > "$o/$a.log" 2>&1 &
done
wait
r=0
for a in $arten; do
	if ! grep -q '^SPLITTER.*"gut":true' "$o/$a.log" || grep -q "SCRIPT ERROR" "$o/$a.log"; then echo "SPLITTER NICHT GUT: $a"; tail -3 "$o/$a.log" | cut -c1-500; r=1; fi
done
[ $r = 0 ] && echo "SPLITTER gut: alle Arten"
exit $r
