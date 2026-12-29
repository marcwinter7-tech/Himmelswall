#!/bin/bash
# Bereitet eine Freigabe im Ordner update/ vor: Pakete, version.json und Unterschrift. Lädt nichts hoch.
# Vorher in version.txt nr und name hochzählen. Aufruf: werkzeuge/freigeben.sh
# Umgebung: PROJEKT (sonst dieses), SCHLUESSEL (Pfad zum privaten Update-Schlüssel), EXE_AB (nr, ab der eine EXE nötig ist)
set -euo pipefail
HIER="$(cd "$(dirname "$0")" && pwd)"
PROJEKT="$(cd "${PROJEKT:-$HIER/..}" && pwd)"
SCHLUESSEL="${SCHLUESSEL:-/mnt/project-files/geheim/update.key}"
ZIEL="$PROJEKT/update"
export PROJEKT
[ -r "$SCHLUESSEL" ] || { echo "FEHLER: Der private Update-Schlüssel ist nicht da."; exit 1; }
mkdir -p "$ZIEL"; touch "$ZIEL/.gdignore"
# Eine schon freigegebene Nummer noch einmal zu vergeben hieße: Niemand bekommt die neue Fassung
python3 - "$PROJEKT/version.txt" "$ZIEL/version.json" <<'P'
import json, os, sys
neu = json.load(open(sys.argv[1]))
if os.path.exists(sys.argv[2]) and json.load(open(sys.argv[2]))["nr"] >= neu["nr"]:
    sys.exit("FEHLER: Nummer %s ist schon freigegeben. In version.txt nr und name hochzählen." % neu["nr"])
P
"$HIER/pakete_bauen.sh" "$PROJEKT/bau/pakete"
NEU="$(mktemp -d)"; trap 'rm -r "${NEU:?}"' EXIT
MOTOR="$(godot --version | cut -d. -f1,2)" EXE_AB="${EXE_AB:-0}" python3 - "$PROJEKT" "$NEU/version.json" <<'P'
import json, os, sys
v = json.load(open(sys.argv[1] + "/version.txt"))
d = {"nr": v["nr"], "name": v["name"], "motor": os.environ["MOTOR"], "pakete": json.load(open(sys.argv[1] + "/bau/pakete/pakete.json"))}
if int(os.environ["EXE_AB"]):
    d["exe"] = int(os.environ["EXE_AB"])
json.dump(d, open(sys.argv[2], "w"), ensure_ascii=False, indent="\t")
P
openssl dgst -sha256 -sign "$SCHLUESSEL" -out "$NEU/version.sig" "$NEU/version.json"
openssl dgst -sha256 -verify "$PROJEKT/update.pub" -signature "$NEU/version.sig" "$NEU/version.json" > /dev/null || { echo "FEHLER: Schlüssel und update.pub passen nicht zusammen."; exit 1; }
rm -f "${ZIEL:?}"/*.pck
cp "$PROJEKT"/bau/pakete/*.pck "$PROJEKT/bau/pakete/quellen.json" "$NEU/version.json" "$NEU/version.sig" "$ZIEL/"
echo "Bereit in update/: Version $(python3 -c "import json,sys; d=json.load(open(sys.argv[1])); print(d['name'], '(nr %d)' % d['nr'])" "$ZIEL/version.json"). Noch nichts hochgeladen."
