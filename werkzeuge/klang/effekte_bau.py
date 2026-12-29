"""Klänge des Hochbaus. Die Schläge löst src/klang/hochbauklang.gd nach dem Plan der Szene aus."""
from bausteine import *
from moos import *
from stoffe import *


# Grundton unter jedem Schlag (MIDI), passend zu den Harmonien der Musik: der Bass steigt mit der Mauer
SCHLAGTON = [38, 38, 40, 40, 41, 41, 43, 43, 45, 45, 45, 45, 47, 47, 47, 47, 48, 48, 48]


def bau_ruck(r, v):
    """Die Krone löst sich: tiefer Ruck, Wurzeln reißen aus dem Lehm, der Boden saugt nach."""
    x = mische(1.5, (0, trommel(r, 49, 0.9), 0.9), (0, pock(r, 120, 0.4, 1.4, 0.8), 0.6), (0.03, knarz(r, 0.95, [(0, 46), (0.95, 9)], 0.8), 0.55),
        (0.12, schmatz(r, 0.55, 170, 520, 170), 0.5), (0.3, klumpen(r, 0.9, 12, (85, 240)), 0.5))
    for t in (0.0, 0.11, 0.17, 0.34, 0.52):
        x += mische(1.5, (t, tief(stein(r, 2.4, 0.25, 0.6), 1800), 0.3))
    return glanz(satt(waldraum(x, r, 0.2, 0.5, 900), 1.9), 350, 4)[:proben(1.6)]


# Grundton unter jedem Schlag (MIDI), passend zu den Harmonien der Musik: der Bass steigt mit der Mauer


def bau_schlag(r, v, gewicht):
    """Ein Quader sinkt in Lehm und Wurzeln und sitzt: Stein ganz kurz, dann weicher, gestimmter Bauch und nasses Nachgeben."""
    g = gewicht
    f = 440 * 2 ** ((SCHLAGTON[v % 19] - 69) / 12)
    f = f if g > 0.55 else 2 * f
    dauer = 0.3 + 0.65 * g ** 2
    x = mische(dauer, (0, trommel(r, f, 0.16 + 0.6 * g ** 2), 0.5), (0, trommel(r, 2 * f, 0.14 + 0.3 * g ** 2), 0.4), (0, pock(r, 360 - 130 * g, 0.4, 1.0, 0.8), 1.0),
        (0, tief(stein(r, 1.0 + 1.6 * g, 0.3, 0.8), 3600), 0.6), (0.02, schmatz(r, 0.05 + 0.07 * g, 560, 240, 260), 0.35 * g))
    if g > 0.8:
        x += mische(dauer, (0, trommel(r, f / 2, 0.8), 0.28), (0.09, knarz(r, 0.3, [(0, 40), (0.3, 14)], 0.9), 0.12), (0.2, klumpen(r, 0.4, 5, (140, 320)), 0.2))
    return tief(glanz(satt(waldraum(x, r, 0.1 + 0.1 * g, 0.2 + 0.25 * g, 1200), 1.5), 300, 6), 6000, 1)


def bau_schluss(r, v):
    """Schlussstein: Der ganze Boden gibt einmal nach, dann klingt der Wald in D-Dur auf."""
    schlaege = [(0, trommel(r, 36.7, 1.6), 0.45), (0, trommel(r, 73.4, 1.4), 0.8), (0, trommel(r, 146.8, 0.9), 0.6), (0, pock(r, 170, 0.45, 1.0, 0.9), 1.0),
        (0, tief(stein(r, 3.0, 0.6, 0.8), 3400), 0.7), (0.03, schmatz(r, 0.2, 420, 160, 260), 0.3), (0.25, klumpen(r, 1.5, 18, (80, 260), 1.3), 0.35)]
    klang = [(0.0, 146.83, 0.8), (0.03, 220.0, 0.55), (0.06, 293.66, 0.6), (0.10, 369.99, 0.5), (0.15, 440.0, 0.4), (0.21, 587.33, 0.25)]
    x = mische(3.6, *schlaege, *[(t, erdglocke(r, f, 3.5 - t, 3.6, 0.4), s * 0.75) for t, f, s in klang])
    return tief(glanz(satt(draussen(x, r, 0.35, 1.5, 1500), 1.6), 350, 6), 5000, 1)[:proben(4.0)] * verlauf(proben(4.0), [(0, 1), (2.6, 1), (4.0, 0)])


