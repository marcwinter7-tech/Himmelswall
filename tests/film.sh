#!/bin/bash
# Dreht einen Vergleichsfilm aus dem echten Spiel, mit Ton. Aufruf: tests/film.sh ZIEL.mp4 SZENE [weitere Angaben, z. B. --art=werfer --grafik=2]
cd "$(dirname "$0")/.." || exit 1
ziel=$1 szene=$2; shift 2
case $szene in
	hochbau) stand='{"stock":1,"kampf_stock":1,"anfuehrer":[1],"muenzen":5000}' ;;
	kauf) stand='{"stock":2,"kampf_stock":2,"anfuehrer":[1],"muenzen":900,"punkte":5}' ;;
	pistole) stand='{"stock":2,"kampf_stock":2,"anfuehrer":[1],"waffen":["jagdbogen","pistole"]}' ;;
	*) stand='{"stock":1}' ;;
esac
# Ohne Hinweiszettel, die verdecken nur das Bild
h=$(grep -o '"id": "[a-z_]*"' src/daten/hinweise.gd | cut -d'"' -f4 | sed 's/.*/"&"/' | paste -sd,)
stand="${stand%\}},\"hinweise\":[$h]}"
o=$(mktemp -d)
XDG_DATA_HOME=$o timeout "${T:-400}" xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --windowed --fixed-fps 30 \
	--write-movie "$o/roh.avi" res://tests/film.tscn -- --regie --laeuten=0 --name=Mia --film="$szene" --stand="$stand" "$@" > "$o/log" 2>&1
grep -E "SCRIPT ERROR|at: .*res://" "$o/log" | sort | uniq -c | head
von=$(sed -n 's/^KLAPPE //p' "$o/log") bis=$(sed -n 's/^SCHLUSS //p' "$o/log")
[ -z "$bis" ] && { echo "$szene: kein Ende"; tail -5 "$o/log"; exit 1; }
von=$((von + 2))
ffmpeg -v error -y -i "$o/roh.avi" -ss "$(bc -l <<< "$von/30")" -t "$(bc -l <<< "($bis-$von)/30")" \
	-vf scale=1280:720 -c:v libx264 -crf 21 -preset fast -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$o/f.mp4" && mkdir -p "$(dirname "$ziel")" && cp "$o/f.mp4" "$ziel"
echo "$szene: $((bis - von)) Bilder, $(du -h "$ziel" | cut -f1)"; rm -rf "$o"
