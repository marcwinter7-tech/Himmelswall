"""Singender Berg: Berge sind hohl und klingen. Krüge, über die Wind streicht, Udu, Klangsteine, hohle Stämme, Höhlen.
Alles entsteht aus Lufträumen, die angestoßen oder angeblasen werden, und klingt in einer großen Felsenhalle nach."""
from functools import lru_cache

import numpy as np

import thema
from bausteine import *
from instrumente import hertz, hoerner
from stoffe import geroell, stein


# --- Grundklänge ---

def hohlraum(x, f, breite):
    """Luftraum, dessen Tonhöhe der Kurve f folgt (Hertz). breite in Hertz: klein klingt lange (t60 = 2,2 / breite)."""
    dreh = np.exp(2j * np.pi * np.cumsum(np.broadcast_to(f, len(x))) / RATE)
    a = np.exp(-np.pi * breite / RATE)
    return np.real(signal.lfilter([np.sqrt(1 - a * a)], [1, -a], x * np.conj(dreh)) * dreh)


def tonbogen(n, punkte):
    """Tonhöhenkurve durch [(Sekunde, Hertz)], gleichmäßig fürs Ohr."""
    return np.exp(verlauf(n, [(t, np.log(f)) for t, f in punkte]))


def blasen(r, f, huelle, hauch=0.3, breite=11.0, unruhe=1.0):
    """Wind über einer Krugöffnung: Rauschen bringt den Luftraum zum Tönen, er schwankt und haucht mit."""
    n = len(huelle)
    f = f * np.exp(0.006 * unruhe * wandern(n, 5, r) + 0.004 * unruhe * wandern(n, 17, r))
    wind = rauschen(n, r) * (1 + 0.3 * wandern(n, 8, r))
    luft = hohlraum(wind, f, breite)
    ton = gleiten(f, r.uniform(0, 6)) * (1 + 0.22 * unruhe * wandern(n, 6, r))
    x = np.tanh(0.9 * luft / np.std(luft) + 0.8 * ton) * huelle
    for k, s in ((2.02, 0.20), (2.94, 0.26), (5.1, 0.10)):  # Bauch und Hals des Krugs, nicht ganz harmonisch
        y = hohlraum(wind, f * k, breite * k * 1.3)
        x += y / np.std(y) * s * huelle ** 1.5
    zug = tief(band(rauschen(n, r), 450, 2000, 1), 3000)
    return x + zug / np.std(zug) * hauch * huelle ** 1.3


def udu(r, von, bis, sekunden, t60=0.25, fall=0.03, wand=430.0, klatsch=0.5):
    """Tontrommel mit Luftloch: Hand klatscht auf Ton, der Luftraum rutscht von einer Tonhöhe zur anderen."""
    n = proben(sekunden)
    t = np.arange(n) / RATE
    stoss = np.sin(np.pi * np.clip(t / 0.0022, 0, 1)) + 0.5 * rauschen(n, r) * abfall(n, 0.05, 0.0003)
    f = (bis + (von - bis) * np.exp(-t / fall)) * np.exp(0.015 * wandern(n, 14, r))
    # Der Krug hat Bauch und Hals: drei verkoppelte Lufträume statt eines glatten Tons
    luft = norm(sum(norm(hohlraum(stoss, f * k, 2.2 * k ** 0.6 / t60)) * p for k, p in ((1, 1.0), (1.83, 0.6), (3.1, 0.42))))
    ton = schwinger(n, wand * np.array([1, 1.47, 2.09, 2.71, 3.6]) * r.uniform(0.97, 1.03, 5), [0.09, 0.075, 0.055, 0.04, 0.03], [1, 0.8, 0.7, 0.45, 0.25], 0.0004, r)
    hand = norm(band(rauschen(n, r), 700, 2300)) * abfall(n, 0.045, 0.0004)
    return luft * 0.8 + norm(ton) * klatsch + hand * klatsch * 1.3


