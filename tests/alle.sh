#!/bin/bash
# Alle Tests auf einmal, soweit es geht gleichzeitig. Aufruf: tests/alle.sh [ohne-update] ; Rückgabe 0 heißt alles gut.
# Jeder Lauf hat eigene Ordner und Ports, stört also weder echte Spielstände noch andere Läufe.
cd "$(dirname "$0")/.."
export TMP_TESTS="$(mktemp -d)"
trap 'rm -r "${TMP_TESTS:?}"' EXIT
export GRUNDPORT=$((26000 + RANDOM % 3000 * 10))
ANFANG=$(date +%s)
godot --headless --path . --import > "$TMP_TESTS/import.log" 2>&1

# Zeilen, die Fehler sind. Ausnahme: Der Test mit belegtem Port und der Störer lösen Meldungen von Godot absichtlich aus.
fehlerzeilen() { grep -aE "SCRIPT ERROR|ERROR:|Parse Error" "$1" | grep -avE "Couldn't create an ENet host|resources still in use at exit"; }

einheit() {
	XDG_DATA_HOME="$TMP_TESTS/$1" timeout 100 godot --headless --path . -s tests/laeufer.gd -- "$1" --port=$((GRUNDPORT + 1000)) > "$TMP_TESTS/$1.log" 2>&1
	local r=$?
	grep -aE "^FEHLER|^EINHEITEN" "$TMP_TESTS/$1.log"
	if [ $r -ne 0 ] || fehlerzeilen "$TMP_TESTS/$1.log" || ! grep -aq "^EINHEITEN" "$TMP_TESTS/$1.log"; then echo "NICHT GUT: Einheit $1 (Rückgabe $r)"; tail -5 "$TMP_TESTS/$1.log"; return 1; fi
}
SCHLECHT=0
PIDS=()
for f in tests/einheiten/*.gd; do einheit "$(basename "$f" .gd)" & PIDS+=($!); done
tests/netztest.sh & PIDS+=($!)
if [ "${1:-}" != ohne-update ]; then tests/updatetest.sh & PIDS+=($!); fi
for p in "${PIDS[@]}"; do wait "$p" || SCHLECHT=1; done
tests/spieltest.sh || SCHLECHT=1 # danach, sonst nimmt einer dem anderen die Rechenzeit weg
tests/splitter.sh || SCHLECHT=1
klangtest() { timeout 90 godot --headless --path . -s tests/klang_test.gd > "$TMP_TESTS/klang.log" 2>&1 && ! fehlerzeilen "$TMP_TESTS/klang.log" && echo "KLANGTEST gut" || { echo "KLANGTEST FEHLER"; grep -a FEHLER "$TMP_TESTS/klang.log"; return 1; }; }
klangtest & KLANG=$!
tests/hochbautest.sh || SCHLECHT=1
wait $KLANG || SCHLECHT=1
echo "Dauer: $(($(date +%s) - ANFANG)) s"
[ $SCHLECHT = 0 ] && echo "ALLES GUT" || echo "ES GIBT FEHLER"
exit $SCHLECHT
