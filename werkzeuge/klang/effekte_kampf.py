"""Kampfklänge: Waffen, Treffer, Brocken, Anführer, Explosionen. Jede Funktion liefert eine Variante."""
import numpy as np

from bausteine import *
from stoffe import *


def bogen_spannen(r, v):
    n = proben(1.0)
    k = knarren(r, 1.0, 16 + 2 * v, 46 + 4 * v, (240, 520, 980, 1650)) * verlauf(n, [(0, 0.25), (0.15, 0.7), (0.6, 0.55), (0.9, 1.0), (1.0, 0.0)])
    sehne = zischen(r, 1.0, [(0, 480), (1.0, 900)], 0.35, [(0, 0), (0.1, 0.5), (0.9, 0.35), (1.0, 0)])
    leder = band(rauschen(n, r), 700, 3200) * verlauf(n, [(0, 0), (0.03, 1), (0.16, 0.1), (1, 0.05)])
    zug = saite(98, 1.0, r, 0.9, 0.3, 0.4, 900) * verlauf(n, [(0, 0), (0.7, 0.1), (0.95, 0.4), (1, 0)])
    return mische(1.02, (0, k, 0.8), (0, sehne, 0.16), (0, norm(leder), 0.22), (0, zug, 0.2))


def bogen_schuss(r, v):
    f = [92, 97, 88, 102][v]
    n = proben(0.55)
    sehne = saite(f, 0.55, r, 0.42, 0.62, 0.42, 3800) * verlauf(n, [(0, 1), (0.05, 0.75), (0.3, 0.3), (0.55, 0)])
    # die Sehne schlägt und gleitet dabei kurz in der Tonhöhe
    schnalz = schlag(n, 520 + 25 * v, 128, 0.010, 0.11, 0.0006)
    arme = holz(r, 235 + 12 * v, 0.3, 0.9)
    klatsch = band(rauschen(n, r), 1100, 6500) * abfall(n, 0.022, 0.0005)
    pfeil = zischen(r, 0.42, [(0, 2100), (0.12, 1500), (0.42, 700)], 0.6, [(0, 0), (0.025, 1), (0.12, 0.45), (0.42, 0)])
    knack = knarren(r, 0.1, 90, 60) * verlauf(proben(0.1), [(0, 1), (0.1, 0)])
    x = mische(0.6, (0, norm(sehne), 1.0), (0, schnalz, 0.8), (0, arme, 0.65), (0, norm(klatsch), 0.34), (0.006, pfeil, 0.2), (0.03, knack, 0.12))
    return draussen(satt(x, 1.5), r, 0.10, 0.4)


def pistole_schuss(r, v):
    x = knall(r, 0.42, 0.9, 74 + 4 * v, 1.0)
    verschluss = metall(r, 1500 + 90 * v, 0.12, 0.05, 6)
    huelse = metall(r, 3900 + 260 * v, 0.3, 0.16, 6)
    schuss = mische(0.7, (0, x, 1.0), (0.034, verschluss, 0.16), (0.21 + 0.02 * v, huelse, 0.05), (0.29 + 0.017 * v, huelse, 0.028))
    return glanz(satt(draussen(schuss, r, 0.34, 0.75, 1900), 1.5), 900, 8)


def pistole_laden(r, v):
    reiben = zischen(r, 0.16, [(0, 900), (0.16, 1900)], 0.8, [(0, 0), (0.05, 1), (0.16, 0)])
    return mische(1.2,
        (0.02, metall(r, 1250, 0.12, 0.05, 6), 0.5), (0.03, holz(r, 330, 0.12), 0.45), (0.10, reiben, 0.18),
        (0.46, reiben[::-1], 0.2), (0.60, holz(r, 250, 0.2, 1.0), 0.75), (0.605, metall(r, 980, 0.2, 0.09, 7), 0.6),
        (0.86, reiben, 0.24), (0.93, metall(r, 1450, 0.1, 0.05, 6), 0.45), (1.02, metall(r, 1150, 0.17, 0.09, 8), 0.8), (1.022, holz(r, 290, 0.15, 1.0), 0.7))


def pistole_leer(r, v):
    return mische(0.18, (0, metall(r, 1700, 0.1, 0.04, 6), 0.6), (0.002, holz(r, 480, 0.12), 0.55), (0.055, metall(r, 2100, 0.08, 0.03, 5), 0.2))