def klangstein(r, f, sekunden, t60=0.8, hart=0.5):
    """Klingende Steinplatte: Teiltöne eines freien Stabs, jeder doppelt mit leichter Schwebung, trockener Anschlag."""
    n = proben(sekunden)
    fs, ds, ss = [], [], []
    for v, d, s in ((1, 1, 1), (2.73, 0.30, 0.42 * hart + 0.1), (3.62, 0.18, 0.3 * hart), (5.21, 0.10, 0.22 * hart)):
        v *= r.uniform(0.993, 1.007)
        for seite, st in ((0, 1.0), (r.uniform(0.002, 0.005), 0.55)):
            fs.append(f * v * (1 + seite))
            ds.append(t60 * d)
            ss.append(s * st)
    tock = norm(band(rauschen(n, r), max(500, f), max(2200, f * 3.6))) * abfall(n, 0.022, 0.0003)
    holz = schlag(n, f * 0.9, f * 0.5, 0.01, 0.05, 0.0006)
    return norm(schwinger(n, fs, ds, ss, 0.0007, r)) + tock * hart + holz * 0.5 * hart


@lru_cache(maxsize=8)
def _felsenhalle(sekunden, hell, breit):
    """Raumantwort: einzelne späte Rückwürfe von fernen Wänden, dann ein dunkler, weiter Nachhall."""
    r = zufall([612, int(sekunden * 10), breit])
    h = hallantwort(sekunden, r, hell, 0.016, breit, 0.35)
    for i, (t, s) in enumerate(((0.061, 0.30), (0.097, 0.26), (0.143, 0.22), (0.211, 0.16), (0.307, 0.10))):
        k = tief(np.eye(1, proben(0.01), 20)[0], 1500, 1)
        for seite in range(2 if breit else 1):
            a = proben(t * (1 + 0.07 * seite))
            if a + len(k) < len(h):
                ziel = h[:, seite] if breit else h
                ziel[a:a + len(k)] += k / np.sqrt(np.sum(k ** 2)) * s * (1 if i % 2 else -1)
    return h


def halle(x, nass, sekunden, dauer, hell=2400.0, aus=0.3):
    """Stellt den Klang in die Felsenhalle. dauer schneidet weich ab, aus ist die Länge des Ausblendens."""
    breit = x.ndim == 2
    x = raender(x, 0.0002, min(0.35, 0.15 * len(x) / RATE))  # noch klingende Teiltöne nicht abreißen
    h = falten(x, _felsenhalle(sekunden, hell, breit))
    n = proben(dauer)
    y = np.zeros((n, 2) if breit else n)
    y[:min(n, len(x))] = x[:n]
    h = hoch(h, 110, 1)[:n]
    y[:len(h)] += h * nass * np.sqrt(np.sum(x ** 2) / (np.sum(h ** 2) + 1e-12))
    return raender(y, 0.0004, aus)


# --- Moosläufer: kleine Tonflasche ---

def gluckser(r, punkte, takt, luft=0.5, fuelle=1.0):
    """Eine Silbe der Tonflasche: Luftblasen (takt je Sekunde) stoßen den Hohlraum an, jede rutscht ein Stück nach oben."""
    dauer = punkte[-1][0]
    n = proben(dauer + 0.07)
    f = tonbogen(n, punkte)
    phase = np.cumsum(takt * np.exp(0.25 * wandern(n, 12, r))) / RATE
    neu = np.concatenate([[0], np.flatnonzero(np.diff(np.floor(phase)) > 0) + 1])
    neu = neu[neu < proben(dauer)]
    stoss = np.zeros(n)
    stoss[neu] = r.uniform(0.55, 1.0, len(neu))
    stoss = np.convolve(stoss, np.sin(np.linspace(0, np.pi, 50)))[:n]
    stoss += 0.25 * np.abs(tief(stoss, 200, 1)) * rauschen(n, r)
    f = f * (0.93 + 0.20 * (phase % 1.0) ** 0.7)
    h = verlauf(n, [(0, 0), (0.008, 1), (dauer * 0.6, 0.85), (dauer, 0.3), (dauer + 0.06, 0)])
    glucks = norm(hohlraum(stoss, f, 42)) + 0.38 * norm(hohlraum(stoss, f * 2.71, 90)) + 0.2 * norm(hohlraum(stoss, 1480 * np.ones(n), 160))
    hauch = blasen(r, f, h, 0.16, 28)
    return (glucks * fuelle + hauch * luft * 0.5) * raender(np.ones(n), 0.0015, 0.05)


