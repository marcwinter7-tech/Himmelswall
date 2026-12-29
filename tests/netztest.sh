#!/bin/bash
# Gastgeber und drei Mitspieler als eigene Programme, im Zeitraffer. Einer kommt mitten in der Welle dazu, einer geht mittendrin.
# Am Ende müssen Münzen, Skills, Stockwerk und alle Zähler auf allen Rechnern gleich sein.
cd "$(dirname "$0")/.."
AUS="$(mktemp -d)"; trap 'rm -r "${AUS:?}"' EXIT
PORT=${GRUNDPORT:-26500}; WELLEN=${WELLEN:-6}
rechner() { XDG_DATA_HOME="$AUS/daten$1" timeout 100 godot --headless --path . -s tests/netz_mitspieler.gd -- --name="$1" --port="$PORT" --wellen="$WELLEN" "${@:2}" > "$AUS/$1.log" 2>&1; echo "Rückgabe $?" >> "$AUS/$1.log"; }
rechner Anna --host --signal="$AUS/los" & WARTEN=($!)
for i in $(seq 100); do grep -aq "OFFEN\|BELEGT" "$AUS/Anna.log" 2>/dev/null && break; sleep 0.1; done
# Bert hängt an einer schlechten Leitung: Pakete kommen verspätet, vertauscht oder gar nicht an. Bei zehnfachem Tempo zählt das zehnfach.
python3 tests/holperleitung.py $((PORT + 1)) "$PORT" ${LEITUNG:-15 5 3} & LEITUNGS_PID=$!
rechner Bert --join=127.0.0.1:$((PORT + 1)) & WARTEN+=($!)
rechner Cora --join=127.0.0.1 --geht-nach=4 & WARTEN+=($!)
rechner Dora --join=127.0.0.1 --warten="$AUS/los" & WARTEN+=($!)
wait "${WARTEN[@]}"; kill $LEITUNGS_PID
R=0
schlecht() { echo "NICHT GUT: Netztest: $1"; R=1; }
for n in Anna Bert Cora Dora; do
	grep -aE "SCRIPT ERROR|ERROR:|Parse Error" "$AUS/$n.log" && schlecht "Fehlerzeile bei $n"
	grep -aq "Rückgabe 0" "$AUS/$n.log" || schlecht "$n hat sich nicht ordentlich beendet"
done
for was in STAND SPIELER; do
	A="$(grep -a "^# Anna $was" "$AUS/Anna.log" | cut -d' ' -f4-)"
	[ -n "$A" ] || schlecht "kein Endstand beim Gastgeber"
	for n in Bert Dora; do [ "$A" = "$(grep -a "^# $n $was" "$AUS/$n.log" | cut -d' ' -f4-)" ] || schlecht "$was von $n weicht ab"; done
done
grep -aqE "^# Dora DRIN .*phase=welle brocken=[1-9]" "$AUS/Dora.log" || schlecht "Dora kam nicht mitten in der Welle an"
grep -aq "^# Cora ICH GEHE phase=welle" "$AUS/Cora.log" || schlecht "Cora ging nicht mitten in der Welle"
grep -aqE "^# Bert GEHT" "$AUS/Bert.log" || schlecht "Bert hat Coras Abschied nicht bemerkt"
grep -aqE "^# Dora STAND .*\"stock\":[23]" "$AUS/Dora.log" || schlecht "Es wurde kein Stockwerk gebaut"
grep -aqE "^# Bert GESEHEN .*schuss1" "$AUS/Bert.log" || schlecht "Bert sieht Annas Schüsse nicht"
if [ $R = 0 ]; then
	echo "NETZTEST gut: 4 Rechner, $(grep -a "^# Anna STAND" "$AUS/Anna.log" | grep -oE '"(muenzen|punkte|stock|welle)":[0-9.]+' | tr '\n' ' ')"
else
	tail -n 15 "$AUS"/*.log
fi
exit $R