def treffer(r, v):
    """Pfeil oder Kugel schlägt in einen moosigen Brocken: Stein, dumpfer Bauch, ein paar Krümel."""
    s = stein(r, 1.15 + 0.15 * v, 0.3, 0.8)
    bauch = schlag(proben(0.3), 260 - 12 * v, 92, 0.016, 0.16, 0.0008)
    moos = band(rauschen(proben(0.1), r), 250, 1400) * abfall(proben(0.1), 0.05)
    x = mische(0.45, (0, s, 0.9), (0, bauch, 0.6), (0, norm(moos), 0.4), (0.03, geroell(r, 0.25, 34, (0.15, 0.4)), 0.3))
    return glanz(satt(x, 1.4), 700, 4)


def treffer_schwach(r, v):
    """Schwachstelle: derselbe Stein, darüber deutlich hell der Himmelssplitter."""
    f = [1174.7, 1318.5, 1396.9, 1568.0][v]  # d, e, f, g: passt zur Musik
    n = proben(0.55)
    k = kristall(r, f, 0.7, 0.55)
    funkel = mische(0.6, *[(0.02 + 0.03 * i, kristall(r, f * m, 0.3, 0.16), 0.25 / (1 + 0.4 * i)) for i, m in enumerate((1.5, 2.0, 2.67))])
    wucht = schlag(n, 420, 120, 0.014, 0.18, 0.0008)
    return satt(mische(0.75, (0, stein(r, 0.8, 0.25), 0.42), (0, wucht, 0.38), (0.001, k, 0.9), (0, funkel, 0.9)), 1.35)


def treffer_front(r, v):
    """Prallt an der Felsplatte ab: harter, trockener Klack und ein kurzer Abpraller."""
    n = proben(0.3)
    platte = schwinger(n, [410 + 20 * v, 733, 1180, 1610, 2250, 3120], [0.10, 0.08, 0.06, 0.05, 0.04, 0.03], [1, 0.9, 0.7, 0.6, 0.4, 0.3], 0.0005, r)
    ab = zischen(r, 0.24, [(0, 3000), (0.24, 1300)], 0.45, [(0, 0), (0.015, 1), (0.1, 0.3), (0.24, 0)])
    return satt(mische(0.36, (0, stein(r, 0.9, 0.3, 1.3), 0.8), (0, norm(platte), 0.6), (0.012, ab, 0.14), (0, schlag(n, 200, 120, 0.02, 0.09), 0.4)), 1.4)


def brocken_tot(r, v):
    """Ein Brocken platzt: dicker Schlag, Knacken, Geröll."""
    knack = mische(0.3, *[(0.018 * i * r.uniform(0.7, 1.3), stein(r, 1.6 - 0.3 * i, 0.3, 1.2), 0.8 - 0.15 * i) for i in range(4)])
    bauch = schlag(proben(0.5), 210 - 10 * v, 54, 0.035, 0.42, 0.0015)
    staub = band(rauschen(proben(0.7), r), 180, 1500) * abfall(proben(0.7), 0.5, 0.01)
    x = mische(1.2, (0, knack, 0.8), (0, bauch, 0.95), (0.01, norm(staub), 0.3), (0.05, geroell(r, 0.95, 44, (0.25, 1.5), 1.8), 0.6))
    return glanz(satt(x, 1.6), 700, 7)


def brocken_schritt(r, v):
    n = proben(0.4)
    x = mische(0.5, (0, schlag(n, 110, 44 + 3 * v, 0.03, 0.26, 0.004), 1.0), (0.004, stein(r, 3.0, 0.35, 0.5), 0.35), (0.03, geroell(r, 0.3, 26, (0.2, 0.6), 1.5, 6000), 0.3))
    return glanz(satt(x, 1.4), 300, 8)


