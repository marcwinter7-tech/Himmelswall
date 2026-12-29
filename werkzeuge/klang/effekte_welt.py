"""Klänge der Welt und der Bedienung: Mauer, Glocken, Schritte, Münzen, Menüs, Belohnungen.
Alles, was einen Ton hat, steht in D-Dorisch wie die Musik."""
import numpy as np

from bausteine import *
from stoffe import *

D4, E4, F4, G4, A4, H4, C5, D5, E5, F5, G5, A5, C6, D6, E6, A6 = (293.66, 329.63, 349.23, 392.0, 440.0, 493.88, 523.25,
    587.33, 659.26, 698.46, 783.99, 880.0, 1046.5, 1174.66, 1318.51, 1760.0)


def zupf(r, freq, sekunden=1.2, t60=1.4, hell=0.55):
    """Laute mit doppelter Saite, für Bedien- und Belohnungsklänge."""
    x = saite(freq, sekunden, r, t60, hell, 0.2, 4200) + 0.8 * saite(freq * 1.0016, sekunden, r, t60, hell, 0.2, 4200)
    bauch = schwinger(len(x), [115, 205, 390], [0.12, 0.09, 0.05], [1, 0.7, 0.4], 0.002)
    return norm(norm(glocke_eq(x, 260, 1.0, 4)) + bauch * 0.18)


def muenze(r, v):
    """Hell und kurz: zwei kleine Goldstücke stoßen aneinander."""
    f = [2349.3, 2637.0, 2093.0, 3136.0][v]
    a = metall(r, f, 0.3, 0.22, 6, 0.93)
    b = metall(r, f * 1.335, 0.3, 0.26, 6, 0.93)
    warm = ton(f / 2, 0.2, 0.12, 0.2)
    return tief(mische(0.36, (0, a, 0.5), (0.042, b, 0.75), (0.0, warm, 0.25)), 9500)


def kauf(r, v):
    """Münzen auf den Tresen, Holzstempel, froher Zweiklang."""
    muenzen = mische(0.5, *[(0.035 * i * r.uniform(0.8, 1.2), muenze(r, i % 4), 0.5) for i in range(4)])
    x = mische(1.3, (0, holz(r, 210, 0.25, 1.0), 0.7), (0.0, muenzen, 0.34), (0.10, zupf(r, D5), 0.55), (0.19, zupf(r, A5), 0.6), (0.19, zupf(r, D4), 0.35), (0.19, kristall(r, D6, 0.7, 0.5), 0.10))
    return falten_kurz(x, r)


def falten_kurz(x, r, anteil=0.16, sekunden=0.45):
    h = hallantwort(sekunden, r, 5000, 0.006, False, 0.5)
    nass = falten(x, h)
    nass[:len(x)] = x + nass[:len(x)] * anteil * 1.0
    nass[len(x):] *= anteil
    return nass


def geht_nicht(r, v):
    """Freundliches Nein: zweimal dumpf auf leeres Holz, nach unten."""
    return mische(0.42, (0, holz(r, 196, 0.2, 1.2), 0.8), (0, ton(174.6, 0.2, 0.13, 0.3), 0.6), (0.125, holz(r, 156, 0.26, 1.3), 0.9), (0.125, ton(138.6, 0.26, 0.17, 0.3), 0.7))


def knopf(r, v):
    return mische(0.2, (0, holz(r, 520, 0.12, 0.8), 0.8), (0.0, metall(r, 2100, 0.08, 0.03, 5), 0.10), (0.004, ton(D5, 0.16, 0.09, 0.3), 0.5))


def knopf_drueber(r, v):
    return mische(0.09, (0, holz(r, 880, 0.07, 0.5), 0.6), (0, ton(A5, 0.08, 0.045, 0.2), 0.5))


def menue_auf(r, v):
    """Holzklappe und Pergament, aufsteigend."""
    papier = band(rauschen(proben(0.3), r), 900, 5200) * verlauf(proben(0.3), [(0, 0), (0.05, 1), (0.1, 0.35), (0.17, 0.8), (0.3, 0)])
    return falten_kurz(mische(0.7, (0, holz(r, 240, 0.2, 1.0), 0.7), (0.01, norm(papier), 0.14), (0.03, zupf(r, A4, 0.6, 0.7), 0.4), (0.10, zupf(r, D5, 0.6, 0.7), 0.45)), r)


