"""Hörproben: dieselben Momente in mehreren Klangrichtungen, gleich laut und mit genau gleichem Ablauf.
Aufruf: ~/bl/bin/python werkzeuge/klang/proben/szenen.py ORDNER [--nur RICHTUNG] [--messen] [--szene NAME ...]
Schreibt ORDNER/RICHTUNG_SZENE.mp3 und gibt Messwerte aus. Eine Richtung ist eine Datei richtung_NAME.py (siehe LAUTE).
Dieser Ordner verschwindet, sobald eine Richtung gewählt ist."""
import importlib
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from bausteine import *

RICHTUNGEN = ["bisher", "stein", "moos", "hohl"]
S = 5 / 12  # Raster: eine Achtel bei Tempo 72
MARKEN = {"ruck": 4 * S, "aufbau": 8 * S, "details": 18 * S, "stille": 22.75 * S, "schluss": 24 * S, "ende": 32 * S}
# Name: (Zahl der Varianten, Lautheit der lautesten 0,4 s in LUFS). Jede Funktion hat die Form name(r, v) und liefert ein Mono-Feld.
LAUTE = {
    "laeufer_laut": (4, -25), "laeufer_schritt": (4, -30), "panzer_laut": (2, -23), "werfer_aus": (2, -22), "anfuehrer_ruf": (1, -15),
    "treffer": (4, -22), "treffer_schwach": (2, -20), "tot": (3, -18), "glocke": (3, -17),
    "bau_ruck": (1, -17), "bau_schluss": (1, -12),
}
# Jede Szene ist in allen Richtungen gleich laut, sonst gewinnt beim Vergleichen immer die lautere
SZENENLAUT = {"laeufer": -24, "andere": -21, "treffer": -21, "tod": -20, "glocke": -20, "alltag": -21, "hochbau": -15}
# Einrastende Steine: (Zeit in S, Gewicht 0..1). Erst einzelne große, dann immer dichter.
SCHLAEGE = [(8, 1.0), (10, 0.9), (12, 0.95), (13, 0.6), (14, 0.9), (15, 0.6), (16, 0.95), (17, 0.65), (18, 0.9), (18.5, 0.45), (19, 0.6), (19.5, 0.45),
    (20, 0.85), (20.5, 0.5), (21, 0.65), (21.5, 0.5), (22, 0.9), (22.25, 0.4), (22.5, 0.5)]


def laut(x, ziel):
    x = hoch(np.asarray(x, float), 28)
    x = raender(x, 0.0003, min(0.2, len(x) / RATE * 0.2))
    if np.max(np.abs(x)) < 1e-6:  # gibt es in dieser Richtung nicht
        return np.zeros(len(x))
    for _ in range(3):
        x = begrenzen(x * db(ziel - momentan(x)), -1.5)
    return x


def platz(teile, dauer):
    """[(Sekunde, Mono oder Stereo, dB, Seite -1..1)] zu einer Stereospur."""
    aus = np.zeros((proben(dauer), 2))
    for t, x, pegel, seite in teile:
        if x.ndim == 1:
            w = (seite + 1) * np.pi / 4
            x = np.stack([x * np.cos(w), x * np.sin(w)], 1) * 1.25
        i = proben(t) if t > 0 else 0
        m = min(len(x), len(aus) - i)
        aus[i:i + m] += x[:m] * db(pegel)
    return aus


