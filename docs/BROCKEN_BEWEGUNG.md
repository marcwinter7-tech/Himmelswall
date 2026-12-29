# Wie sich Brocken bewegen

Jede Art bewegt sich nach ihrem eigenen Charakter. Die Verformung rechnet die Grafikkarte, ein Zeichenaufruf je Figur. Die Regeln (`src/logik`) wissen davon nichts: Laufweg, Tempo und Trefferzonen bleiben, wie sie sind.

## So greift es ineinander

1. `src/oberflaeche/kampf/brockenfigur.gd` folgt der Stelle aus den Regeln und sagt der Bewegung der Art je Bild: so weit gelaufen, so schnell gedreht, getroffen, besiegt.
2. `src/oberflaeche/kampf/bewegung/ART.gd` (erbt von `grund.gd`) macht daraus wenige Zahlen: Takt, Federn nach Treffern, Hieb, Auftauchen, Tod, Miene. Sie gehen als sieben Viererwerte zur Grafikkarte, nur wenn sie sich ändern.
3. `assets/shader/brocken/ART.gdshaderinc` hat eine Funktion `bewegen(uv2, p, n)`. Sie verschiebt jeden Punkt des Modells. Figur (`ART.gdshader`) und Umriss (`ART_umriss.gdshader`) binden dieselbe Datei ein, darum bewegen sich beide immer genau gleich.

Vorbild ist der Moosläufer: `bewegung/laeufer.gd` und `assets/shader/brocken/laeufer.gdshaderinc`.

## Wem welche Datei gehört

| Datei | Wer ändert sie |
|---|---|
| `src/oberflaeche/kampf/bewegung/ART.gd` | nur wer die Art baut |
| `assets/shader/brocken/ART.gdshaderinc`, `ART.gdshader`, `ART_umriss.gdshader` | nur wer die Art baut |
| `werkzeuge/modelle/brocken_ART.py` | nur wer die Art baut |
| `bewegung/grund.gd`, `bewegung/arten.gd`, `bewegung/alt.gd`, `assets/shader/brocken/kern.gdshaderinc`, `haut.gdshaderinc`, `linie.gdshaderinc`, `werkzeuge/modelle/brocken_teile.py`, `brocken.py` | gemeinsam, nicht ändern. Fehlt dort etwas, in der eigenen Datei überschreiben oder ergänzen und in der Übergabe nennen |
| `assets/modelle/brocken.glb` | wird gebaut und ist bei jedem Bau ein wenig anders (Reihenfolge der Dreiecke), auch ohne Änderung. Zwei Zweige haben dort also immer einen Konflikt. Nicht mischen, sondern nach dem Zusammenführen neu bauen: `python3 werkzeuge/modelle/brocken.py assets/modelle/brocken.glb` |

`arten.gd` verweist schon auf alle Dateien, dort muss niemand etwas eintragen.

Die drei Anführer teilen sich `bewegung/anfuehrer.gd`, einen Shader und `brocken_anfuehrer.py`. Was bei ihnen verschieden ist:
- Maße für den Shader (Drehpunkte, Schrittweite): `static func masse(art) -> Dictionary` überschreiben, Name des `uniform` im Shader und Wert. `brocken_bau.gd` setzt sie für Figur und Umriss, je Art einmal. Das sind gewöhnliche `uniform`, sie brauchen keinen der 16 Plätze.
- Kennwerte (Takt, Wucht, Federn): Im `_init` ist die Art noch nicht bekannt. In `einrichten(f, b, frisch)` nach `b.art` setzen, dann `super.einrichten(f, b, frisch)`.

## Eine Art umstellen

1. Shader anlegen: `laeufer.gdshader` und `laeufer_umriss.gdshader` kopieren und umbenennen (je drei Zeilen), dazu ein eigenes `ART.gdshaderinc` mit `#include "kern.gdshaderinc"` und `void bewegen(vec2 uv2, inout vec3 p, inout vec3 n)`. Maße und Drehpunkte der Art stehen als Konstanten oben in dieser Datei (die alten Werte: `GELENKE` in `brocken_bau.gd`).
2. In `bewegung/ART.gd` statt von `alt.gd` von `grund.gd` erben, `FIGUR` und `UMRISS` auf die neuen Shader setzen, im `_init` die Kennwerte einstellen (Schritte je Meter, Wucht, Federn, Dauer von Auftauchen und Tod). Was anders ablaufen soll, überschreiben, zum Beispiel `treffer()` beim Panzerling. Für den Werfer gibt es `wurfarm` und `stein`: in `werfen()` und `schritt()` setzen, sie kommen im Shader als `tat.z` und `tat.w` an. `platz_hoehe()` sagt, wie hoch über der normalen Körpermitte die Stücke beim Platzen erscheinen, wenn die Todesbewegung ihn anhebt.
3. Im Modell (`brocken_ART.py`) festlegen, was locker sitzt: `locker(m, ab, fuss, laenge)` aus `brocken_teile.py` oder `biege=` beim Bauen. Neue Körperteil-Nummern sind erlaubt (Moosläufer: 6 Brauen, 10 Maul, 11 Zähne). Dann das Modell neu bauen und `godot --headless --path . --import`.
4. Ansehen und nachmessen (siehe unten).

## Werte für den Shader

