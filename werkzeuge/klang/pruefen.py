"""Misst die fertigen Dateien: Dauer, Lautheit, Spitze, Stille am Anfang, Schwerpunkt des Spektrums, Knackser an den Rändern.
Aufruf: python pruefen.py [--musik] [--bilder ORDNER] [Namensanfang ...]"""
import sys

import numpy as np

from bausteine import *


def bild(pfad, ziel, breite=560, hoehe=220):
    """Spektrogramm mit logarithmischer Tonhöhe (40 Hz bis 16 kHz, waagerechte Linien bei 100, 1000 und 10000 Hz), 70 dB Umfang."""
    from PIL import Image, ImageDraw
    x = lesen(pfad).mean(1)
    fenster = 4096 if len(x) > RATE * 2 else 1024
    x = np.pad(x, fenster // 2)
    stellen = np.linspace(0, len(x) - fenster, breite).astype(int)
    voll = fenster * 4
    s = np.stack([np.abs(np.fft.rfft(x[i:i + fenster] * np.hanning(fenster), voll)) for i in stellen], 1)
    f = np.geomspace(40, 16000, hoehe + 1)[::-1]
    zeilen = [s[int(b / RATE * voll):max(int(b / RATE * voll) + 1, int(a / RATE * voll))].max(0) for a, b in zip(f[:-1], f[1:])]
    d = 20 * np.log10(np.array(zeilen) / s.max() + 1e-9)
    w = np.clip(1 + d / 70, 0, 1)
    farbe = np.stack([np.clip(w * 2.2 - 0.3, 0, 1), np.clip(w * 2.2 - 1.1, 0, 1), np.clip(np.sin(w * 3.1) * 0.6 + np.clip(w * 5 - 4, 0, 1), 0, 1)], 2)
    b = Image.fromarray((farbe * 255).astype(np.uint8))
    stift = ImageDraw.Draw(b)
    for hz in (100, 1000, 10000):
        y = int(np.argmin(np.abs(f - hz)))
        stift.line([(0, y), (breite, y)], fill=(90, 120, 90))
    stift.text((5, 3), f"{pfad.stem}  {len(x) / RATE:.2f} s", fill="white")
    b.save(ziel)


def zeile(pfad):
    x = lesen(pfad)
    m = np.max(np.abs(x), axis=1)
    beginn = int(np.argmax(m > m.max() * 0.1)) / RATE * 1000
    s = np.abs(np.fft.rfft(x.mean(1))) ** 2
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    mitte = float(np.sum(f * s) / np.sum(s))
    anteile = [np.sum(s[(f >= a) & (f < b)]) / np.sum(s) for a, b in ((0, 120), (120, 500), (500, 2000), (2000, 6000), (6000, 22050))]
    rand = max(m[0], m[-1])
    laut = lautheit(x) if len(x) > 8 * RATE else momentan(x)
    return (f"{pfad.stem:20s} {len(x) / RATE:6.2f} s  {laut:6.1f} LUFS  Spitze {echte_spitze(x):6.1f} dB  Beginn {beginn:6.1f} ms  Schwerpunkt {mitte:6.0f} Hz"
        f"  Bänder {' '.join(f'{a * 100:3.0f}' for a in anteile)}  Rand {rand:.4f}")


def musik_pruefen():
    """Schleifennaht und Tonhöhen der Melodie, gemessen an den fertigen Dateien."""
    from thema import MELODIE_A, MELODIE_B, MELODIE_DUNKEL, setzen
    stuecke = {"titel": (72, 72, setzen(MELODIE_A, 8) + setzen(MELODIE_B, 40)), "pause": (72, 64, setzen(MELODIE_A) + setzen(MELODIE_B, 32)),
        "welle": (144, 128, setzen(MELODIE_A, 0, 2) + setzen(MELODIE_B, 32, 2)), "anfuehrer": (144, 128, setzen(MELODIE_A, 0, 2, versatz=-24) + setzen(MELODIE_DUNKEL, 32, 2, versatz=-12))}
    for name, (tempo, schlaege, noten) in stuecke.items():
        x = lesen(ZIEL / "musik" / f"{name}.ogg")
        n = int(schlaege * 60 / tempo * RATE)
        dahinter = 20 * np.log10(float(np.max(np.abs(x[n + 300:]))) + 1e-9)
        sprung = float(np.max(np.abs(x[0] - x[n - 1])))
        ueblich = float(np.percentile(np.max(np.abs(np.diff(x, axis=0)), axis=1), 99.5))
        cent, da = [], 0
        for b, d, m, _ in noten:
            i, k = proben((b + d * 0.25) * 60 / tempo), proben(min(d * 0.6 * 60 / tempo, 0.6))
            s = np.abs(np.fft.rfft(x[i:i + k].mean(1) * np.hanning(k), 1 << 18))
            f = np.fft.rfftfreq(1 << 18, 1 / RATE)
            soll = 440 * 2 ** ((m - 69) / 12)
            nah = (f > soll * 2 ** (-0.6 / 12)) & (f < soll * 2 ** (0.6 / 12))
            feld = (f > 150 if soll > 300 else f > 60) & (f < 3000)
            if s[nah].max() > s[feld].max() * db(-15):
                da += 1
                cent.append(1200 * np.log2(f[nah][s[nah].argmax()] / soll))
        print(f"{name:10s} Schleife {n / RATE:.3f} s ({n} Proben), Datei {len(x)} Proben, dahinter {dahinter:.0f} dB, Sprung am Schleifenpunkt {sprung:.4f}"
            f" (99,5 % aller Schritte sind kleiner als {ueblich:.4f}); Melodie: {da} von {len(noten)} Tönen deutlich, Abweichung im Mittel {np.mean(np.abs(cent)):.1f} Cent")


if __name__ == "__main__":
    args = sys.argv[1:]
    bilder = None
    if "--bilder" in args:
        i = args.index("--bilder")
        bilder = args[i + 1]
        del args[i:i + 2]
    dateien = sorted(p for p in ZIEL.rglob("*") if p.suffix in (".wav", ".ogg"))
    if "--musik" in args:
        musik_pruefen()
        sys.exit()
    gesamt = sum(p.stat().st_size for p in dateien)
    for p in dateien:
        if args and not any(p.stem.startswith(a) for a in args):
            continue
        print(zeile(p))
        if bilder:
            lang = p.parent.name != "effekte"
            bild(p, f"{bilder}/{p.stem}{'_lang' if lang else ''}.png", 1600 if lang else 560, 420 if lang else 220)
    print(f"{len(dateien)} Dateien, {gesamt / 1e6:.2f} MB")