def szenen(m):
    """Baut alle Szenen einer Richtung. m ist das Modul."""
    k = {}
    for i, (name, (zahl, ziel)) in enumerate(LAUTE.items()):
        k[name] = [laut(getattr(m, name)(zufall([77, i, v]), v), ziel) for v in range(zahl)]
    wahl = zufall(5)

    def lauf(ab, bis, takt, von_seite, zu_seite, von_db, zu_db):
        """Ein Moosläufer hüpft vorbei: Schritte, dazwischen seine Stimme."""
        teile, t, n = [], ab, 0
        while t < bis:
            a = (t - ab) / (bis - ab)
            teile.append((t, k["laeufer_schritt"][n % 4], von_db + (zu_db - von_db) * a, von_seite + (zu_seite - von_seite) * a))
            t += takt * wahl.uniform(0.9, 1.1)
            n += 1
        return teile

    aus = {}
    l, tr, gl = k["laeufer_laut"], k["treffer"], k["glocke"]
    aus["laeufer"] = platz(lauf(0.1, 5.6, 0.29, -0.7, 0.5, -3, 3) + [(0.5, l[0], 0, -0.5), (1.9, l[1], 0, -0.2), (3.1, l[2], 1, 0.1), (4.3, l[3], 1, 0.35), (5.3, l[1], -4, 0.5)], 6.6)
    aus["andere"] = platz([(0.1, k["panzer_laut"][0], 0, -0.3), (1.9, k["panzer_laut"][1], 0, -0.3), (3.9, k["werfer_aus"][0], 0, 0.3), (5.6, k["werfer_aus"][1], 0, 0.3), (7.5, k["anfuehrer_ruf"][0], 0, 0)], 11.5)
    aus["treffer"] = platz([(0.1, tr[0], 0, 0), (0.65, tr[1], 0, 0.1), (1.2, tr[2], 0, -0.1), (1.75, tr[3], 0, 0), (2.7, k["treffer_schwach"][0], 0, 0), (3.6, k["treffer_schwach"][1], 0, 0.1)], 4.9)
    aus["tod"] = platz([(0.1, tr[0], 0, 0), (0.4, k["tot"][0], 0, 0), (2.0, k["tot"][1], 0, -0.3), (3.6, k["tot"][2], 0, 0.3)], 5.6)
    aus["glocke"] = platz([(0.1, gl[0], 0, 0), (3.4, gl[1], 0, 0), (6.7, gl[2], 0, 0)], 11.0)

    # Alltag: Glocke, sechs Moosläufer kommen näher, Bogenschüsse, Treffer, ein Werfer holt aus. Dazu der Wind des Spiels.
    import effekte_kampf as kampf
    bogen = [laut(kampf.bogen_schuss(zufall([9, v]), v), -21) for v in range(4)]
    wurf = laut(kampf.wurf(zufall(3), 0), -23)
    wind = lesen(ZIEL / "umgebung" / "wind.ogg")[:proben(24)] * db(3)
    teile = [(0, wind, 0, 0), (0.3, gl[1], -1, 0.3)]
    for i in range(6):
        teile += lauf(3.4 + 0.5 * i, 9.0 + 1.9 * i, 0.27 + 0.015 * i, wahl.uniform(-0.9, 0.9), wahl.uniform(-0.6, 0.6), -13, -4)
    for i, t in enumerate((4.2, 6.1, 8.3, 11.6, 14.0, 17.2)):
        teile.append((t, l[i % 4], -5 + 0.4 * i, wahl.uniform(-0.7, 0.7)))
    for i, t in enumerate((5.4, 7.2, 8.8, 10.4, 12.2, 13.6, 15.2, 16.8, 18.4)):
        teile.append((t, bogen[i % 4], 0, 0))
        seite = wahl.uniform(-0.5, 0.5)
        teile.append((t + 0.42, k["treffer_schwach"][i % 2] if i % 4 == 3 else tr[i % 4], -2, seite))
        if i % 3 == 1 or i % 4 == 3:
            teile.append((t + 0.47, k["tot"][i % 3], -2, seite))
    teile += [(10.9, k["werfer_aus"][0], 0, -0.6), (11.8, wurf, 0, -0.5), (16.0, k["panzer_laut"][0], -2, 0.6), (19.2, l[2], -1, -0.4), (20.4, l[0], -3, 0.5)]
    aus["alltag"] = platz(teile, 23.0)

    # Hochbau: Musikbett der Richtung, darauf die Schläge genau im Raster, Stille, Schlussstein
    r = zufall(31)
    bett = np.asarray(m.bau_musik(zufall(32), MARKEN), float)
    bett = bett * db(-19 - lautheit(bett))
    teile = [(0, bett, 0, 0), (MARKEN["ruck"], k["bau_ruck"][0], 0, 0)]
    for i, (t, g) in enumerate(SCHLAEGE):
        teile.append((t * S, laut(m.bau_schlag(r, i, g), -21 + 5.5 * g + 0.12 * i), 0, 0.75 * np.sin(i * 2.1) * (1.1 - g)))
    teile.append((MARKEN["schluss"], k["bau_schluss"][0], 0, 0))
    aus["hochbau"] = platz(teile, 14.6)
    for name, x in aus.items():
        x = raender(x, 0.002, 0.5)
        for _ in range(3 if np.max(np.abs(x)) > 1e-5 else 0):
            x = begrenzen(x * db(SZENENLAUT[name] - lautheit(x)), -1.5)
        aus[name] = x
    return aus, k


