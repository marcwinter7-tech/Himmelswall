#!/bin/bash
# Spielt das ganze Spiel ohne Bild: Menüablauf, einer allein bis zum Abschnittsende, vier zusammen. Dauert rund eine Minute.
cd "$(dirname "$0")/.."
O="${TMP_TESTS:-$(mktemp -d)}/spiel"; mkdir -p "$O"
PORT=$((${GRUNDPORT:-27000} + 2000))
spiel() { local n=$1; shift; XDG_DATA_HOME="$O/$n" timeout 110 godot --headless --path . res://src/spiel.tscn -- --regie --name="$n" "$@" > "$O/$n.log" 2>&1; }
spiel Ablauf --ablauf --port=$((PORT + 1)) &
spiel Solo --bot=0.75 --tempo=20 --dauer=1800 --bis_schluss &
spiel Anna --host --port=$PORT --bot=0.6 --tempo=8 --dauer=260 &
sleep 1.5
spiel Ben --join=127.0.0.1 --port=$PORT --bot=0.5 --farbe=1 --tempo=8 --dauer=220 &
spiel Cem --join=127.0.0.1 --port=$PORT --bot=0.7 --farbe=1 --tempo=8 --dauer=220 &
sleep 6
spiel Dana --join=127.0.0.1 --port=$PORT --bot=0.4 --farbe=2 --tempo=8 --dauer=160 &
wait
S=0
nicht() { echo "SPIELTEST FEHLER: $1"; S=1; }
grep -aE "SCRIPT ERROR|ERROR:|Parse Error" "$O"/*.log | grep -av "resources still in use" | head -5 | grep . && nicht "Fehlermeldungen im Lauf"
grep -aq "ABLAUF gut" "$O/Ablauf.log" || nicht "$(grep -a ABLAUF "$O/Ablauf.log" || echo "Ablauf kam nicht bis zum Ende")"
grep -aq '"schluss":1' "$O/Solo.log" || nicht "allein nicht bis zum Abschnittsende gekommen"
for n in Anna Ben Cem Dana; do grep -a REGIE "$O/$n.log" | grep -q '"mitspieler":4' || nicht "$n hat nicht alle vier gesehen"; done
grep -ahoE '"stock[23]":[0-9.]+|"zeit":[0-9.]+' "$O/Solo.log" | tr '\n' ' '
[ $S = 0 ] && echo "SPIELTEST gut"
exit $S