def anfuehrer_ruf(r, v):
    """Brüllen eines Hügels: grollende Stimme mit langsam wandernden Formanten, Steine reiben mit."""
    dauer = 2.6
    n = proben(dauer)
    f0 = verlauf(n, [(0, 46), (0.35, 74), (1.3, 66), (2.6, 36)]) * np.exp(0.035 * wandern(n, 11, r)) * (1 + 0.06 * v)
    phase = np.cumsum(f0) / RATE
    kehle = (2 * (phase % 1.0) - 1) + 0.7 * (2 * ((phase * 0.5) % 1.0) - 1) + 0.4 * (2 * ((phase * 1.007) % 1.0) - 1)
    kehle *= 1 + 0.45 * gleiten(f0 * 0.37)
    kehle += rauschen(n, r) * 0.35
    aus = np.zeros(n)
    auf = verlauf(n, [(0, 0), (0.4, 1), (1.2, 0.85), (2.6, 0)])[:, None]
    for zu, offen, st in ((210, 430, 1.0), (560, 900, 0.8), (1300, 1900, 0.35), (2400, 2900, 0.16)):
        a = band(kehle, zu * 0.8, zu * 1.2, 1)
        b = band(kehle, offen * 0.8, offen * 1.2, 1)
        aus += (a * (1 - auf[:, 0]) + b * auf[:, 0]) * st
    aus = norm(aus) + 0.6 * norm(tief(kehle, 170))
    aus *= verlauf(n, [(0, 0), (0.09, 0.6), (0.4, 1), (1.4, 0.9), (2.1, 0.35), (2.6, 0)])
    reiben = knarren(r, dauer, 22, 14, (120, 260, 470, 900)) * verlauf(n, [(0, 0.7), (0.3, 0.3), (2, 0.3), (2.6, 0)])
    boden = tief(braun(n, r), 90) * verlauf(n, [(0, 0), (0.3, 1), (1.8, 0.5), (2.6, 0)])
    x = mische(dauer + 0.05, (0, satt(aus, 2.4), 0.85), (0, reiben, 0.3), (0, norm(boden), 0.4), (0.1, geroell(r, 2.0, 9, (0.4, 1.4), 1.1), 0.18))
    return glanz(draussen(x, r, 0.4, 1.8, 1400), 400, 6)


def anfuehrer_tot(r, v):
    """Ein Hügel fällt um: Bersten, Pause, Aufschlag, langes Nachrollen."""
    bersten = mische(0.8, *[(0.09 * i * r.uniform(0.8, 1.2), stein(r, 3.4 - 0.4 * i, 0.6, 1.2), 0.9 - 0.08 * i) for i in range(6)])
    aufschlag = knall(r, 1.4, 3.2, 34, 0.35)
    seufz = zischen(r, 0.9, [(0, 260), (0.9, 90)], 0.8, [(0, 0), (0.1, 1), (0.9, 0)])
    splitter = mische(1.2, *[(0.05 * i, kristall(r, f, 0.9, 0.7), 0.5) for i, f in enumerate((587.3, 880.0, 1174.7, 1760.0))])
    grollen = tief(braun(proben(3.0), r), 130) * verlauf(proben(3.0), [(0, 0.2), (0.7, 1), (3.0, 0)])
    x = mische(3.9, (0, bersten, 0.75), (0.02, schlag(proben(0.8), 150, 46, 0.05, 0.7), 0.7), (0.1, seufz, 0.35), (0.05, splitter, 0.17), (0.72, aufschlag, 1.0),
        (0.1, norm(grollen), 0.38), (0.75, geroell(r, 2.6, 40, (0.4, 3.0), 2.0, 9000), 0.6))
    return glanz(satt(draussen(x, r, 0.3, 1.6, 1500), 1.6), 600, 7)


def explosion(r, v):
    """Zerspringender Himmelssplitter: runder Bauch, Funkeln, Steinchen."""
    b = knall(r, 1.0, 1.9 + 0.15 * v, 46 + 3 * v, 0.6)
    glas = mische(0.8, *[(0.012 + r.uniform(0, 0.13), kristall(r, f, 0.6, 0.4), 0.35) for f in (880, 1318.5, 1760, 2349.3)])
    x = mische(1.5, (0, b, 1.0), (0, glas, 0.3), (0.08, geroell(r, 1.1, 34, (0.2, 1.3), 2.0), 0.42))
    return glanz(satt(draussen(x, r, 0.3, 1.1, 1700), 1.6), 800, 7)


def panzer_bricht(r, v):
    n = proben(0.6)
    platte = schwinger(n, [180, 312, 540, 870, 1310, 1990], [0.35, 0.28, 0.2, 0.14, 0.1, 0.07], [1, 0.9, 0.7, 0.5, 0.4, 0.3], 0.0006, r)
    risse = mische(0.5, *[(0.035 * i, stein(r, 1.1 + 0.3 * i, 0.3, 1.4), 0.8) for i in range(5)])
    x = mische(1.5, (0, risse, 0.8), (0.0, norm(platte), 0.5), (0.13, schlag(n, 170, 50, 0.04, 0.5, 0.002), 1.0), (0.14, stein(r, 4.0, 0.6), 0.6), (0.16, geroell(r, 1.15, 34, (0.3, 1.8), 2.0), 0.6))
    return glanz(satt(x, 1.6), 700, 7)