def menue_zu(r, v):
    papier = band(rauschen(proben(0.2), r), 700, 3800) * verlauf(proben(0.2), [(0, 0), (0.04, 1), (0.2, 0)])
    return falten_kurz(mische(0.6, (0, norm(papier), 0.12), (0.0, zupf(r, D5, 0.4, 0.4), 0.35), (0.07, zupf(r, A4, 0.5, 0.45), 0.4), (0.13, holz(r, 200, 0.2, 1.1), 0.7)), r)


def skill(r, v):
    """Ein Stern im Skilltree geht an: aufsteigendes Funkeln über einem warmen Ton."""
    n = proben(1.6)
    warm = (gleiten(np.full(n, D4)) + 0.5 * gleiten(np.full(n, A4)) + 0.25 * gleiten(np.full(n, D5))) * verlauf(n, [(0, 0), (0.12, 1), (0.5, 0.6), (1.6, 0)])
    sterne = [(0.055 * i, kristall(r, f, 1.2, 1.1), 0.75) for i, f in enumerate((D5, G5, A5, D6, E6))]
    zug = zischen(r, 0.5, [(0, 700), (0.4, 3200), (0.5, 3400)], 0.5, [(0, 0), (0.3, 1), (0.5, 0)])
    return falten_kurz(mische(1.7, (0, norm(warm), 0.16), (0, zug, 0.12), *sterne, (0.0, zupf(r, D4), 0.5)), r, 0.3, 1.0)


def skillpunkte(r, v):
    """Punkte erhalten: drei gezupfte Schritte nach oben (der Anfang des Hauptthemas umgedreht) und ein Schimmer."""
    schritte = [(0.0, D5, 0.6), (0.14, E5, 0.6), (0.28, G5, 0.65), (0.46, A5, 0.85)]
    teile = [(t, zupf(r, f, 1.4, 1.6), s) for t, f, s in schritte] + [(t, kristall(r, f * 2, 0.8, 0.6), s * 0.22) for t, f, s in schritte]
    return falten_kurz(mische(2.2, *teile, (0.46, zupf(r, D4, 1.5, 1.8), 0.5), (0.46, zupf(r, A4, 1.5, 1.8), 0.4)), r, 0.3, 1.1)


def glocke(r, v):
    """Handglocke am Stand: hell und kräftig, zweimal angeschlagen."""
    a = bronze(r, D5, 2.6, 2.6, 0.9)
    b = bronze(r, D5, 2.2, 2.4, 0.7)
    return draussen(mische(2.9, (0, a, 0.9), (0.27, b, 0.6)), r, 0.2, 0.9, 3500)


def dorfglocke(r, v):
    """Große Turmglocke unten im Dorf."""
    x = mische(6.0, (0, bronze(r, 146.83, 6.0, 8.0, 0.35), 1.0))
    return draussen(tief(x, 3800, 1), r, 0.45, 2.2, 1800)


def welle_start(r, v):
    """Signalhorn von der Mauer (Quinte aufwärts) und zwei Trommelschläge."""
    h1 = horn(146.83, 0.75, r, [(0, 0), (0.05, 0.8), (0.5, 0.8), (0.75, 0)])
    h2 = horn(220.0, 1.7, r, [(0, 0), (0.06, 0.8), (0.8, 1.0), (1.2, 0.7), (1.7, 0)])
    h3 = horn(146.83, 1.7, r, [(0, 0), (0.1, 0.6), (0.9, 0.8), (1.7, 0)])
    fell = lambda: norm(schwinger(proben(1.0), 58 * np.array([1, 1.59, 2.14, 2.65, 3.16]), [0.8, 0.45, 0.3, 0.22, 0.15], [1, 0.6, 0.4, 0.25, 0.15], 0.002, r) + schlag(proben(1.0), 140, 56, 0.03, 0.5) * 0.8)
    return draussen(mische(2.7, (0, h1, 0.7), (0.62, h2, 0.8), (0.62, h3, 0.45), (0, fell(), 0.55), (0.62, fell(), 0.75), (0.5, fell(), 0.35)), r, 0.4, 1.7, 2400)


