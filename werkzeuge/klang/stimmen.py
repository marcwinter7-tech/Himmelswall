"""Stimmen, Schritte und Auftritte der Brocken. Jede Funktion liefert eine Variante. Keine menschlichen Laute."""
from bausteine import *
from moos import *
from stoffe import *


def laeufer_laut(r, v):
    """Gluckern in schnellen Blasenketten: fragend, schnatternd, zufrieden, aufgeregt."""
    dauer = (0.62, 0.78, 0.85, 0.72)[v]
    x = np.zeros(proben(dauer))
    if v == 0:  # zwei kleine Glucker, dann fragend nach oben
        kette(x, r, 0.0, 0.10, [(0, 430), (1, 330)], [(0, 34), (1, 34)])
        kette(x, r, 0.19, 0.50, [(0, 360), (0.45, 420), (1, 980)], [(0, 26), (1, 48)], 1.0, 0.05)
    elif v == 1:  # Schnattern: fünf Häppchen, jedes kippt nach unten
        for i, h in enumerate((620, 760, 560, 840, 500)):
            ab = 0.135 * i + r.uniform(0, 0.012)
            kette(x, r, ab, ab + 0.085, [(0, h), (0.3, h * 1.18), (1, h * 0.62)], [(0, 52), (1, 40)], 0.75 + 0.08 * (i % 2), 0.05)
    elif v == 2:  # zufrieden: rund und langsamer werdend nach unten, am Ende ein dicker Blubb
        kette(x, r, 0.0, 0.52, [(0, 520), (0.25, 640), (1, 270)], [(0, 38), (1, 13)], 0.9, 0.05, 0.5, 1.4)
        blase(x, r, 0.60, 235, 1.0, 0.9, 1.7)
        blase(x, r, 0.68, 390, 0.35, 0.7)
    else:  # aufgeregt: zwei Läufe nach oben, der zweite höher, dann ein Purzeln
        kette(x, r, 0.0, 0.19, [(0, 380), (1, 860)], [(0, 40), (1, 60)], 0.8, 0.04)
        kette(x, r, 0.25, 0.45, [(0, 480), (1, 1220)], [(0, 44), (1, 66)], 1.0, 0.04)
        kette(x, r, 0.48, 0.62, [(0, 900), (1, 420)], [(0, 40), (1, 26)], 0.6, 0.08)
    atem = band(rauschen(len(x), r), 350, 1500, 1) * tief(np.abs(x), 18)
    x = koerper(x + norm(atem) * 0.12 * np.max(np.abs(x)), [(f * 1.5, d * 0.7, s) for f, d, s in STAMM], 0.35)
    return glanz(satt(x, 1.5), 900, 4)


def laeufer_schritt(r, v):
    """Hüpfer ins nasse Moos: kleiner Tupfer, das Polster gibt nach und lässt eine Blase los."""
    x = mische(0.22, (0, pock(r, (300, 345, 270, 320)[v], 0.12, 1.3, 0.8), 0.8))
    for t in r.uniform(0.012, 0.07, 5):
        blase(x, r, t, r.uniform(450, 1000), 0.2, 0.6, 0.6)
    for i, f in enumerate(((520, 760), (640, 480), (430, 690), (720, 560))[v]):
        blase(x, r, 0.075 + 0.024 * i, f, 0.26, 0.6, 0.9)
    return tief(x, 5200, 1)


def panzerling_laut(r, v):
    """Schweres Kauen im Lehm: mahlen, schmatzen, schlucken."""
    dauer = (1.45, 1.6)[v]
    n = proben(dauer)
    bisse = ((0.0, 0.42), (0.5, 0.52)) if v == 0 else ((0.0, 0.30), (0.36, 0.30), (0.74, 0.46))
    punkte, teile = [(0, 0)], []
    for ab, d in bisse:
        punkte += [(ab + 0.03, 0.25), (ab + d * 0.55, 1.0), (ab + d, 0.12)]
        teile += [(ab + d * 0.35, schmatz(r, d * 0.55, 190, 480 + 60 * v, 150), 0.6), (ab + d * 0.5, pock(r, 135 - 10 * v, 0.3, 2.2, 0.6), 0.7)]
    ende = bisse[-1][0] + bisse[-1][1]
    mahl = kehle(r, dauer, [(0, 25), (ende, 34), (dauer, 18)], [([(0, 96), (ende, 116)], 0.13, 1.0), ([(0, 205), (ende, 240)], 0.09, 1.0), ([(0, 335), (ende, 410)], 0.06, 0.9),
        ([(0, 560), (ende, 690)], 0.035, 0.7), ([(0, 1150), (ende, 1300)], 0.016, 0.45)], 0.3)
    sand = band(braun(n, r), 220, 1300, 1) * (0.3 + np.abs(wandern(n, 22, r)))
    h = verlauf(n, punkte + [(dauer, 0)])
    x = mische(dauer, (0, norm(mahl * h), 0.8), (0, norm(sand * h), 0.35), *teile)
    blase(x, r, ende + 0.12, 150, 0.85, 1.0, 1.9)  # Schlucken
    blase(x, r, ende + 0.21, 230, 0.4, 0.9, 1.5)
    return glanz(satt(waldraum(x, r, 0.15), 1.8), 500, 7)[:proben(1.7)]