def laeufer_laut(r, v):
    """Fragend, schnatternd, zufrieden, aufgeregt. Die Töne kippen wie überblasen in ein höheres Fach."""
    if v == 0:  # ein tiefer Gluckser, dann einer, der nach oben kippt und stehen bleibt
        x = mische(0.62, (0, gluckser(r, [(0, 420), (0.10, 335)], 34, 0.4), 0.8), (0.19, gluckser(r, [(0, 330), (0.10, 385), (0.115, 640), (0.30, 735)], 27, 0.9), 1.0))
    elif v == 1:  # Geplapper im Zickzack
        teile, t = [], 0.0
        for i, f in enumerate((470, 350, 560, 390, 620, 430, 330)):
            f *= r.uniform(0.95, 1.05)
            teile.append((t, gluckser(r, [(0, f), (0.045, f * (1.22 if i % 2 else 0.84))], 46, 0.35), 0.65 + 0.35 * (i % 2 == 0)))
            t += r.uniform(0.066, 0.092)
        x = mische(0.75, *teile)
    elif v == 2:  # behagliches Ausgluckern, die Blasen werden größer und langsamer
        x = mische(0.85, (0, gluckser(r, [(0, 380), (0.09, 470), (0.42, 305)], np.linspace(30, 13, proben(0.49)), 0.6), 1.0), (0.50, gluckser(r, [(0, 262), (0.12, 226)], 16, 0.5), 0.8))
    else:  # hüpft hinauf und trillert zwischen zwei Fächern
        x = mische(0.80, *[(0.085 * i, gluckser(r, [(0, f), (0.05, f * 1.15)], 42, 0.45), 0.7 + 0.1 * i) for i, f in enumerate((340, 415, 500))],
            (0.27, gluckser(r, [(0, 560), (0.05, 600), (0.06, 860), (0.11, 830), (0.12, 570), (0.17, 590), (0.18, 880), (0.28, 700)], 36, 0.9), 1.0))
    return halle(x, 0.42, 0.8, min(0.9, len(x) / RATE + 0.12), 2600, 0.15)


def laeufer_schritt(r, v):
    """Fingertupfer auf kleinem Tonkrug, das Luftloch schnappt nach oben."""
    f = (205, 238, 186, 222)[v]
    x = udu(r, f * 0.92, f * 1.18, 0.14, 0.07, 0.02, 560 + 45 * v, 0.9)
    moos = norm(band(rauschen(len(x), r), 500, 2200)) * abfall(len(x), 0.06, 0.004)
    return halle(satt(raender(x + 0.5 * moos, 0.0015, 0.05), 3.0), 0.22, 0.4, 0.24, 2200, 0.1)


# --- Die großen Brocken ---

TROG = ((92, 0.5, 0.7), (174, 0.42, 1.0), (243, 0.36, 1.0), (337, 0.30, 0.95), (468, 0.24, 0.85), (655, 0.18, 0.85), (921, 0.13, 0.75), (1370, 0.09, 0.7), (1890, 0.06, 0.5))


def panzer_laut(r, v):
    """Ein Mahlstein dreht sich in einem großen Steintrog: Umdrehungen schwellen an, der Trog singt mit."""
    dauer = (1.15, 1.3)[v]
    n = proben(dauer)
    # Schwung der Drehungen: Tempo und Druck gemeinsam
    zug = verlauf(n, [[(0, 0), (0.16, 1), (0.40, 0.25), (0.62, 0.95), (0.95, 0.2), (1.15, 0)], [(0, 0), (0.12, 0.7), (0.28, 0.2), (0.44, 0.8), (0.60, 0.3), (0.86, 1), (1.3, 0)]][v])
    zug = tief(zug, 14, 1) * (1 + 0.15 * wandern(n, 20, r))
    phase = np.cumsum(28 + 75 * zug) / RATE + 0.4 * wandern(n, 30, r)
    korn = np.flatnonzero(np.diff(np.floor(phase)) > 0)
    stoss = np.zeros(n)
    stoss[korn] = np.exp(r.normal(0, 0.6, len(korn)))
    stoss = np.convolve(stoss, np.exp(-np.arange(70) / 12.0))[:n] + 0.10 * rauschen(n, r) * (0.3 + zug)
    stoss *= np.clip(zug, 0, 2) ** 1.2
    biegen = 1 + 0.07 * (zug - 0.5) + 0.012 * wandern(n, 7, r)
    trog = sum(hohlraum(stoss, f * biegen, 2.2 / d) * s for f, d, s in TROG)
    singen = blasen(r, 174 * biegen * (1.0, 0.92)[v], np.clip(zug, 0, 1.3) ** 1.5, 0.15, 9)
    schleif = norm(band(braun(n, r) * np.abs(1 + 0.8 * wandern(n, 45, r)), 260, 1900) * np.clip(zug, 0, 2))
    setzen = udu(r, 150, 96, 0.4, 0.3, 0.04, 300, 0.4)
    x = mische(dauer, (0, norm(trog), 1.0), (0, singen, 0.16), (0, schleif, 0.42), (0.05, geroell(r, dauer - 0.55, 16, (0.4, 1.2), 1.0, 4000), 0.32), (dauer - 0.36, setzen, 0.32))
    return halle(satt(x, 1.5), 0.42, 1.3, dauer + 0.35, 1900)


