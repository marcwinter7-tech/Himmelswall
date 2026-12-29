#!/bin/bash
# Prüft das Selbst-Update mit einem echten exportierten Programm und einem eigenen Webserver.
# Arbeitet in Kopien des Projekts und mit einem eigenen Schlüsselpaar, der echte Schlüssel wird nicht gebraucht.
WURZEL="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; PORT=$((${GRUNDPORT:-26500} + 500)); R=0
SERVER=""
trap '[ -n "$SERVER" ] && kill "$SERVER" 2> /dev/null; rm -r "${T:?}"' EXIT
schlecht() { echo "NICHT GUT: Update: $1"; R=1; }

# --- Vorbereiten: ein Programm mit Nummer 1 (echtes Spiel) und die Fassungen 2 bis 7 (Attrappe) ---
openssl genrsa -out "$T/test.key" 2048 2> /dev/null; openssl rsa -in "$T/test.key" -pubout -out "$T/test.pub" 2> /dev/null
openssl genrsa -out "$T/falsch.key" 2048 2> /dev/null
kopie() { # Nummer [mit den importierten Dateien]
	mkdir -p "$T/p$1"
	(cd "$WURZEL" && tar cf - --exclude=./.git --exclude=./bau --exclude='./update/*' $([ -n "${2:-}" ] || echo --exclude=./.godot) .) | tar xf - -C "$T/p$1"
	cp "$T/test.pub" "$T/p$1/update.pub"; printf '{"nr":%s,"name":"0.%s"}' "$1" "$1" > "$T/p$1/version.txt"
}
attrappe() { # Projekt
	cp "$WURZEL/tests/spiel_attrappe.gd" "$1/src/spiel.gd"
	printf '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://src/spiel.gd" id="1"]\n[node name="Spiel" type="Node3D"]\nscript = ExtResource("1")\n' > "$1/src/spiel.tscn"
}
fassung() { # Nummer. Nimmt den Export der Attrappe und ändert darin nur, was die Fassung ausmacht. Das spart viel Zeit.
	kopie "$1"; local p="$T/p$1"; attrappe "$p"
	if [ "$1" -ge 3 ]; then # ein Paketname, den das Programm noch nie gesehen hat
		mkdir -p "$p/assets/neuling"; echo -n hallo > "$p/assets/neuling/gruss.txt"
		sed -i 's#"regeln": \[#"regeln": [ ["neuling", "assets/neuling/"],#' "$p/werkzeuge/pakete_aufteilung.json"
	fi
	[ "$1" = 5 ] && echo ja > "$p/assets/neuling/absturz.txt"
	python3 - "$T/attrappe.zip" "$T/export$1.zip" "$p" <<'P'
import os, sys, zipfile
aus, ziel, p = sys.argv[1:]
with zipfile.ZipFile(aus) as a, zipfile.ZipFile(ziel, "w") as z:
    for n in a.namelist():
        # In Fassung 7 zeigt der Weg zur Spielszene ins Leere
        z.writestr(n, open(p + "/version.txt").read() if n == "version.txt" else '[remap]\npath="res://gibt_es_nicht.scn"\n' if n == "src/spiel.tscn.remap" and p.endswith("/p7") else a.read(n))
    for n in ("gruss.txt", "absturz.txt"):
        if os.path.exists(p + "/assets/neuling/" + n):
            z.write(p + "/assets/neuling/" + n, "assets/neuling/" + n)
P
	EXPORT="$T/export$1.zip" SCHLUESSEL="$T/test.key" "$p/werkzeuge/freigeben.sh" > "$T/bau$1.log" 2>&1 || { echo "Fassung $1:"; cat "$T/bau$1.log"; return 1; }
}
(kopie 1 ganz; "$T/p1/werkzeuge/exe_bauen.sh" Linux "$T/hw" > "$T/bau1.log" 2>&1 || cat "$T/bau1.log") &
(kopie 0 ganz; attrappe "$T/p0"; flock /tmp/himmelswall-export.lock godot --headless --path "$T/p0" --export-pack Linux "$T/attrappe.zip" > "$T/bau0.log" 2>&1 || cat "$T/bau0.log")
for i in 2 3 4 5 6 7; do fassung $i & done
wait
[ -x "$T/hw" ] || { schlecht "kein Programm"; exit 1; }
for i in 2 3 4 5 6 7; do [ -f "$T/p$i/update/version.sig" ] || { schlecht "Fassung $i fehlt"; exit 1; }; done