def zeile(name, x):
    """Messwerte: Dauer, Lautheit, Spitze, Schwerpunkt, Anteil schriller Höhen (2,5 bis 6 kHz und darüber), Ausklang auf -20 dB, Rauschanteil."""
    mono = x if x.ndim == 1 else x.mean(1)
    if np.max(np.abs(mono)) < 1e-5:
        return f"{name:26s} fehlt in dieser Richtung"
    s = np.abs(np.fft.rfft(mono)) ** 2 + 1e-20
    f = np.fft.rfftfreq(len(mono), 1 / RATE)
    g = np.sum(s)
    schwer = np.sum(f * s) / g
    baender = [100 * np.sum(s[(f >= a) & (f < b)]) / g for a, b in ((0, 120), (120, 500), (500, 2500), (2500, 6000), (6000, 22050))]
    hue = np.sqrt(np.convolve(mono ** 2, np.ones(441) / 441, "same"))
    ab = np.flatnonzero(hue > hue.max() * 0.1)[-1] - int(np.argmax(hue))
    nutz = s[(f > 60) & (f < 8000)]
    nutz = np.add.reduceat(nutz, np.arange(0, len(nutz), max(1, len(nutz) // 400)))
    flach = np.exp(np.mean(np.log(nutz))) / np.mean(nutz)
    l = lautheit(x) if len(mono) > 3 * RATE else momentan(x)
    return (f"{name:26s} {len(mono) / RATE:5.2f} s {l:6.1f} LUFS Spitze {echte_spitze(x):5.1f} dB Schwerpunkt {schwer:5.0f} Hz Bänder {' '.join(f'{b:3.0f}' for b in baender)}"
        f"  bis -20 dB {ab / RATE:5.2f} s  Rauschanteil {flach:.3f}")


def richtung_bauen(args):
    name, ordner, nur, einzeln = args
    m = importlib.import_module("richtung_" + name)
    aus, k = szenen(m)
    text = []
    if einzeln:
        text += [zeile(f"{name}:{n}_{v + 1}", x) for n, l in k.items() for v, x in enumerate(l)]
    for s, x in aus.items():
        if nur and s not in nur:
            continue
        text.append(zeile(f"{name}_{s}", x))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libmp3lame", "-b:a", "160k", f"{ordner}/{name}_{s}.mp3"],
            input=x.astype("<f4").tobytes(), check=True)
    return "\n".join(text)


if __name__ == "__main__":
    ordner = Path(sys.argv[1])
    ordner.mkdir(parents=True, exist_ok=True)
    wer = [sys.argv[sys.argv.index("--nur") + 1]] if "--nur" in sys.argv else RICHTUNGEN
    nur = sys.argv[sys.argv.index("--szene") + 1:] if "--szene" in sys.argv else None
    with ProcessPoolExecutor(4) as pool:
        for text in pool.map(richtung_bauen, [(w, ordner, nur, "--messen" in sys.argv) for w in wer]):
            print(text)
