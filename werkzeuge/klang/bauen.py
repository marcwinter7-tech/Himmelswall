"""Baut alle Klänge neu: ~/bl/bin/python werkzeuge/klang/bauen.py [effekte|musik|umgebung|Name eines Effekts ...]
Danach einmal `godot --headless --path . --import` laufen lassen. Dauer rund drei Minuten."""
import re
import sys

import effekte
import musik
import umgebung
from bausteine import ZIEL


def schleife_eintragen(pfad, tempo, schlaege):
    """Schreibt Tempo und Schlagzahl in die Import-Datei, damit Godot genau auf dem Takt in die Schleife geht."""
    datei = pfad.with_name(pfad.name + ".import")
    werte = {"loop": "true" if schlaege else "false", "loop_offset": "0.0", "bpm": f"{float(tempo)}", "beat_count": str(schlaege), "bar_beats": "4"}
    if datei.exists():
        text = datei.read_text()
        for k, v in werte.items():
            text = re.sub(rf"(?m)^{k}=.*$", f"{k}={v}", text)
    else:
        text = '[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\n' + "".join(f"{k}={v}\n" for k, v in werte.items())
    datei.write_text(text)


if __name__ == "__main__":
    was = sys.argv[1:] or ["effekte", "musik", "umgebung"]
    einzeln = [w for w in was if w in effekte.LISTE]
    if "effekte" in was or einzeln:
        effekte.bauen(einzeln)
    if "musik" in was:
        for name, (tempo, schlaege) in musik.bauen().items():
            schleife_eintragen(ZIEL / "musik" / f"{name}.ogg", tempo, schlaege)
    if "umgebung" in was:
        for name, (tempo, schlaege) in umgebung.bauen().items():
            schleife_eintragen(ZIEL / "umgebung" / f"{name}.ogg", tempo, schlaege)