def werfer_aus(r, v):
    """Hohler Stamm: knarrt immer schneller und schwillt an wie eine tiefe Flöte, bis sie fast überbläst."""
    dauer = (0.92, 1.0)[v]
    n = proben(dauer)
    a = np.arange(n) / n
    grund = tonbogen(n, [(0, 116 - 8 * v), (dauer * 0.5, 128 - 8 * v), (dauer, 178 - 10 * v)])
    druck = a ** 1.5 * np.clip((1 - a) / 0.035, 0, 1)
    # Knarren: ruckendes Holz, die Rucke laufen zusammen
    phase = np.cumsum((17 + 60 * a ** 1.6) * np.exp(0.2 * wandern(n, 10, r))) / RATE
    ruck = np.flatnonzero(np.diff(np.floor(phase)) > 0)
    stoss = np.zeros(n)
    stoss[ruck] = r.uniform(0.4, 1.0, len(ruck))
    stoss = np.convolve(stoss, np.exp(-np.arange(80) / 13.0))[:n] + 0.01 * rauschen(n, r)
    # Rohr, an einem Ende zu: ungerade Teiltöne, die mit der Spannung steigen
    knarz = sum(hohlraum(stoss, grund * k, 14 + 7 * k) * s for k, s in ((1, 0.7), (3.02, 1.0), (5.1, 0.9), (7.2, 0.6), (9.4, 0.35)))
    knarz = norm(knarz * (0.45 + 0.55 * a))
    rohr = blasen(r, grund, druck, 0.28, 12)
    kipp = blasen(r, grund * 2.99, druck * np.clip((a - 0.4) / 0.5, 0, 1) ** 1.5, 0.28, 26)
    x = mische(dauer, (0, knarz, 0.62), (0, rohr, 0.42), (0, kipp, 0.52), (0, udu(r, 105, 150, 0.35, 0.22, 0.06, 380, 0.5), 0.35))
    return halle(satt(x, 1.5), 0.3, 1.0, dauer + 0.2, 2200, 0.18)


def anfuehrer_ruf(r, v):
    """Höhlenschlund: Der Wind brüllt hindurch, tiefe Töne schweben gegeneinander, die ganze Höhle dröhnt nach."""
    dauer = 2.6
    n = proben(dauer)
    h = verlauf(n, [(0, 0), (0.10, 0.45), (0.22, 0.38), (0.62, 1), (1.05, 0.72), (1.42, 0.95), (1.9, 0.45), (2.6, 0)]) ** 1.2
    grund = tonbogen(n, [(0, 58), (0.22, 62), (0.62, 86), (1.05, 74), (1.42, 80), (2.6, 55)]) * np.exp(0.02 * wandern(n, 6, r))
    # Böen: der Wind reißt im Schlund ab, unregelmäßig und tief
    boe = 1 + 0.75 * gleiten(verlauf(n, [(0, 15), (0.55, 25), (2.6, 11)]) * np.exp(0.2 * wandern(n, 6, r)))
    wind = rauschen(n, r) * h * boe
    schlund = np.zeros(n)
    # Kammern der Höhle: öffnen und schließen sich gegenläufig, damit nie ein Vokal entsteht
    for f, weit, breite, s in ((150, 1.25, 18, 1.0), (232, 0.88, 22, 1.0), (341, 1.30, 30, 0.95), (497, 0.90, 42, 0.75), (715, 1.18, 70, 0.55), (1130, 0.93, 130, 0.35)):
        y = hohlraum(wind, f * weit ** h, breite)
        schlund += y / np.std(y) * s
    tiefe = blasen(r, grund, h, 0.05, 7) + 0.9 * blasen(r, grund * 1.045, h, 0.05, 7)  # Schwebung um 3 Hz
    rauh = np.tanh(2.2 * tiefe * boe)
    rauh = band(rauh, 180, 1100, 1)
    x = mische(dauer, (0, norm(schlund), 0.8), (0, norm(tiefe), 0.45), (0, norm(rauh), 0.62), (0, norm(tief(braun(n, r), 95) * h), 0.25), (0.15, geroell(r, 1.9, 8, (0.6, 1.8), 1.2, 3000), 0.14))
    return halle(satt(x, 1.8), 0.6, 2.6, 3.45, 1700, 0.8)


