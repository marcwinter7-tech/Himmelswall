#!/bin/bash
# Baut die Update-Pakete aus dem Projekt. Aufruf: werkzeuge/pakete_bauen.sh [ZIEL] (sonst bau/pakete)
# Umgebung: PROJEKT (sonst dieses), VORLAGE (Exportvorlage, sonst Windows), EXPORT (fertiger Export als ZIP, dann wird keiner gemacht)
# Wie aufgeteilt wird, steht in pakete_aufteilung.json. Bricht ab, wenn etwas Falsches im Paket wäre oder eines zu groß wird.
set -euo pipefail
HIER="$(cd "$(dirname "$0")" && pwd)"
PROJEKT="$(cd "${PROJEKT:-$HIER/..}" && pwd)"
ZIEL="$(realpath -m "${1:-$PROJEKT/bau/pakete}")"
TMP="$(mktemp -d)"; trap 'rm -r "${TMP:?}"' EXIT
mkdir -p "$PROJEKT/bau"; touch "$PROJEKT/bau/.gdignore"
if [ -n "${EXPORT:-}" ]; then
	cp "$EXPORT" "$TMP/alles.zip"
else
	timeout 600 godot --headless --path "$PROJEKT" --import > "$TMP/import.log" 2>&1 || { cat "$TMP/import.log"; exit 1; }
	# Godot baut jeden Export zuerst in derselben Datei /tmp/packtmp, zwei zugleich würden sich zerstören
	flock /tmp/himmelswall-export.lock timeout 600 godot --headless --path "$PROJEKT" --export-pack "${VORLAGE:-Windows}" "$TMP/alles.zip" > "$TMP/export.log" 2>&1 || { cat "$TMP/export.log"; exit 1; }
	# Skripte mit Fehlern würden sonst unbemerkt ausgeliefert
	if grep -hE "SCRIPT ERROR|Parse Error|Failed to load|Save ZIP" "$TMP/import.log" "$TMP/export.log"; then echo "FEHLER: Der Export hat Fehler gemeldet."; exit 1; fi
fi
python3 "$HIER/pakete_teilen.py" "$PROJEKT" "$TMP/alles.zip" "$ZIEL" "$PROJEKT/update"