Godot erlaubt je Figur 16 Plätze (0 bis 15), auf jeden passt ein Viererwert. `kern.gdshaderinc` belegt 0 bis 6, die Plätze 7 bis 15 sind für die Art frei (`instance uniform vec4 name : instance_index(7)`, senden in `_senden()` mit `_setze`).

| Platz | Name | Inhalt |
|---|---|---|
| 0 | `lauf` | Takt, Gang 0..1, Kurvenlage, Eigenart 0..1 |
| 1 | `stoss` | Feder nach Treffern: seitlich, stauchen, vor/zurück, Taumeln 0..1 |
| 2 | `nach` | weiche Feder für alles Lockere |
| 3 | `tat` | Hieb 0..1, Seite, Wurfarm, Stein |
| 4 | `wesen` | Auftauchen 0..1, Tod 0..1, Todesart, Ruhe-Uhr |
| 5 | `miene` | Lid, Blick, Maul, Brauen |
| 6 | `zustand` | Blitz, Feuer, Platte, frei |

Im Modell steht je Punkt in UV2: zuerst die Nummer des Körperteils, dann wie locker er sitzt (0 fest, 1 schwingt frei). Tönung und Glühen stecken wie bisher in UV.

## Regeln, die für jede Art gelten

- **Der Splitter bleibt, wo die Regeln ihn treffen.** Der Kristall (Körperteil 7) macht die Körperbewegung nur gedämpft mit und sein Schwerpunkt bleibt in einem festen Umkreis um den Treffpunkt aus `werte.gd` (beim Moosläufer `TREFFPUNKT`, `SPLITTER_MIT`, `SPLITTER_FREI`). Frei ist er nur, solange er noch im Boden steckt und wenn er stirbt. Nachmessen mit `werkzeuge/splitterprobe.gd`, das Ergebnis muss `"gut": true` sein. Das Werkzeug sucht die Bewegung neben dem Shader der Figur: `ART.gdshader` und `ART.gdshaderinc` müssen gleich heißen.
- **Treffer sind nur fürs Auge.** Zucken, Taumeln und Hit-Stop (`halt`) ändern weder Ort noch Tempo in den Regeln. Im Hit-Stop steht nur diese eine Figur, nie die Spielzeit.
- **Wer stirbt, fängt keine Schüsse mehr ab.** Die Regeln haben den Brocken schon entfernt, wenn die Todesbewegung beginnt. Sie ist kurz (`tod_dauer`), danach kommt das Signal `geplatzt`.
- **Schritte und Schläge melden**, genau in dem Bild, in dem es geschieht. Daran hängen Klang, Staub und Beben:
  - `meldet.emit("schritt", wucht)`: leichter Schritt, Klang und nahe der Mauer ein wenig Staub.
  - `"stampft"`: schwerer Schritt der Großen, Klang, viel Staub und ab Wucht 0.9 bebt die Kamera. Je Schritt entweder `schritt` oder `stampft`, nie beides.
  - `"holt_aus"`, wenn der Schlag beginnt, `"hieb"` beim Einschlag (Klang, Staub, Beben wie `stampft`).
  - `erde` (Erde spritzt), `landet`, `schuetteln`, `taumeln`, `platzt` (Ende der Todesbewegung). Den Klang beim Auftauchen spielt das Kampfbild selbst.
  - Soll der Staub unter dem Fuß oder an der Faust aufwirbeln statt in der Mitte: `wo(was)` überschreiben (Meter, z nach vorn).
- **Einstellungen.** "Helle Blitze" aus: `blitze` ist dann falsch, vom weißen Trefferblitz bleibt nur `MATT` (15 %). Eigene helle Effekte genauso dämpfen. Die Kamera bebt nur über das Signal `beben` vom Kampfbild, die Kamera beachtet dabei "Wackeln".
- **Kein Balancing im Shader.** Maße der Figur ja, aber keine Zahl, die das Spiel schwerer oder leichter macht.
- **Sparsam rechnen.** Teure Abschnitte in `if (wert > 0.0)` setzen, wenn sie meist ruhen (Hieb, Auftauchen, Tod). Der Wert gilt für die ganze Figur, das kostet dann fast nichts.

## Ansehen und messen

- Bühne mit echtem Kampfbild: `xvfb-run -a godot --path . --fixed-fps 30 -s werkzeuge/brockenbuehne.gd -- --szene=nah --art=ART --kahl --bilder=/tmp/nah` (Bilder zu einem Film: `ffmpeg -framerate 30 -i /tmp/nah/%05d.png film.mp4`). `--szene=mauer` zeigt eine Welle von der Mauer aus, `--szene=menge --zahl=60` misst die Leistung.
- Splitter: `xvfb-run -a godot --path . --fixed-fps 30 -s werkzeuge/splitterprobe.gd -- --art=ART`. Die Probe misst nur den Ort. Ob der Splitter im Körper versinkt, sieht sie nicht: von oben ansehen, so wie der Spieler von der Mauer schaut. Beim Moosläufer bleibt das Moos rund um den Splitter deshalb bei ihm (`KRAGEN`).
- Standbild mit festen Werten: `werkzeuge/schaukasten.gd`, zum Beispiel `--wert=tat:0.5/1/0/1`
- Im echten Spiel: `tests/film.sh ZIEL.mp4 brocken --art=ART` (das Werkzeug kommt erst beim Zusammenführen der Pakete ins Repository)
- Ohne Grafikkarte braucht Godot für Bilder einen Vulkan-Treiber, der auf dem Prozessor rechnet (Paket `mesa-vulkan-drivers`).