# --- Treffer und Tod ---

def treffer(r, v):
    """Hand auf Tontrommel und Klangstein zugleich: viel Anschlag, nur ein Hauch Ton."""
    f = hertz((69, 67, 72, 74)[v])  # a, g, c, d
    x = mische(0.30, (0, udu(r, 205 - 8 * v, 158 + 7 * v, 0.28, 0.12, 0.02, 455 + 35 * v, 1.3), 0.6), (0, klangstein(r, f, 0.28, 0.22, 1.2), 0.34), (0.02, geroell(r, 0.12, 60, (0.2, 0.45), 1.5, 4500), 0.3))
    return halle(satt(raender(x, 0.0003, 0.05), 1.9), 0.30, 0.8, 0.44, 2400, 0.18)


def treffer_schwach(r, v):
    """Der Splitter bringt den Fels zum Klingen: zwei Klangsteine springen aufwärts, ein Krug atmet nach."""
    a, b = ((62, 69), (67, 74))[v]
    n = proben(0.55)
    atem = sum(blasen(r, hertz(m) * np.ones(n), verlauf(n, [(0, 0), (0.12, 1), (0.3, 0.6), (0.55, 0)]), 0.35, 14) for m in (a, b))
    x = mische(0.62, (0, udu(r, 180, 128, 0.4, 0.2, 0.02, 480, 1.0), 0.42), (0, klangstein(r, hertz(a), 0.6, 0.6, 0.8), 0.55), (0.075, klangstein(r, hertz(b), 0.54, 0.75, 0.7), 0.8),
        (0.075, klangstein(r, hertz(b + 12), 0.5, 0.35, 0.4), 0.22), (0.05, atem, 0.13))
    return halle(satt(raender(x, 0.0003, 0.1), 1.25), 0.45, 1.6, 0.79, 3000, 0.3)


def scherbe(r, f):
    """Tonscherbe: kurz, trocken, hohl."""
    n = proben(0.16)
    x = schwinger(n, f * np.array([1, 1.58, 2.24, 2.9]) * r.uniform(0.95, 1.05, 4), 0.11 * (700 / f) ** 0.5 * np.array([1, 0.7, 0.5, 0.4]), [1, 0.7, 0.45, 0.25], 0.0004, r)
    return raender(norm(x) + 0.45 * norm(band(rauschen(n, r), f, min(4200, f * 3))) * abfall(n, 0.018, 0.0003), 0.0003, 0.04)


def tot(r, v):
    """Ein großer Tonkrug zerspringt: hohler Bauch, die Luft fährt heraus, Scherben purzeln durch die Halle."""
    bauch = udu(r, (122, 105, 138)[v], (79, 70, 90)[v], 0.6, 0.34, 0.07, (330, 290, 370)[v], 1.2)
    sprung = [(t, scherbe(r, f), s) for t, f, s in ((0, 520, 0.9), (0.012, 760, 0.7), (0.031, 430, 0.7), (0.052, 980, 0.45))]
    m = proben(0.35)
    luft = blasen(r, tonbogen(m, [(0, 330 - 30 * v), (0.35, 150)]), verlauf(m, [(0, 0), (0.02, 1), (0.35, 0)]) ** 1.5, 0.5, 30)
    purzeln, t = [], 0.09
    for i in range(15):  # erst dicht, dann einzeln, die Stücke werden kleiner
        t += 0.022 + 0.0042 * i * r.uniform(0.5, 1.5)
        purzeln.append((t, scherbe(r, np.exp(r.uniform(np.log(380), np.log(900 + 45 * i)))), 0.95 * r.uniform(0.5, 1) * 0.92 ** i))
    x = mische(1.05, (0, bauch, 0.75), (0, stein(r, 1.8, 0.3, 0.7), 0.45), (0.01, luft, 0.28), *sprung, *purzeln)
    return halle(satt(raender(x, 0.0003, 0.1), 1.5), 0.42, 1.5, 1.28, 2400, 0.4)