mkdir "$T/web"
(cd "$T/web" && exec python3 -u -m http.server "$PORT" --bind 127.0.0.1) >> "$T/web.log" 2>&1 & SERVER=$!
anbieten() { rm -rf "${T:?}/web/update"; cp -r "$T/p$1/update" "$T/web/update"; }
# Startet das Programm. Danach: $AUS Ausgabe, $GEHOLT geladene Dateien, $DAUER Sekunden
start() {
	: > "$T/web.log"; local a; a=$(date +%s%N)
	# Die Klammer schluckt die Meldung der Shell, wenn das Programm wie bestellt abstürzt
	{ XDG_DATA_HOME="$T/daten" timeout 40 "$T/hw" --headless -- --start-log --quelle="${QUELLE:-http://127.0.0.1:$PORT/update/}" --start-ende=${ENDE:-0.5} "$@" > "$T/aus.log" 2>&1; } 2> /dev/null
	[ -n "$ZEITEN" ] && echo "$(date +%T) Start $(( ($(date +%s%N) - a) / 1000000 )) ms $*"
	DAUER=$((($(date +%s%N) - a) / 1000000000)); AUS="$(cat "$T/aus.log")"; GEHOLT="$(grep -aoE 'GET [^ ]+ HTTP/1.[01]" 200' "$T/web.log" | grep -oE '[a-z]+-[0-9a-f]+\.pck' | sed 's/-.*//' | sort | tr '\n' ' ')"
}
erwarte() { grep -q "$1" <<< "$AUS" || { schlecht "$2 (erwartet: $1)"; echo "$AUS" | tail -8; }; }
geholt() { [ "$GEHOLT" = "$1" ] || schlecht "$2: geholt „$GEHOLT“ statt „$1“"; }

# --- Ohne Netz startet, was da ist ---
ENDE=2 start; erwarte "STARTER nr=1 aus=exe" "404 startet normal"; [ $DAUER -le 12 ] || schlecht "404 dauert $DAUER s"
grep -aE "SCRIPT ERROR|Parse Error" <<< "$AUS" && schlecht "das echte Spiel meldet Fehler im exportierten Programm"
QUELLE="http://127.0.0.1:1/" start; erwarte "STARTER nr=1 aus=exe" "kein Server"; [ $DAUER -le 10 ] || schlecht "ohne Server dauert es $DAUER s"
python3 -c "
import socket,time
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind(('127.0.0.1',$PORT+1)); s.listen(5); time.sleep(20)" & STUMM=$!
QUELLE="http://127.0.0.1:$((PORT + 1))/" start; erwarte "STARTER nr=1 aus=exe" "stummer Server"; [ $DAUER -le 14 ] || schlecht "bei stummem Server dauert es $DAUER s"
kill $STUMM; wait $STUMM 2> /dev/null

# --- Neues kommt an, und nur Geändertes ---
anbieten 2; start; erwarte "STARTER nr=2 aus=paket" "Fassung 2"; erwarte "SPIEL nr=2" "neues Spiel läuft"; geholt "kern " "Fassung 2"
grep -q "MODELL FEHLT" <<< "$AUS" && schlecht "Modelle aus dem Programm fehlen"
start; erwarte "STARTER nr=2 aus=paket" "zweiter Start"; geholt "" "nichts Neues"
QUELLE="http://127.0.0.1:1/" start; erwarte "STARTER nr=2 aus=paket" "geholte Fassung auch ohne Netz"

