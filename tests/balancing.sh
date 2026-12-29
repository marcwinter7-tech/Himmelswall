#!/bin/bash
# Rechnet alle Balancing-Fälle gleichzeitig. Aufruf: tests/balancing.sh [LÄUFE] [SEKUNDEN RUHE VOR DEM LÄUTEN]
cd "$(dirname "$0")/.."
echo "Spieler Treffer Skills      Stock2 Stock3  Ende  Durchbr. 1.Kauf laengste-Pause Kaeufe  Mauer übrig S1/S2/S3 (Zeiten in Minuten)"
seq 0 11 | xargs -P "$(nproc)" -I{} sh -c 'timeout 300 godot --headless --path . -s tests/balancing.gd -- --laeufe='"${1:-12}"' --fall={} --ruhe='"${2:-17}"' 2>&1 | grep -E " %|SCRIPT ERROR" | sed "s/^/{} /"' | sort -n | cut -d' ' -f2-