def gehalten(r, v):
    """Welle geschafft: gezupfter Aufstieg in einen hellen Akkord, Dorfglocken antworten."""
    lauf = [(0.0, A4, 0.5), (0.12, D5, 0.55), (0.24, E5, 0.55), (0.40, 739.99, 0.8), (0.40, A5, 0.7), (0.40, D5, 0.6), (0.40, D4, 0.7)]
    teile = [(t, zupf(r, f, 1.9, 2.4), s * 0.8) for t, f, s in lauf]
    hoerner = [(0.40, horn(f, 1.5, r, [(0, 0), (0.08, 0.7), (0.5, 0.65), (1.5, 0)]), 0.22) for f in (146.83, 220.0, 369.99)]
    glocken = [(0.40, bronze(r, D5, 2.2, 2.2, 0.5), 0.26), (0.78, bronze(r, A5, 1.8, 1.8, 0.5), 0.15), (1.0, bronze(r, 739.99, 1.8, 1.8, 0.5), 0.13)]
    return falten_kurz(mische(2.9, *teile, *hoerner, *glocken, (0.40, schlag(proben(0.5), 150, 73.4, 0.03, 0.4), 0.5)), r, 0.35, 1.4)


def durchbruch(r, v):
    """Die Mauer bricht ein: Riss, großer Schlag, Quader stürzen, Staub setzt sich."""
    riss = mische(0.9, *[(t, stein(r, g, 0.5, 1.5), s) for t, g, s in ((0, 1.4, 0.6), (0.11, 1.0, 0.5), (0.2, 2.0, 0.7), (0.29, 1.2, 0.6), (0.36, 2.8, 0.9))])
    grollen = tief(braun(proben(5.0), r), 150, 3) * verlauf(proben(5.0), [(0, 0.1), (0.45, 1), (2.2, 0.75), (5.0, 0)])
    quader = [(t, mische(0.9, (0, stein(r, g, 0.8, 0.9), 0.7), (0, schlag(proben(0.8), 120, 38 + 60 / g, 0.04, 0.5, 0.002), 0.9)), s)
        for t, g, s in ((0.62, 4.5, 0.8), (0.95, 3.5, 0.7), (1.2, 5.0, 0.9), (1.62, 3.0, 0.6), (1.85, 4.0, 0.65), (2.4, 3.2, 0.5), (3.0, 2.6, 0.32))]
    holzbruch = [(t, holz(r, f, 0.3, 0.8), s) for t, f, s in ((0.5, 260, 0.35), (0.58, 340, 0.3), (0.7, 210, 0.4), (1.35, 290, 0.25))]
    staub = band(rauschen(proben(4.4), r), 250, 2200) * verlauf(proben(4.4), [(0, 0), (0.25, 1), (1.6, 0.45), (4.4, 0)])
    x = mische(5.4, (0, riss, 0.8), (0.42, knall(r, 1.6, 3.6, 32, 0.4), 1.0), *quader, *holzbruch, (0, norm(grollen), 0.55), (0.4, norm(staub), 0.16), (0.5, geroell(r, 4.2, 42, (0.3, 2.6), 1.7, 9000), 0.7))
    return glanz(satt(draussen(x, r, 0.25, 1.4, 1600), 1.7), 600, 8)


def hochbau(r, v):
    """Ein Stockwerk wächst: langes Grollen, das ansteigt, Quader rasten im Takt ein, am Ende sitzt die Mauer."""
    dauer = 6.6
    n = proben(dauer)
    grollen = tief(braun(n, r), 140, 3) * verlauf(n, [(0, 0), (0.7, 0.9), (4.8, 1.0), (5.9, 0.5), (6.6, 0)])
    reiben = band(braun(n, r) * (1 + 0.5 * wandern(n, 14, r)), 180, 900) * verlauf(n, [(0, 0), (0.6, 1), (5.3, 0.9), (5.75, 0.15), (6.6, 0)])
    heben = np.zeros(n)
    f = verlauf(n, [(0, 36.7), (5.7, 73.4), (6.6, 73.4)])
    for k, s in ((1, 1.0), (2, 0.6), (3, 0.35), (4, 0.18)):
        heben += gleiten(f * k) * s
    heben *= verlauf(n, [(0, 0), (1.5, 0.6), (5.4, 1), (5.8, 0.3), (6.6, 0)])
    bloecke = []
    for i, t in enumerate((0.55, 1.15, 1.72, 2.25, 2.75, 3.22, 3.66, 4.07, 4.45, 4.8, 5.12)):
        g = r.uniform(2.4, 4.2)
        bloecke.append((t, mische(0.9, (0, stein(r, g, 0.7, 0.9), 0.7), (0, schlag(proben(0.7), 150, 52 + 3 * i, 0.03, 0.4, 0.002), 0.85)), 0.6 + 0.03 * i))
    x = mische(dauer, (0, norm(grollen), 0.3), (0, norm(reiben), 0.3), (0, norm(heben), 0.2), *bloecke, (0.3, geroell(r, 5.0, 17, (0.25, 1.5), 1.0, 9000), 0.55))
    ende = mische(1.4, (0, stein(r, 5.0, 0.9, 1.0), 0.9), (0, knall(r, 0.9, 2.2, 40, 0.25), 0.85), (0.1, geroell(r, 0.9, 24, (0.2, 0.8), 2.0), 0.25))
    return glanz(satt(draussen(mische(7.1, (0, x, 0.8), (5.68, ende, 1.0)), r, 0.2, 1.0, 1700), 1.5), 500, 8)


