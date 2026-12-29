"""Baut alle Effekte: Name, Zahl der Varianten, Ziel-Lautheit. Häufige Klänge sind mit Absicht leiser.
Die Lautheit ist die der lautesten 0,4 Sekunden (LUFS). Die Klangtabelle in src/klang/klang.gd nennt dieselben Namen."""
from concurrent.futures import ProcessPoolExecutor
from zlib import crc32

import numpy as np

import effekte_bau as bau
import effekte_kampf as kampf
import effekte_welt as welt
import stimmen
from bausteine import *

LISTE = {
    # Stimmen und Schritte der Brocken
    "laeufer_laut": (stimmen, 6, -27), "panzerling_laut": (stimmen, 4, -25), "werfer_laut": (stimmen, 4, -26), "anfuehrer_laut": (stimmen, 3, -21),
    "laeufer_schritt": (stimmen, 5, -32), "panzerling_schritt": (stimmen, 4, -28), "werfer_schritt": (stimmen, 4, -29), "anfuehrer_schritt": (stimmen, 4, -19),
    "werfer_ausholen": (stimmen, 3, -20), "anfuehrer_ruf": (stimmen, 3, -15), "auftauchen": (stimmen, 3, -22), "platten_klappern": (stimmen, 3, -27),
    # Treffer und Tod nach Stoff, Schläge auf die Mauer
    "treffer_stein": (kampf, 4, -23), "treffer_schiefer": (kampf, 3, -23), "treffer_lehm": (kampf, 3, -23), "treffer_schwach": (kampf, 4, -20), "treffer_front": (kampf, 3, -23),
    "tot_stein": (kampf, 4, -18), "tot_schiefer": (kampf, 3, -18), "tot_lehm": (kampf, 3, -18), "anfuehrer_tot": (kampf, 1, -13), "panzer_bricht": (kampf, 2, -17),
    "mauer_hieb": (kampf, 4, -18), "hieb_gross": (kampf, 3, -15), "wurf": (kampf, 3, -22), "einschlag": (kampf, 3, -16), "explosion": (kampf, 3, -17), "splitter_fall": (kampf, 4, -29),
    # Waffen und eigener Körper
    "bogen_spannen": (kampf, 2, -31), "bogen_schuss": (kampf, 4, -21), "pistole_schuss": (kampf, 4, -19), "pistole_laden": (kampf, 1, -25), "pistole_leer": (kampf, 1, -29),
    "getroffen": (kampf, 2, -18), "benommen": (kampf, 1, -19), "turm_schuss": (kampf, 4, -26),
    # Welt
    "glocke": (welt, 4, -18), "glocke_ruhe": (welt, 2, -33), "vorlauf": (welt, 1, -22), "dorfglocke": (welt, 1, -19), "welle_start": (welt, 1, -16), "gehalten": (welt, 1, -17), "durchbruch": (welt, 1, -13),
    "stein_setzen": (welt, 3, -21), "schritt": (welt, 4, -32), "sprung": (welt, 2, -30), "landen": (welt, 2, -27), "aufhelfen": (welt, 1, -21), "schluss": (welt, 1, -16),
    # Bedienung
    "muenze": (welt, 6, -28), "kauf": (welt, 1, -20), "geht_nicht": (welt, 1, -23), "knopf": (welt, 1, -26), "knopf_drueber": (welt, 1, -34), "menue_auf": (welt, 1, -25),
    "menue_zu": (welt, 1, -26), "skill": (welt, 1, -20), "skillpunkte": (welt, 1, -18),
    # Hochbau
    "bau_ruck": (bau, 1, -16), "bau_stein_gross": (bau, 5, -14), "bau_stein_mittel": (bau, 6, -17), "bau_stein_klein": (bau, 6, -20), "bau_pfeiler": (bau, 2, -19), "bau_gesims": (bau, 3, -20),
    "bau_banner": (bau, 2, -24), "bau_schluss": (bau, 1, -11), "bau_grollen": (bau, 1, -22), "bau_jubel": (bau, 1, -20),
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


def _einer(auftrag):
    i, name, v = auftrag
    ort, zahl, ziel = LISTE[name]
    x = fertig(getattr(ort, name)(zufall([411, i, v]), v), ziel)
    stamm = f"{name}_{v + 1}" if zahl > 1 else name
    ordner = ZIEL / "effekte"
    for alt in ordner.glob(stamm + ".*"):
        if alt.suffix in (".wav", ".ogg"):
            alt.unlink()
    if len(x) > LANG * RATE:
        ogg_schreiben(ordner / f"{stamm}.ogg", np.concatenate([np.zeros(128), x, np.zeros(256)]), 4)
    else:
        wav_schreiben(ordner / f"{stamm}.wav", x)


def bauen(nur=None):
    """Baut alle oder nur die genannten Klänge, mehrere gleichzeitig. Die Saat hängt am Namen, neue Klänge verändern also keine alten."""
    auftraege = [(crc32(name.encode()), name, v) for name, (_, zahl, _) in LISTE.items() if not nur or name in nur for v in range(zahl)]
    with ProcessPoolExecutor() as pool:
        list(pool.map(_einer, auftraege))
