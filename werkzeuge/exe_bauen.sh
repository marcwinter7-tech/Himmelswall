#!/bin/bash
# Baut Pakete und danach die EXE, die weiß, welche Pakete schon in ihr stecken (exe_pakete.json).
# So lädt das erste Update nur, was sich wirklich geändert hat. Aufruf: werkzeuge/exe_bauen.sh [VORLAGE] [ZIELDATEI]
set -euo pipefail
HIER="$(cd "$(dirname "$0")" && pwd)"
PROJEKT="$(cd "${PROJEKT:-$HIER/..}" && pwd)"
VORLAGE="${1:-Windows}"
[ "$VORLAGE" = Windows ] && NAME=Himmelswall.exe || NAME=Himmelswall.x86_64
ZIEL="$(realpath -m "${2:-$PROJEKT/bau/$NAME}")"
export PROJEKT VORLAGE
"$HIER/pakete_bauen.sh" "$PROJEKT/bau/pakete"
trap 'rm -f "${PROJEKT:?}/exe_pakete.json"' EXIT
# kern fehlt hier mit Absicht: Seine version.txt ändert sich mit jeder Freigabe ohnehin
python3 -c "import json,sys; json.dump({p['name']: p['sha256'] for p in json.load(open(sys.argv[1])) if p['name'] != 'kern'}, open(sys.argv[2], 'w'))" "$PROJEKT/bau/pakete/pakete.json" "$PROJEKT/exe_pakete.json"
mkdir -p "$(dirname "$ZIEL")"
flock /tmp/himmelswall-export.lock timeout 600 godot --headless --path "$PROJEKT" --export-release "$VORLAGE" "$ZIEL" > "$PROJEKT/bau/exe.log" 2>&1 || { cat "$PROJEKT/bau/exe.log"; exit 1; }
# Godot selbst enthält die Kopfzeile ohne Inhalt, deshalb wird nach echtem Inhalt dahinter gesucht
python3 -c "import re,sys; sys.exit('FEHLER: privater Schlüssel in der EXE. Nicht weitergeben!' if re.search(rb'BEGIN [A-Z ]*PRIVATE KEY-----\\r?\\n[A-Za-z0-9+/]{20}', open(sys.argv[1],'rb').read()) else 0)" "$ZIEL"
ls -l "$ZIEL"