# --- Glocke ---

def bergglocke(r, f, sekunden, haerte, wippen=1.0):
    """Große, weite Glocke. Jeder Teilton ist ein Paar, das langsam gegeneinander schwebt. f ist der Schlagton."""
    n = proben(sekunden)
    t = np.arange(n) / RATE
    x = np.zeros(n)
    #                 Verhältnis, t60, Stärke, Schwebung in Hertz
    for v, d, s, w in ((0.5, 9.5, 0.42, 0.7), (1.0, 8.0, 0.95, 1.3), (1.19, 6.5, 0.50, 1.7), (1.5, 5.0, 0.42, 1.1), (2.0, 5.5, 0.90, 2.1), (2.52, 2.4, 0.36, 2.6),
            (3.01, 2.0, 0.50, 3.1), (4.13, 1.1, 0.40 * haerte, 4.0), (5.4, 0.6, 0.30 * haerte, 5.0)):
        s *= r.uniform(0.85, 1.12)
        for df, st in ((-0.5, 1.0), (0.5, 0.62)):
            x += s * st * np.sin(2 * np.pi * (f * v + df * w * wippen) * t + r.uniform(0, 6.3)) * np.exp(-6.91 * t / d)
    x = norm(x * np.clip(t / 0.0025, 0, 1))
    kloeppel = udu(r, f * 0.8, f * 0.5, 0.25, 0.12, 0.02, 520, 0.8)
    return mische(sekunden, (0, x, 1.0), (0, kloeppel, 0.05 + 0.05 * haerte))


def glocke(r, v):
    """Glocke in der Felsenhalle, darunter summt ein großer Krug mit."""
    f = hertz(62) * (1.0, 0.997, 1.003)[v]
    n = proben(3.2)
    krug = blasen(r, f / 2 * np.ones(n), verlauf(n, [(0, 0), (0.5, 1), (1.6, 0.6), (3.2, 0)]), 0.25, 8)
    x = mische(3.95, (0, bergglocke(r, f, 3.95, (0.7, 0.45, 0.95)[v], (1.0, 0.8, 1.25)[v]), 1.0), (0, krug, 0.09))
    return halle(x, 0.5, 3.2, 3.98, 2600, 1.1)


# --- Hochbau ---

def bau_ruck(r, v):
    """Die Krone löst sich: ein Sprung im Fels, darunter öffnet sich der hohle Berg."""
    n = proben(1.1)
    boe = verlauf(n, [(0, 0), (0.05, 1), (0.4, 0.55), (1.1, 0)])
    reiben = sum(hohlraum(rauschen(n, r) * np.abs(1 + wandern(n, 22, r)) * boe, f * np.linspace(0.92, 1.08, n), b) for f, b in ((147, 9), (221, 12), (334, 18), (520, 30)))
    x = mische(1.2, (0, udu(r, 86, 62, 0.9, 0.7, 0.07, 230, 1.1), 0.6), (0, stein(r, 2.4, 0.6, 1.0), 0.7), (0.045, stein(r, 1.7, 0.5, 0.9), 0.5), (0, norm(reiben), 0.7), (0.05, geroell(r, 0.8, 26, (0.3, 1.2), 1.6, 4500), 0.45))
    return halle(satt(x, 1.6), 0.5, 2.2, 1.58, 1800, 0.5)


def bau_schlag(r, v, gewicht):
    """Ein Quader fällt in seinen Sitz über einem Gewölbe: Steinkante, dann dröhnt der Hohlraum darunter."""
    g = gewicht
    tonart = hertz((38, 45, 43, 38, 41, 45)[v % 6])  # unauffällig in d
    luft = tonart * (1.0 if g > 0.7 else 2.0)
    kurz = 0.6 if v >= 16 else 1.0  # die letzten drei lassen der Atempause Platz
    dauer = (0.38 + 0.55 * g) * kurz
    x = mische(dauer, (0, stein(r, 0.9 + 1.9 * g, dauer, 1.0), 0.80), (0.011, stein(r, 0.7 + 0.9 * g, 0.3, 0.9), 0.42),
        (0, udu(r, luft * 1.35, luft, dauer, (0.2 + 0.36 * g) * kurz, 0.03, 400 - 150 * g, 1.1), 0.50),
        (0, klangstein(r, tonart * 4, min(dauer, 0.6), 0.28 + 0.3 * g, 0.7), 0.30), (0.03, geroell(r, 0.25, 30, (0.2, 0.7), 1.8, 4500), 0.25))
    return halle(satt(raender(x, 0.0002, 0.1), 2.2), (0.32 + 0.12 * g) * kurz, 0.9 + 0.7 * g, dauer + (0.12 + 0.3 * g) * kurz, 2400, (0.25 + 0.2 * g) * kurz)