def wurf(r, v):
    """Ein Werfer schleudert einen Felsen: Anstrengung im Stein, dann fliegt er rauschend los."""
    n = proben(1.1)
    luft = zischen(r, 1.1, [(0, 160), (0.25, 520), (1.1, 210)], 0.9, [(0, 0), (0.22, 1), (0.5, 0.5), (1.1, 0)])
    flattern = luft * (1 + 0.5 * gleiten(verlauf(n, [(0, 7), (1.1, 11)])))
    return satt(mische(1.15, (0, knarren(r, 0.25, 30, 60, (170, 380, 700, 1300)), 0.4), (0.02, flattern, 0.9), (0.17, stein(r, 2.2, 0.4), 0.35), (0.16, schlag(proben(0.4), 150, 60, 0.05, 0.3, 0.01), 0.55)), 1.3)


def einschlag(r, v):
    """Der geworfene Fels trifft die Mauer."""
    x = mische(1.4, (0, knall(r, 0.7, 1.5, 50, 0.4), 0.8), (0, stein(r, 3.2, 0.6, 1.2), 0.75), (0.02, stein(r, 1.8, 0.4), 0.4), (0.07, geroell(r, 1.1, 36, (0.25, 1.5), 2.1), 0.55))
    return glanz(satt(draussen(x, r, 0.2, 0.7, 1800), 1.7), 700, 7)


def splitter_fall(r, v):
    """Steinchen und Splitter rieseln."""
    glas = mische(0.9, *[(r.uniform(0, 0.55), kristall(r, r.uniform(1900, 3600), 0.25, 0.14), r.uniform(0.1, 0.35)) for _ in range(5)])
    return mische(1.1, (0, geroell(r, 0.8, 26, (0.14, 0.5), 1.4), 1.0), (0, glas, 0.5))


def getroffen(r, v):
    """Du wirst getroffen: dumpfer Stoß, Stoff, kurzes Dröhnen."""
    n = proben(0.6)
    stoff = band(rauschen(n, r), 160, 1100) * abfall(n, 0.09, 0.001)
    droehnen = schwinger(n, [196, 293.7, 415], [0.4, 0.3, 0.22], [1.0, 0.5, 0.25], 0.004)
    return satt(mische(0.65, (0, schlag(n, 190, 58, 0.03, 0.3, 0.001), 1.0), (0, norm(stoff), 0.55), (0, stein(r, 1.6, 0.3, 0.7), 0.3), (0.01, norm(droehnen), 0.22)), 1.8)


def benommen(r, v):
    """Umgehauen: Schlag, dann torkelnder, eiernder Glockenschimmer."""
    n = proben(2.0)
    eiern = 1 + 0.028 * np.sin(2 * np.pi * 2.6 * np.arange(n) / RATE) * np.linspace(0.5, 1.4, n)
    x = np.zeros(n)
    for f, s, d in ((587.3, 1.0, 1.8), (622.3, 0.6, 1.5), (880.0, 0.5, 1.2), (1245.0, 0.25, 0.8), (293.7, 0.6, 1.8)):
        x += gleiten(f * eiern * verlauf(n, [(0, 1.04), (2.0, 0.93)])) * abfall(n, d, 0.01) * s
    voegel = mische(1.9, *[(0.3 + 0.21 * i, ton(1174.7 * m, 0.25, 0.16, 0.3) * np.linspace(1, 0.6, proben(0.25)), 0.5 - 0.05 * i) for i, m in enumerate((1.0, 1.26, 0.89, 1.19, 0.84, 1.06))])
    dumpf = satt(mische(0.6, (0, schlag(proben(0.6), 160, 42, 0.05, 0.5, 0.001), 1.0), (0, stein(r, 2.5, 0.4, 0.5), 0.4)), 1.6)
    return mische(2.05, (0, dumpf, 0.95), (0.03, norm(x), 0.6), (0, voegel, 0.34))


def turm_schuss(r, v):
    """Schützenturm: kleiner, schneller Bogen, leichter als der eigene."""
    f = [165, 175, 156, 185][v]
    n = proben(0.35)
    sehne = saite(f, 0.35, r, 0.25, 0.5, 0.4, 3400) * np.linspace(1, 0, n)
    pfeil = zischen(r, 0.25, [(0, 1900), (0.25, 900)], 0.6, [(0, 0), (0.02, 1), (0.25, 0)])
    return satt(mische(0.38, (0, norm(sehne), 0.5), (0, schlag(n, 600, 190, 0.008, 0.08, 0.0006), 0.6), (0, holz(r, 380 + 20 * v, 0.2), 0.5), (0.005, pfeil, 0.26)), 1.3)
