"""Baut alle Effekte: Name, Zahl der Varianten, Ziel-Lautheit. Häufige Klänge sind mit Absicht leiser.
Die Lautheit ist die der lautesten 0,4 Sekunden (LUFS). Die Klangtabelle in src/klang/klang.gd nennt dieselben Namen."""
import numpy as np

import effekte_kampf as kampf
import effekte_welt as welt
from bausteine import *

LISTE = {
    # Waffen und Treffer
    "bogen_spannen": (kampf, 2, -31), "bogen_schuss": (kampf, 4, -21), "pistole_schuss": (kampf, 4, -19), "pistole_laden": (kampf, 1, -25), "pistole_leer": (kampf, 1, -29),
    "treffer": (kampf, 4, -23), "treffer_schwach": (kampf, 4, -20), "treffer_front": (kampf, 3, -23), "brocken_tot": (kampf, 4, -18), "brocken_schritt": (kampf, 3, -25),
    "anfuehrer_ruf": (kampf, 2, -15), "anfuehrer_tot": (kampf, 1, -13), "explosion": (kampf, 3, -16), "panzer_bricht": (kampf, 2, -17), "wurf": (kampf, 2, -22),
    "einschlag": (kampf, 3, -16), "splitter_fall": (kampf, 3, -28), "getroffen": (kampf, 2, -18), "benommen": (kampf, 1, -18), "turm_schuss": (kampf, 4, -26),
    # Welt
    "glocke": (welt, 1, -18), "dorfglocke": (welt, 1, -19), "welle_start": (welt, 1, -16), "gehalten": (welt, 1, -17), "durchbruch": (welt, 1, -13), "hochbau": (welt, 1, -14),
    "stein_setzen": (welt, 3, -21), "schritt": (welt, 4, -32), "sprung": (welt, 2, -30), "landen": (welt, 2, -27), "aufhelfen": (welt, 1, -21), "schluss": (welt, 1, -16),
    # Bedienung
    "muenze": (welt, 4, -28), "kauf": (welt, 1, -20), "geht_nicht": (welt, 1, -23), "knopf": (welt, 1, -26), "knopf_drueber": (welt, 1, -34), "menue_auf": (welt, 1, -25),
    "menue_zu": (welt, 1, -26), "skill": (welt, 1, -20), "skillpunkte": (welt, 1, -18),
}
LANG = 2.0  # ab dieser Dauer als OGG
DECKE = -1.5


def fertig(x, ziel):
    """Tiefen aufräumen, Enden kappen, auf Ziel-Lautheit bringen, Spitzen begrenzen."""
    x = hoch(x, 28)
    laut = np.abs(x) > np.max(np.abs(x)) * db(-62)
    x = x[:min(len(x), np.flatnonzero(laut)[-1] + proben(0.02))]
    x = raender(x, 0.0003, min(0.25, len(x) / RATE * 0.2))
    for _ in range(4):
        x = begrenzen(x * db(ziel - momentan(x)), DECKE)
    return raender(x, 0.0003, 0.004)


def bauen(nur=None):
    ordner = ZIEL / "effekte"
    for i, (name, (ort, zahl, ziel)) in enumerate(LISTE.items()):
        if nur and name not in nur:
            continue
        for v in range(zahl):
            x = fertig(getattr(ort, name)(zufall([411, i, v]), v), ziel)
            stamm = f"{name}_{v + 1}" if zahl > 1 else name
            for alt in ordner.glob(stamm + ".*"):
                if alt.suffix in (".wav", ".ogg"):
                    alt.unlink()
            if len(x) > LANG * RATE:
                ogg_schreiben(ordner / f"{stamm}.ogg", np.concatenate([np.zeros(128), x, np.zeros(256)]), 4)
            else:
                wav_schreiben(ordner / f"{stamm}.wav", x)