def bau_schluss(r, v):
    """Der Schlussstein sitzt und der ganze Berg antwortet: Schlag, Gewölbe, Glocke, Klangsteine und Krüge in D-Dur."""
    n = proben(3.2)
    schwellen = verlauf(n, [(0, 0), (0.09, 0.8), (0.6, 1), (1.6, 0.55), (3.2, 0)])
    krug = sum(blasen(r, hertz(m) * np.ones(n), schwellen, 0.3, 9) * s for m, s in ((38, 0.9), (45, 0.8), (50, 1.0), (57, 0.8), (62, 0.6), (66, 0.45)))
    steine = [(0.012 + 0.104 * i, klangstein(r, hertz(m), 1.6, 1.5, 0.5), 0.52 - 0.03 * i) for i, m in enumerate((62, 69, 74, 78, 81, 86))]
    x = mische(3.6, (0, stein(r, 3.2, 0.9, 1.0), 0.9), (0.014, stein(r, 2.0, 0.6, 0.9), 0.55), (0, udu(r, 84, 55, 1.4, 1.0, 0.06, 210, 0.9), 0.6), (0, udu(r, 175, 110, 0.9, 0.7, 0.04, 330, 0.9), 0.5),
        (0, bergglocke(r, hertz(50), 3.6, 0.7), 0.7), (0, norm(krug), 0.6), *steine, (0.05, geroell(r, 1.2, 20, (0.25, 1.0), 2.0, 4500), 0.14))
    return halle(satt(x, 1.7), 0.6, 3.4, 4.0, 2400, 1.4)


