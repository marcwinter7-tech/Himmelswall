#!/bin/bash
# Leistungstest: tests/leistung.sh [ERGEBNIS.json] [VERGLEICH.json]   Dauert rund 3 Minuten. Der Rechner sollte sonst nichts tun.
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d); trap 'rm -r "${o:?}"' EXIT
S='{"stock":1,"kampf_stock":1,"anfuehrer":[1],"muenzen":5000}'
# Rechenzeit: nacheinander, je dreimal, das beste Mittel zählt
for s in leer brocken60 hochbau; do for n in 1 2 3; do
	XDG_DATA_HOME=$o/d$s$n timeout 60 godot --headless --path . --fixed-fps 60 --audio-driver Dummy res://tests/leistung.tscn -- --regie --laeuten=0 --stand="$S" --szene=$s > "$o/cpu-$s-$n.log" 2>&1
done; done
# Zeichenaufwand: gleichzeitig, hier zählen nur Mengen
bild() { XDG_DATA_HOME=$o/b$1$2 timeout 400 xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --windowed --fixed-fps 8 --audio-driver Dummy res://tests/leistung.tscn -- --regie --laeuten=0 --stand="$S" --szene=$1 --grafik=$2 --sekunden=3 > "$o/bild$2-$1-1.log" 2>&1; }
for g in ${GRAFIK:-1}; do for s in leer brocken60 hochbau; do bild $s $g & done; wait; done
grep -h "SCRIPT ERROR" "$o"/*.log | sort | uniq -c
python3 - "$o" "${1:-}" "${2:-}" <<'P'
import glob, json, os, sys
o, ziel, alt = sys.argv[1:4]
erg = {}
for f in sorted(glob.glob(o + "/*.log")):
    art, szene, _ = os.path.basename(f)[:-4].split("-")
    z = [l[9:] for l in open(f, errors="replace") if l.startswith("LEISTUNG ")]
    if not z:
        print("KEIN ERGEBNIS", art, szene); print("".join(open(f, errors="replace").readlines()[-5:])); continue
    d = json.loads(z[0])
    k = art + " " + szene
    if k not in erg or d["zeit"]["mitte"] < erg[k]["zeit"]["mitte"]:
        erg[k] = d
if ziel: json.dump(erg, open(ziel, "w"), indent=1)
vgl = json.load(open(alt)) if alt else {}
def zeile(name, neu, w, einheit=""):
    a = w(vgl[name]) if name in vgl else None
    return f"{neu}{einheit}" + (f" (vorher {a})" if a is not None else "")
for k, d in erg.items():
    if k.startswith("cpu"):
        print(k, "| Rechenzeit je Bild ms: Mitte", zeile(k, d["zeit"]["mitte"], lambda x: x["zeit"]["mitte"]), "| p95", zeile(k, d["zeit"]["p95"], lambda x: x["zeit"]["p95"]), "| max", zeile(k, d["zeit"]["max"], lambda x: x["zeit"]["max"]), "| Knoten", zeile(k, d["knoten"], lambda x: x["knoten"]))
    else:
        t = lambda x, a: f'{x[a]["mitte"]:.0f}/{x[a]["max"]:.0f}'
        print(k, "| Mitte/Max Aufrufe", zeile(k, t(d, "aufrufe"), lambda x: t(x, "aufrufe")), "| Dreiecke", zeile(k, t(d, "dreiecke"), lambda x: t(x, "dreiecke")), "| Shader nachgeladen", zeile(k, d["shader"], lambda x: x["shader"]), "| Bildspeicher MB", zeile(k, d["speicher_mb"], lambda x: x["speicher_mb"]))
P