def stein_setzen(r, v):
    """Ein Quader rutscht in den Mörtel."""
    schleif = band(braun(proben(0.22), r), 250, 1800) * verlauf(proben(0.22), [(0, 0), (0.05, 1), (0.22, 0.5)])
    return satt(mische(0.75, (0, norm(schleif), 0.3), (0.19, stein(r, 2.6 + 0.4 * v, 0.5, 0.9), 0.8), (0.19, schlag(proben(0.4), 150, 62, 0.03, 0.26), 0.8), (0.22, geroell(r, 0.4, 24, (0.15, 0.4), 1.8), 0.3)), 1.5)


def schritt(r, v):
    """Lederstiefel auf Steinplatten: Ferse, dann Ballen."""
    n = proben(0.16)
    ferse = schlag(n, 170 + 12 * v, 82, 0.012, 0.07, 0.0012)
    sohle = lambda s: band(rauschen(n, r), 280, 1900) * abfall(n, s, 0.0015)
    kies = band(rauschen(n, r), 2200, 6500) * abfall(n, 0.035, 0.003) * np.abs(wandern(n, 130, r))
    return mische(0.24, (0, ferse, 0.9), (0, norm(sohle(0.035)), 0.45), (0.055 + 0.006 * v, norm(sohle(0.05)), 0.28), (0.05, norm(kies), 0.14))


def sprung(r, v):
    stoff = zischen(r, 0.22, [(0, 420), (0.1, 900), (0.22, 600)], 0.9, [(0, 0), (0.05, 1), (0.22, 0)])
    return mische(0.28, (0, schritt(r, v), 0.7), (0.02, stoff, 0.4))


def landen(r, v):
    return satt(mische(0.36, (0, schlag(proben(0.3), 150, 62, 0.018, 0.17, 0.0015), 1.0), (0, schritt(r, 0), 0.7), (0.03, schritt(r, 2), 0.6), (0.03, geroell(r, 0.2, 24, (0.12, 0.25), 1.5), 0.10)), 1.4)


def aufhelfen(r, v):
    """Hand gereicht: Stoffgriff, kleiner warmer Aufstieg."""
    griff = band(rauschen(proben(0.14), r), 300, 1800) * abfall(proben(0.14), 0.09, 0.006)
    return falten_kurz(mische(1.2, (0, norm(griff), 0.3), (0, schlag(proben(0.2), 180, 95, 0.02, 0.12), 0.45), (0.10, zupf(r, F4), 0.45), (0.20, zupf(r, A4), 0.5), (0.30, zupf(r, D5), 0.6)), r, 0.25, 0.7)


def schluss(r, v):
    """Schlussbild: der Riss am Himmel atmet auf. Anschwellendes Licht, tiefer Schlag, Glocke in D."""
    n = proben(5.4)
    flirren = np.zeros(n)
    for f, s in ((D4, 0.7), (A4, 0.8), (D5, 1.0), (739.99, 0.6), (A5, 0.7), (E6, 0.25)):
        for seite in (-1, 1):
            flirren += gleiten(np.full(n, f * (1 + seite * 0.0016)), r.uniform(0, 6)) * s * (1 + 0.3 * wandern(n, 3, r))
    flirren *= verlauf(n, [(0, 0), (1.7, 1), (2.6, 0.55), (5.4, 0)])
    luft = zischen(r, 2.2, [(0, 500), (1.7, 3600), (2.2, 2200)], 0.7, [(0, 0), (1.65, 1), (2.2, 0)])
    glas = [(1.7 + 0.09 * i, kristall(r, f, 1.6, 1.5), 0.2) for i, f in enumerate((D5, A5, D6, E6, A6))]
    return falten_kurz(mische(5.6, (0, norm(flirren), 0.42), (0, luft, 0.16), (1.7, knall(r, 1.5, 3.0, 36.7, 0.1), 0.45), (1.7, bronze(r, D5, 3.6, 4.0, 0.4), 0.42), *glas), r, 0.45, 2.2)