def werfer_ausholen(r, v):
    """Der hohle Stamm wird gebogen: Knarren, das immer schneller und enger wird, bis er zum Zerreißen gespannt ist."""
    dauer = (1.0, 1.06)[v]
    n = proben(dauer)
    takt = [(0, 9), (dauer * 0.5, 22), (dauer, 74)] if v == 0 else [(0, 14), (dauer * 0.35, 15), (dauer * 0.6, 34), (dauer, 66)]
    x = knarz(r, dauer, takt, 1.55, [(f * (1.0 - 0.1 * v), d, s) for f, d, s in STAMM])
    luft = sum(band(rauschen(n, r), f * 0.9, f * 1.12, 1) for f in (150, 250, 420)) * verlauf(n, [(0, 0.1), (dauer * 0.9, 1), (dauer, 0.7)])
    x = x * verlauf(n, [(0, 0.45), (dauer * 0.5, 0.6), (dauer * 0.93, 1.0), (dauer, 0.6)]) + norm(luft) * 0.2
    teile = [(dauer * a, stein(r, 1.6, 0.12, 0.25), 0.22) for a in (0.0, 0.31 + 0.1 * v, 0.62)]  # Fasern reißen
    for a in (0.12, 0.4, 0.55, 0.75):
        blase(x, r, dauer * a, r.uniform(280, 520), 0.35, 0.9, 1.2)  # Wasser wird herausgedrückt
    x = mische(dauer + 0.08, (0, x, 0.9), *[(t, tief(k, 1700), s) for t, k, s in teile])
    return glanz(satt(waldraum(x, r, 0.14, 0.2), 1.6), 700, 6)[:proben(1.2)]


def anfuehrer_ruf(r, v):
    """Ein Hang rutscht ab, und darunter atmet das Moor: Einatmen, Grollen, das sich öffnet, Klumpen, letzte große Blasen."""
    dauer = 3.2
    n = proben(dauer)
    h = verlauf(n, [(0, 0), (0.3, 0.22), (0.5, 0.18), (0.72, 0.9), (0.92, 0.75), (1.22, 0.13), (1.4, 0.13), (1.68, 1.0), (2.05, 0.7), (2.6, 0.12), (3.2, 0)])
    auf = lambda zu, offen: [(0, zu), (0.72, offen * 0.9), (1.35, zu), (1.75, offen * 1.1), (2.8, zu * 0.85)]
    grollen = kehle(r, dauer, [(0, 20), (0.72, 40), (1.35, 27), (1.75, 47), (2.6, 22), (3.2, 13)], [(auf(78, 98), 0.16, 0.65), (auf(150, 215), 0.10, 1.0), (auf(265, 390), 0.07, 1.0),
        (auf(450, 640), 0.045, 0.8), (auf(760, 1050), 0.028, 0.5), (auf(1300, 1700), 0.015, 0.25)], 0.22)
    hang = band(braun(n, r), 130, 900, 1) * (0.35 + np.abs(wandern(n, 17, r)))
    moor = tief(braun(n, r), 120) * (1 + 0.3 * wandern(n, 5, r))
    x = norm(grollen * h) + norm(hang * h) * 0.4 + norm(moor * h) * 0.2
    kette(x, r, 0.05, 0.6, [(0, 120), (1, 300)], [(0, 9), (1, 24)], 0.3, 0.2, 0.7, 1.6)
    kette(x, r, 1.0, 2.9, [(0, 330), (0.5, 260), (1, 130)], [(0, 15), (1, 5)], 0.42, 0.28, 0.8, 1.8)
    rutsch = klumpen(r, 1.5, 20, (75, 230), 1.6)
    geroell_dumpf = geroell(r, 1.2, 24, (1.0, 3.0), 1.6, 1500)
    x = mische(3.4, (0, norm(x), 0.95), (1.6, norm(rutsch), 0.42), (1.6, norm(geroell_dumpf), 0.2))
    return glanz(satt(waldraum(x, r, 0.2, 0.5, 1000), 1.4), 260, 7)[:proben(3.5)]