def bau_musik(r, marken):
    """Der Bass steigt wie im Hauptthema Stufe für Stufe, Krüge türmen sich darüber, Hörner tragen den Anfang der Melodie,
    Klangsteine füllen das Raster immer dichter. Dann hält der Berg den Atem an und antwortet in D-Dur."""
    dauer = 15.5
    n = proben(dauer)
    s = marken["ruck"] / 4  # eine Achtel
    schlag_s = 2 * s
    ab, still, ende = marken["aufbau"], marken["stille"], marken["schluss"]
    vorher, nachher = np.zeros((n, 2)), np.zeros((n, 2))

    def lege(ziel, t, x, pegel, seite=0.0):
        w = (seite + 1) * np.pi / 4
        i = proben(t)
        m = min(len(x), n - i)
        ziel[i:i + m] += np.outer(x[:m], [np.cos(w), np.sin(w)]) * pegel

    # Grollen: der hohle Berg selbst, erst kaum da, ab dem Ruck wach, dann stetig wachsend
    wucht = verlauf(n, [(0, 0.02), (1.6, 0.06), (1.75, 0.34), (ab, 0.24), (still, 1.0), (dauer, 1.0)])
    for seite in (-0.7, 0.7):
        wind = rauschen(n, r) * (1 + 0.4 * wandern(n, 3, r)) * wucht
        berg = sum(hohlraum(wind, f * (1 + 0.01 * wandern(n, 0.7, r)), b) * p for f, b, p in ((55, 14, 0.6), (110, 10, 0.8), (147, 9, 0.9), (220, 14, 0.9), (330, 26, 0.8), (587, 60, 0.6)))
        lege(vorher, 0, berg / np.std(berg[proben(ab):proben(still)]), 0.065, seite)
    # Auftakt: ein einzelner ferner Krug
    m = proben(3.0)
    lege(vorher, 0.35, blasen(r, hertz(50) * np.ones(m), verlauf(m, [(0, 0), (1.2, 0.6), (1.6, 1), (3.0, 0)]), 0.4, 8), 0.045, -0.3)

    # Türme aus Krügen: jede Viertel eine Bassstufe höher und eine Stimme mehr
    stufen = ["Dm", "C/E", "F", "G", "Am", "G/H", "C", "C"]
    for i, name in enumerate(stufen):
        bass, toene = thema.AKKORD[name]
        kraft = 0.42 + 0.58 * (i / 7) ** 1.2
        m = proben(schlag_s * 1.25)
        h = verlauf(m, [(0, 0), (0.05, 0.9), (0.3, 1.0), (schlag_s, 0.75), (schlag_s * 1.25, 0)])
        for ton, p, seite in [(bass, 0.12, 0.0), (bass + 12, 0.12, 0.0)] + [(x, 0.085, (-0.8, 0.8, -0.45, 0.45, 0.1)[j]) for j, x in enumerate(toene[:1 + (i + 1) * 5 // 8])]:
            lege(vorher, ab + i * schlag_s, blasen(r, hertz(ton) * np.ones(m), h, 0.35, 10), p * kraft, seite)

    # Hörner: die ersten beiden Takte der Melodie, tief, im zweiten Takt kommt die Oktave dazu
    melodie = thema.ausschnitt(thema.MELODIE_A, 0, 8)
    tiefe = [(b, d, x - 24, 0.56 + 0.05 * b) for b, d, x in melodie]
    lege(vorher, ab, hoerner(tiefe, schlag_s, 7.5, r, 1.0), 0.32, -0.2)
    lege(vorher, ab, hoerner([(b, d, x + 12, v * 0.9) for b, d, x, v in tiefe if b >= 4], schlag_s, 7.5, r, 0.9), 0.28, 0.25)

    # Klangsteine: das Rufmotiv (Ton, Quarte darunter, Ton, Schritt nach oben), erst in Achteln, dann in Sechzehnteln
    q = 0.0
    while q < 14.6:
        toene = thema.AKKORD[stufen[int(q // 2)]][1]
        fach = int(q * 2) % 8
        ton = (toene[2], toene[1], toene[3], toene[2], toene[4], toene[3], toene[2], toene[3])[fach] + (12 if q >= 4 else 0)
        kraft = (0.45 + 0.55 * q / 15) * (1.0 if q % 1 == 0 else 0.6) * r.uniform(0.85, 1.1)
        lege(vorher, ab + q * s, klangstein(r, hertz(ton), 0.9, 0.8, 0.6), 0.26 * kraft, 0.6 * np.sin(q * 1.7))
        q += 1.0 if q < 8 else 0.5

    # Auflösung: Hörner und Krüge türmen D-Dur auf, danach ruft das Motiv aus der Ferne zurück
    for ton, p, seite in ((38, 0.7, 0), (45, 0.7, -0.3), (50, 0.85, 0.3), (57, 0.8, -0.4), (62, 0.8, 0.4), (66, 0.6, 0.0)):
        lege(nachher, ende, hoerner([(0, 3.1, ton, p)], schlag_s, 5.4, r, 1.0), 0.16, seite)
        m = proben(4.4)
        lege(nachher, ende, blasen(r, hertz(ton) * np.ones(m), verlauf(m, [(0, 0), (0.06, 1), (1.6, 0.8), (3.3, 0.3), (4.4, 0)]), 0.3, 9), 0.14 * p, -seite)
    for q, ton, p in ((0, 74, 1.0), (0, 81, 0.6), (3, 69, 0.5), (4, 74, 0.55), (5, 76, 0.5), (6, 78, 0.55), (8, 74, 0.35), (9, 69, 0.22), (10, 74, 0.2)):
        lege(nachher, ende + q * s, klangstein(r, hertz(ton), 1.8, 1.7, 0.4), 0.28 * p, 0.5 * np.sin(q * 2.2))

    vorher *= verlauf(n, [(0, 1), (still - 0.05, 1), (still, 0.8), (still + 0.10, 0), (dauer, 0)])[:, None]
    vorher = halle(vorher, 0.45, 2.4, dauer, 2600)
    vorher *= verlauf(n, [(0, 1), (still, 1), (still + 0.13, 0.12), (still + 0.3, 0.02), (ende, 0.01), (ende + 0.1, 0), (dauer, 0)])[:, None]
    nachher = halle(nachher, 0.6, 3.4, dauer, 2600)
    x = vorher + nachher
    return raender(x * verlauf(n, [(0, 1), (marken["ende"], 1), (dauer - 1.0, 0.12), (dauer, 0)])[:, None], 0.05, 0.5)
