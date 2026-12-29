# Himmelswall

3D-Incremental-Game für 1 bis 4 Spieler: Mauer halten, ausbauen, höher bauen. Godot 4.8, GDScript, Windows-Programm mit Selbst-Update. Mit Marc immer Deutsch und einfach reden.

## Befehle
- Starten: `godot --path .` (nach dem Klonen einmal `godot --headless --path . --import`)
- Alle Tests: `tests/alle.sh` (rund 2 Minuten, spielt auch allein und zu viert durch). Balancing: `tests/balancing.sh 2`
- Spiel ohne Mensch, für Bilder und Proben: Angaben stehen oben in `tests/regie.gd`
- Vergleichsfilme mit Ton: `tests/film.sh ZIEL.mp4 hochbau|brocken|bogen|pistole|kauf` (rund 0,65 s Rechenzeit je Bild)
- Leistung: `tests/leistung.sh NEU.json ALT.json` (60 Brocken und Hochbau, Mengen und Rechenzeit, keine echte Bildrate)
- Hochbau: `tests/hochbautest.sh` spielt ihn allein und zu viert durch (rund 40 s), `werkzeuge/hochbaufilm.gd` nimmt ihn ohne Partie auf (Schalter stehen oben in der Datei)
- Klänge bauen: `werkzeuge/klang/bauen.py [NAME]`, prüfen: `tests/klang_test.gd` (Aufruf steht in der Datei). Grundklänge stehen in `werkzeuge/klang/moos.py`
- Windows-EXE: `werkzeuge/exe_bauen.sh`, Ergebnis in `bau/`. Update freigeben: `version.txt` hochzählen, `werkzeuge/freigeben.sh`, dann `update/` nach main

## Ordner
- `src/logik` Spielregeln ohne Bild (`partie.gd` Ablauf, `team.gd` Geld, Preise, Skills, `waffe.gd`, `geschosse.gd`, `brocken.gd`)
- `src/daten` alle Balancing-Werte (`werte.gd`), Skilltree (`skills.json`), Orte, Hinweise
- `src/netz` Mehrspieler; `sitzung.gd` ist die einzige Quelle für alles, was angezeigt wird, auch allein
- `src/speichern` Spielstände mit Versionsnummer, Einstellungen
- `src/oberflaeche` Welt, Bauten, Figuren, Kampfbild, Anzeige, Menüs
- `src/oberflaeche/kampf/bewegung` Bewegung je Brockenart, `assets/shader/brocken` ihre Shader, Anleitung in `docs/BROCKEN_BEWEGUNG.md`
- `src/klang` Klänge abspielen, Musikwahl; `brockenklang.gd` Stimmen und Material, `hochbauklang.gd` Schläge und Musik beim Hochbau
- `src/update`, `start.gd` Selbst-Update; `start.gd` steckt fest in der EXE
- `src/spiel.gd` Titelbild, Starten, Beitreten, Speichern; `src/auf_der_mauer.gd` baut eine laufende Partie auf
- `assets` Modelle, Bilder, Klänge, Schriften, Shader (alles selbst gebaut, Schriften OFL)
- `werkzeuge` Bauskripte: Modelle (Blender), Bilder, Klänge, Pakete
- `tests` Tests, automatische Spieler, Balancing
- `docs` SPIELPLAN, SKILLTREE, SCHNITTSTELLEN (wer redet wie mit wem), ENTSCHEIDUNGEN, IDEEN

## Wichtig
- Keine Zahl fürs Balancing außerhalb von `src/daten`. Nach jeder Änderung daran `tests/balancing.sh`.
- `src/logik` kennt kein Bild. Oberfläche ändert nie selbst etwas, sie bittet die Sitzung.
- Neues Feld im Spielstand: Vorgabe in `Team.neu()` genügt. Andere Bedeutung: `VERSION` und `schritte` in `spielstand.gd`.
- Der private Update-Schlüssel gehört nie ins Repository oder in einen Export. Hier steht nichts Privates, das Repository ist öffentlich.
- Kein `class_name`, keine Autoloads: Update-Pakete werden erst zur Laufzeit geladen. Immer `preload`.

## Stolperfallen
- Die Bodenformel aus `src/logik/gelaende.gd` steht noch einmal in `assets/shader/teilchenflug.gdshaderinc`. Immer beide ändern.
- `assets/modelle/brocken.glb` ist bei jedem Bau ein wenig anders. Bei Konflikten nie mischen, sondern neu bauen: `python3 werkzeuge/modelle/brocken.py assets/modelle/brocken.glb` (braucht `pip install bpy`), dann importieren.
- Der sichtbare Splitter muss am Trefferpunkt der Regeln bleiben. Nach Änderungen an einer Bewegung: `tests/splitter.sh`.
- Der Hochbau bewegt sich nur nach der Uhr und `plan.saat`, nie mit Tween, delta oder freiem Zufall. Stoffe der Welt sind geteilt und überleben sie: im Film gesetzte Werte in `bau_ende()` zurückstellen.
- Lautstärke laufender Klänge nur über Busse ändern, sonst kann Godot abstürzen.
- Ohne Läuten kommt keine Welle. In `tests/regie.gd` läutet der Bot selbst, ohne Bot läutet es nach 17 s, `--laeuten=0` schaltet das ab.
- `godot -s` hängt bei Skriptfehlern für immer: `timeout` davor und das Protokoll lesen.
- In Lambdas mit `match` muss die schließende Klammer auf eine eigene Zeile.
- Die Krone der Mauer bleibt bei y = 0, beim Hochbauen sinkt die Welt darunter.
- Modelle: Tönung und Glühen stecken in UV, Körperteil und Biegung in UV2 (`werkzeuge/modelle/bau.py`). Shader-Instanzwerte brauchen feste `instance_index`.
- Bilder ohne Grafikkarte: mit `--fixed-fps 20` und `--bilder` (zeichnet die Welt nur kurz vor jedem Bild). Wird beim Beenden noch ein Shader übersetzt, hängt Godot für immer: immer über `src/ausgang.gd` beenden, nie nur `quit()`.
- GitHub nimmt keine Datei über 100 MB, darum drei Pakete (kern, bilder, klang). Die EXE gehört nicht ins Repository.