# --- Gefälschtes und Kaputtes wird abgelehnt ---
anbieten 3; openssl dgst -sha256 -sign "$T/falsch.key" -out "$T/web/update/version.sig" "$T/web/update/version.json"
start; erwarte "STARTER nr=2 aus=paket" "falsche Unterschrift"; geholt "" "falsche Unterschrift"
anbieten 3; sed -i 's/"nr": 3/"nr": 9/' "$T/web/update/version.json"; start; erwarte "STARTER nr=2 aus=paket" "nachträglich geänderte Angaben"
anbieten 3; printf 'X' | dd of="$(ls "$T"/web/update/neuling-*.pck)" bs=1 seek=100 conv=notrunc 2> /dev/null
start; erwarte "STARTER nr=2 aus=paket" "kaputtes Paket, kein halbes Update"
ls "$T"/daten/Himmelswall/update/*.teil 2> /dev/null && schlecht "Reste vom kaputten Paket"
anbieten 3; start; erwarte "SPIEL nr=3 neuling=hallo" "neuer Paketname"; geholt "neuling " "Fassung 3, kern lag schon bereit"
[ "$(ls "$T"/daten/Himmelswall/update/*.pck | wc -l)" = 2 ] || schlecht "alte Pakete werden nicht aufgeräumt"
# Beschädigte Ablage auf dem PC: nur das Fehlende kommt neu
printf 'X' | dd of="$(ls "$T"/daten/Himmelswall/update/kern-*.pck)" bs=1 seek=100 conv=notrunc 2> /dev/null
start; erwarte "SPIEL nr=3" "beschädigte Ablage heilt"; geholt "kern " "beschädigte Ablage"

# --- Nachsehen im Titelbild ---
STAND=0123456789012345678901234567890123456789; mkdir "$T/web/$STAND"; cp -r "$T/p4/update" "$T/web/$STAND/update"
printf '001e# service=git-upload-pack\n0000015b%s HEAD\0rest\n' "$STAND" > "$T/web/refs"
ENDE=4 start --wurzel="http://127.0.0.1:$PORT/" --spielt; erwarte "HINWEIS Version 0.4 ist da" "Hinweis beim Spielen"; geholt "" "beim Spielen wird nichts geladen"
neustart() { for i in $(seq 100); do grep -q "$1" "$T/aus.log" && break; sleep 0.1; done; AUS="$(cat "$T/aus.log")"; erwarte "$1" "$2"; for i in $(seq 100); do pgrep -f "$T/hw" > /dev/null || break; sleep 0.1; done; }
ENDE=3 start --wurzel="http://127.0.0.1:$PORT/"; neustart "SPIEL nr=4" "im Titelbild geholt und neu gestartet"

# --- Rückfall nach zwei Fehlstarts ---
anbieten 5; for i in 1 2; do start; erwarte "SPIEL nr=5" "Fehlstart $i"; done
start; erwarte "STARTER nr=1 aus=exe" "nach zwei Abstürzen die Fassung aus dem Programm"
start; erwarte "STARTER nr=1 aus=exe" "und dabei bleibt es"; geholt "" "kaputte Fassung wird nicht noch einmal geladen"
anbieten 6; start; erwarte "SPIEL nr=6" "die nächste Fassung kommt wieder an"
anbieten 7; start; neustart "STARTER nr=1 aus=exe" "Spiel lässt sich nicht laden: gleich zurück, ohne zweiten Versuch"

# --- Freigabe-Skripte passen auf ---
SCHLUESSEL="$T/test.key" "$T/p2/werkzeuge/freigeben.sh" > "$T/aus.log" 2>&1 && schlecht "gleiche Nummer zweimal freigegeben"
SCHLUESSEL="$T/falsch.key" EXPORT="$T/export2.zip" bash -c 'rm -f "$1/update/version.json"; "$1/werkzeuge/freigeben.sh"' _ "$T/p2" > "$T/aus.log" 2>&1 && schlecht "mit falschem Schlüssel freigegeben"
packen() { python3 - "$T/x.zip" "$1" "$2" <<'P'
import sys, zipfile
zipfile.ZipFile(sys.argv[1], "w").writestr(sys.argv[2], sys.argv[3])
P
	python3 "$T/p2/werkzeuge/pakete_teilen.py" "$T/p2" "$T/x.zip" "$T/x" > "$T/aus.log" 2>&1; }
packen src/gut.txt hallo || schlecht "harmloses Paket abgelehnt"
for x in tests/a.gd werkzeuge/b.gd docs/c.txt README.md geheim/update.key; do packen "$x" hallo && schlecht "$x landete im Paket"; done
packen src/x.txt "$(cat "$T/test.key")" && schlecht "privater Schlüssel landete im Paket"
sed -i 's/"abbrechen_ab_mb": 100/"abbrechen_ab_mb": 0.0001/' "$T/p2/werkzeuge/pakete_aufteilung.json"
packen src/gut.txt hallo && schlecht "zu großes Paket nicht bemerkt"

[ $R = 0 ] && echo "UPDATETEST gut"
exit $R