def bau_musik(r, marken):
    """Es wächst von unten: atmende Erde, Wurzeln, Trommeln, Streicher Schicht um Schicht, Flöte. Dann Stille, dann geht die Sonne auf."""
    schlag_s, dauer = 60 / 72, 14.6
    n = proben(dauer)
    vor, nach = np.zeros((n, 2)), np.zeros((n, 2))

    def auf(ziel, x, lufs, seite=0.0):
        w = (seite + 1) * np.pi / 4
        x = np.stack([x * np.cos(w), x * np.sin(w)], 1) if x.ndim == 1 else x
        m = min(n, len(x))
        ziel[:m] += x[:m] * db(lufs - lautheit(x))

    def spielen(ziel, noten, lufs, **art):
        auf(ziel, streicher(noten, schlag_s, dauer, r, **art), lufs)

    # Erde: Rauschen, das atmet, immer schneller und größer
    phase = np.cumsum(verlauf(n, [(0, 0.35), (3.3, 0.45), (9.4, 1.3)])) / RATE
    atem = 0.55 + 0.45 * np.sin(2 * np.pi * phase - 1.3)
    wuchs = verlauf(n, [(0, 0.0), (1.0, 0.12), (1.7, 0.4), (3.3, 0.45), (9.3, 1.0), (dauer, 1.0)])
    auf(vor, (tief(braun(n, r), 95) + band(braun(n, r), 110, 480, 1) * 1.3) * atem * wuchs, -27)
    # Wurzeln und Moor
    wurzeln = [(t, knarz(r, d, [(0, a), (d, b)], s) * raender(np.ones(proben(d)), 0.1, 0.2), st) for t, d, a, b, s, st in
        ((0.5, 0.9, 8, 14, 1.1, 0.3), (2.2, 1.0, 22, 9, 0.85, 0.5), (3.9, 1.2, 10, 30, 1.25, 0.55), (5.8, 1.2, 12, 38, 1.3, 0.75), (7.7, 1.6, 14, 62, 1.6, 1.0))]
    auf(vor, mische(dauer, *wurzeln[::2]), -33, -0.6)
    auf(vor, mische(dauer, *wurzeln[1::2]), -33, 0.6)
    moor = np.zeros(n)
    kette(moor, r, 0.4, 9.3, [(0, 170), (0.4, 260), (1, 620)], [(0, 1.5), (0.35, 4), (1, 15)], 1.0, 0.3, 0.7, 1.5)
    auf(vor, moor * wuchs, -34, 0.25)

    # Streicher: jeder Schritt der Harmonie bringt eine neue, höhere Stimme dazu
    spielen(vor, [(0.6, 3.4, 26, 0.3), (0.6, 3.4, 38, 0.35), (2.0, 2.0, 45, 0.25)], -31, an=1.2, ab=0.6, hell=500, spieler=4)
    folge = [(4, 2, 38), (6, 1, 40), (7, 1, 41), (8, 1, 43), (9, 1, 45), (10, 1, 47), (11, 0.4, 48)]
    spielen(vor, [(b, d, m, 0.45 + 0.08 * (b - 4)) for b, d, m in folge] + [(b, d, m - 12, 0.4 + 0.06 * (b - 4)) for b, d, m in folge], -23.5, an=0.16, ab=0.2, hell=900)
    spielen(vor, [(5, 1, 57, 0.35), (6, 1, 55, 0.45), (7, 1, 57, 0.5), (8, 1, 59, 0.6), (9, 1, 60, 0.7), (10, 1, 62, 0.8), (11, 0.4, 64, 0.9)], -26, an=0.3, ab=0.2, hell=1300)
    spielen(vor, [(7, 1, 65, 0.4), (8, 1, 67, 0.55), (9, 1, 69, 0.7), (10, 1, 71, 0.85), (11, 0.4, 72, 1.0), (8, 1, 62, 0.4), (9, 1, 64, 0.55), (10, 1, 67, 0.7), (11, 0.4, 67, 0.8)], -26, an=0.3, ab=0.2, hell=1700)
    spielen(vor, [(9, 1, 76, 0.4), (10, 1, 79, 0.7), (11, 0.4, 79, 1.0)], -30, an=0.35, ab=0.2, hell=2000)
    # Holzflöte ruft die Geste des Hauptthemas, jedes Mal höher
    ruf = [(6, 0.75, 72, 0.55), (6.75, 0.25, 67, 0.5), (7, 0.5, 72, 0.6), (7.5, 0.5, 74, 0.6), (8, 0.75, 79, 0.7), (8.75, 0.25, 74, 0.6), (9, 0.5, 76, 0.75), (9.5, 0.5, 81, 0.75),
        (10, 0.75, 83, 0.85), (10.75, 0.25, 79, 0.75), (11, 0.35, 84, 0.9)]
    auf(vor, floete(ruf, schlag_s, dauer, r, 1.3, 4.6, 0.8), -25.5, -0.25)
    # Weiche Trommeln in die Lücken zwischen den Steinen, gegen Ende ein Wirbel
    puls = [(2, 0.9), (2.35, 0.4), (4.5, 0.4), (4.75, 0.5), (5.5, 0.45), (5.75, 0.6), (6.75, 0.55), (7.25, 0.5), (7.75, 0.65), (8.25, 0.55), (8.75, 0.7)]
    puls += [(9 + 0.125 * i, 0.3 + 0.032 * i) for i in range(1, 19) if i % 2]
    auf(vor, mische(dauer, *[(b * schlag_s, trommel(r, 73.4 if i % 3 else 55, 0.45), v) for i, (b, v) in enumerate(puls)]), -26, 0.15)

    # Sonnenaufgang in D-Dur: erst der Boden, dann Schicht um Schicht das Licht
    spielen(nach, [(12, 3.4, 26, 0.9), (12, 3.4, 38, 0.9), (12, 3.4, 45, 0.7), (12.05, 3.3, 50, 0.8)], -20, an=0.05, ab=1.2, hell=1100)
    spielen(nach, [(12, 1.5, 57, 0.8), (13.5, 0.75, 59, 0.75), (14.25, 1.3, 57, 0.8), (12, 3.5, 62, 0.7), (12.1, 3.4, 66, 0.75)], -19.5, an=0.10, ab=1.2, hell=2000)
    spielen(nach, [(12.4, 1.1, 69, 0.6), (13.5, 0.75, 71, 0.65), (14.25, 1.4, 69, 0.7), (13.5, 2.1, 74, 0.7), (14.25, 1.4, 78, 0.8), (14.25, 1.4, 81, 0.5)], -21.5, an=0.9, ab=1.2, hell=3000)
    auf(nach, hoerner([(12, 1.5, 50, 0.6), (13.5, 0.75, 55, 0.6), (14.25, 1.2, 54, 0.55)], schlag_s, dauer, r, 0.75), -26, 0.3)
    auf(nach, floete([(12.5, 0.75, 74, 0.7), (13.25, 0.25, 69, 0.6), (13.5, 0.5, 74, 0.75), (14, 0.5, 76, 0.8), (14.5, 1.3, 78, 0.8)], schlag_s, dauer, r, 1.2, 4.6, 0.8), -23, -0.2)

    # Vor der Stille ein kurzer Raum, der mit den Klängen verstummt; danach ein größerer, warmer
    vor = vor + falten(vor, hallantwort(0.7, r, 1800, 0.015))[:n] * 0.16
    vor *= verlauf(n, [(0, 1), (marken["stille"] - 0.05, 1), (marken["stille"] + 0.04, 0.22), (marken["stille"] + 0.16, 0.012), (marken["schluss"] - 0.05, 0.0), (dauer, 0)])[:, None]
    nach *= verlauf(n, [(0, 1.35), (marken["schluss"] + 0.5, 1.25), (marken["schluss"] + 1.1, 0.95), (12.3, 1.3), (dauer, 1.2)])[:, None]
    nach = nach + falten(nach, hallantwort(1.7, r, 2600, 0.02))[:n] * 0.28
    aus = vor + nach
    halt = np.zeros(n)
    blase(halt, r, marken["stille"] + 0.30, 540, 1.0, 0.6, 1.8)  # ein einzelner Tropfen in der Stille
    aus += halt[:, None] * 0.012
    return raender(aus * verlauf(n, [(0, 1), (marken["ende"], 1), (dauer - 0.15, 0.0), (dauer, 0)])[:, None], 0.05, 0.3)
