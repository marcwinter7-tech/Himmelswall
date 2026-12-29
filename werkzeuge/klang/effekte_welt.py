"""Klänge der Welt und der Bedienung: Glocken, Hörner, Mauer, Schritte, Münzen, Menüs, Belohnungen.
Alles, was einen Ton hat, steht in D-Dorisch wie die Musik."""
from bausteine import *
from instrumente import hoerner
from moos import *
from stoffe import *

D3, G3, A3, H3, D4, E4, F4, G4, A4, H4, D5, E5, G5, A5, D6 = (146.83, 196.0, 220.0, 246.94, 293.66, 329.63, 349.23, 392.0, 440.0, 493.88,
    587.33, 659.26, 783.99, 880.0, 1174.66)


# --- Eigene Grundklänge ---

def wurzelsaite(r, freq, sekunden=1.2, t60=1.3, hell=0.3):
    """Gezupfte Wurzelfaser über einem hohlen Stamm: weiche Fingerkuppe, viel Holz, kaum Höhen."""
    x = saite(freq, sekunden, r, t60, hell, 0.24, 2400) + 0.7 * saite(freq * 1.0018, sekunden, r, t60 * 0.85, hell, 0.3, 1800)
    kuppe = band(rauschen(len(x), r), 300, 1700, 1) * abfall(len(x), 0.03, 0.001)
    x = koerper(norm(x) + norm(kuppe) * 0.22, [(f * 1.25, d, s) for f, d, s in STAMM], 0.35)
    return raender(norm(tief(x, 4200, 1)), 0.0008, 0.12)


def tropfen(r, freq, sekunden=0.7, t60=0.5):
    """Gestimmter Tropfen in der hohlen Wurzel: erst die Blase, dann der Hohlraum, dessen Ton vom schwappenden Wasser verbogen wird."""
    n = proben(sekunden)
    schwapp = 1 + 0.006 * wandern(n, 7, r) * np.clip(np.arange(n) / RATE / 0.05, 0, 1)
    x = np.zeros(n)
    for teil, d, st in ((0.5, 0.6, 0.4), (1.0, 1.0, 1.0), (1.009, 0.8, 0.5), (1.52, 0.4, 0.28), (2.09, 0.3, 0.22), (2.76, 0.2, 0.18)):
        x += st * gleiten(freq * teil * schwapp, r.uniform(0, 6)) * abfall(n, t60 * d, 0.003) * (1 + 0.25 * wandern(n, 13, r))
    blase(x, r, 0, freq * 0.8, 0.9, 0.45)
    return raender(norm(x), 0.0005, 0.08)


def messing(r, freq, sekunden=0.22, t60=0.13):
    """Schwere alte Münze: dicke Scheibe mit schiefen Teiltönen, von Fingern und Leder gleich wieder gedämpft."""
    n = proben(sekunden)
    f = freq * np.array([1.0, 1.021, 1.73, 2.33, 2.37, 3.11, 3.91]) * r.uniform(0.99, 1.01, 7)
    x = schwinger(n, f, t60 * np.array([1.0, 0.9, 0.8, 0.6, 0.55, 0.35, 0.25]), [1.0, 0.7, 0.6, 0.5, 0.35, 0.25, 0.15], 0.0005, r)
    rand = band(rauschen(n, r), 1100, 4200, 1) * abfall(n, 0.012, 0.0003)
    return norm(norm(x) + norm(rand) * 0.35)


def leder(r, sekunden, von=350, bis=700, ruck=60):
    """Leder biegt sich: weiches Reiben mit feinen Rucken."""
    n = proben(sekunden)
    reiben = band(rauschen(n, r), min(von, bis) * 0.7, max(von, bis) * 2.2, 1) * (0.3 + np.abs(wandern(n, 45, r)))
    rucke = kehle(r, sekunden, [(0, ruck), (sekunden, ruck * 0.6)], [([(0, von), (sekunden, bis)], 0.02, 1.0), ([(0, von * 2.3), (sekunden, bis * 2.1)], 0.012, 0.5)], 0.35)
    return norm(norm(reiben) + rucke * 0.5) * verlauf(n, [(0, 0), (sekunden * 0.3, 1), (sekunden, 0)])


def atem(r, sekunden, farbe, huelle):
    """Atem des Bodens: breites Rauschen, dessen Farbe [(Sekunde, Hertz)] langsam wandert, dazu viele kleine Wirbel."""
    n = proben(sekunden)
    f = np.log2(verlauf(n, farbe))
    x = np.zeros(n)
    for mitte in (180, 290, 470, 760, 1230, 1990, 3200):
        x += band(rauschen(n, r), mitte * 0.72, mitte * 1.4, 1) * np.exp(-((f - np.log2(mitte)) / 0.75) ** 2) * (1 + 0.35 * wandern(n, 6, r))
    return norm(x * verlauf(n, huelle))


def summen(r, sekunden, freq, teile, huelle, breite=3.0):
    """Ton aus schmalem Rauschen statt aus Sinus: Bronze oder Licht, vom Wind angehaucht. teile: [(Verhältnis, Stärke)]."""
    n = proben(sekunden)
    x = sum(norm(tief(rauschen(n + RATE, r), breite * v ** 0.5)[RATE:]) * gleiten(np.full(n, freq * v), r.uniform(0, 6)) * s for v, s in teile)
    return norm(x * verlauf(n, huelle))


# --- Glocken und Signale ---

def glocke(r, v):
    """Die Glocke am Stand: dunkel und voll, Leder am Klöppel. Jede Variante schwingt anders aus und schlägt ein- bis dreimal an."""
    schlaege = ([(0, 0.9, 0.9), (0.92, 0.3, 0.3)], [(0, 0.9, 0.75), (0.46, 0.6, 0.6)], [(0, 0.9, 1.05), (0.3, 0.42, 0.5)], [(0, 0.85, 0.85), (0.5, 0.62, 0.7), (1.02, 0.36, 0.45)])[v]
    teile = [(t, erdglocke(r, D4, 3.7 - t, 4.4, hell), st) for t, st, hell in schlaege] + [(t, pock(r, 420, 0.12, 1.2, 0.8), st * 0.3) for t, st, _ in schlaege]
    # Die Mitte trägt den Schlag über die Mauer, je nach Anschlagstelle tritt ein anderer Teilton hervor
    x = glocke_eq(glocke_eq(mische(3.7, *teile), 1050, 0.5, 6), D4 * (3.01, 2.003, 4.17, 2.52)[v], 5, 3)
    pendel = 1 + (0.05, 0.09, 0.07, 0.1)[v] * np.sin(2 * np.pi * (0.9, 1.08, 0.8, 0.98)[v] * np.arange(len(x)) / RATE)
    return waldraum(x * pendel, r, 0.2, 0.6, 1600)[:proben(3.9)]


def glocke_ruhe(r, v):
    """Wind streicht um die stille Glocke: Bronze summt kaum hörbar, der Holzgalgen knarrt einmal hin und her."""
    d = (2.2, 1.9)[v]
    bogen = [(0, 0), (d * (0.45, 0.6)[v], 1), (d, 0)]
    summ = summen(r, d, D4, [(0.5, 0.5), (1.0, 1.0), (1.253, 0.35), (1.498, 0.4), (2.003, 0.45), (3.01, 0.16)], bogen)
    wind = atem(r, d, [(0, 250), (d / 2, 520), (d, 280)], bogen)
    galgen = [(1.05, 0.75, 9, 17, 1.12, 0.3), (0.35, 0.5, 15, 10, 0.92, 0.36)] if v == 0 else [(0.55, 1.05, 8, 20, 1.18, 0.36)]
    holzer = [(t, tief(knarz(r, s, [(0, a), (s, b)], sp), 1500) * verlauf(proben(s), [(0, 0), (s * 0.4, 1), (s, 0)]), st) for t, s, a, b, sp, st in galgen]
    return mische(d, (0, summ, 0.5), (0, wind, 0.16), *holzer)


def vorlauf(r, v):
    """Zählschlag vor der Welle: hohler Stamm mit gespanntem Fell, kurz und trocken."""
    x = mische(0.5, (0, trommel(r, D3, 0.36), 0.6), (0, pock(r, 262, 0.25, 1.0, 0.6), 0.7), (0, holz(r, D4, 0.25, 0.5), 0.4))
    x = norm(x) * 0.5 + norm(koerper(x, [(D4, 0.16, 0.5), (471, 0.13, 1.0), (748, 0.09, 1.0), (1240, 0.05, 0.6)], 1.0)) * 0.4
    return glanz(satt(waldraum(x, r, 0.12, 0.2), 1.6), 560, 9)[:proben(0.5)]


def dorfglocke(r, v):
    """Sturmläuten unten im Dorf: große Turmglocke, drei schwere Schläge, vom Tal gedämpft."""
    teile = []
    for t, st in ((0, 1.0), (0.85, 0.85), (1.7, 0.9)):
        teile += [(t, glocke_eq(erdglocke(r, D3, 5.6 - t, 6.0, 1.0), 800, 0.5, 13), st)]
    return draussen(tief(mische(5.6, *teile), 2600, 1), r, 0.4, 1.6, 1500)[:proben(6.4)]


def welle_start(r, v):
    """Die Welle kommt: Hörner aus hohlen Wurzeln rufen die Quinte hinauf, darunter weiche Trommeln, der Boden atmet mit."""
    n = proben(3.2)
    ruf = hoerner([(0.0, 0.5, 50, 0.6), (0.56, 1.35, 57, 0.85)], 1.0, 3.2, r, 0.85) + hoerner([(0.0, 0.5, 38, 0.4), (0.56, 1.35, 50, 0.6)], 1.0, 3.2, r, 0.8) * 0.7
    ruf = glanz(koerper(ruf, [(f * 1.4, d, s) for f, d, s in STAMM], 0.3), 550, 12)
    hauch = band(rauschen(n, r), 350, 1700, 1) * tief(np.abs(ruf), 12) * (1 + 0.4 * wandern(n, 18, r))
    puls = [(0, 73.4, 0.8), (0.28, 110, 0.35), (0.42, 110, 0.45), (0.56, 73.4, 1.0), (1.12, 110, 0.35), (1.26, 110, 0.45), (1.4, 73.4, 0.8)]
    schlaege = [(t, mische(1.0, (0, trommel(r, f, 0.6), 1.0), (0, pock(r, 2.4 * f, 0.25, 1.6, 0.8), 0.6)), s * 0.34) for t, f, s in puls]
    wurzeln = knarz(r, 0.6, [(0, 14), (0.6, 40)], 1.4) * verlauf(proben(0.6), [(0, 0.2), (0.5, 1), (0.6, 0)])
    return satt(waldraum(mische(3.2, (0, norm(ruf), 0.75), (0, norm(hauch), 0.13), (0, wurzeln, 0.14), *schlaege), r, 0.25, 1.1, 1500), 1.3)[:proben(3.5)]


def gehalten(r, v):
    """Welle geschafft: Wurzelsaiten springen hinauf in einen warmen Klang, kleine Erdglocken und ein paar Tropfen antworten."""
    lauf = [(0.0, G3, 0.5), (0.0, D4, 0.5), (0.13, G4, 0.55), (0.26, H4, 0.6), (0.42, D3, 0.7), (0.42, A3, 0.5), (0.43, D4, 0.55), (0.45, A4, 0.6), (0.47, D5, 0.8), (0.76, E5, 0.4), (0.92, D5, 0.45)]
    teile = [(t, wurzelsaite(r, f, 1.9, 2.0, 0.34), s) for t, f, s in lauf]
    teile += [(0.42, erdglocke(r, D4, 2.3, 2.6, 0.4), 0.42), (0.42, trommel(r, 73.4, 0.7), 0.4), (0.0, pock(r, G3, 0.25, 1.4, 0.5), 0.3)]
    teile += [(t, tropfen(r, f, 0.6, 0.4), s) for t, f, s in ((0.6, A5, 0.13), (1.06, D6, 0.10), (1.24, A5, 0.08))]
    warm = hoerner([(0.42, 1.0, 50, 0.4), (0.42, 1.0, 57, 0.4), (0.42, 1.0, 62, 0.35)], 1.0, 2.6, r, 0.6)
    return waldraum(mische(2.7, *teile, (0, norm(warm), 0.2)), r, 0.22, 0.8, 1800)[:proben(3.0)]


def durchbruch(r, v):
    """Die Mauer bricht ein: Wurzeln reißen, dann gibt der ganze Hang nach. Quader stürzen in Lehm, Erde rutscht, das Moor schluckt."""
    n = proben(5.2)
    riss = [(t, stein(r, g, 0.4, 0.9), s) for t, g, s in ((0, 1.8, 0.6), (0.13, 1.4, 0.45), (0.24, 2.4, 0.6), (0.36, 3.0, 0.75))]
    sturz = mische(1.6, (0, trommel(r, 41, 1.2), 1.0), (0, trommel(r, 82, 0.8), 0.7), (0, pock(r, 170, 0.5, 1.0, 1.0), 1.0), (0, tief(knall(r, 1.2, 3.0, 40, 0.2), 1500), 0.6))
    quader = [(t, mische(0.9, (0, tief(stein(r, g, 0.7, 0.8), 2600), 0.6), (0, pock(r, 420 / g ** 0.7, 0.4, 1.2, 0.9), 0.8), (0, trommel(r, 130 / g ** 0.5, 0.6), 0.6)), s)
        for t, g, s in ((0.8, 4.0, 0.7), (1.08, 3.0, 0.6), (1.36, 5.0, 0.95), (1.8, 2.8, 0.55), (2.1, 4.2, 0.7), (2.65, 3.2, 0.5), (3.25, 2.6, 0.35))]
    hang = band(braun(n, r), 130, 1100, 1) * (0.35 + np.abs(wandern(n, 15, r))) * verlauf(n, [(0, 0.05), (0.45, 1), (2.0, 0.7), (5.2, 0)])
    moor = np.zeros(n)
    kette(moor, r, 2.2, 4.9, [(0, 420), (0.5, 300), (1, 150)], [(0, 14), (1, 4)], 0.8, 0.28, 0.8, 1.7)
    x = mische(5.2, (0, knarz(r, 0.55, [(0, 18), (0.55, 70)], 1.5), 0.55), *riss, (0.48, sturz, 1.0), *quader, (0, norm(hang), 0.42), (0.5, norm(klumpen(r, 3.4, 60, (80, 330), 1.4)), 0.6),
        (0.6, schmatz(r, 0.7, 520, 170, 200), 0.3), (0.55, norm(geroell(r, 3.4, 34, (0.6, 2.6), 1.6, 2800)), 0.32), (0, norm(moor), 0.22))
    return tief(glanz(satt(waldraum(x, r, 0.25, 0.9, 1200), 1.8), 380, 8), 6000, 1)[:proben(5.5)]


# --- Mauer und eigener Körper ---

def stein_setzen(r, v):
    """Ein Quader rutscht kurz über den Lehm und sitzt: dumpfer Stein, nasses Nachgeben, ein paar Krümel."""
    schleif = band(braun(proben(0.11), r), 250, 1500, 1) * verlauf(proben(0.11), [(0, 0.3), (0.03, 1), (0.11, 0.6)]) * (0.5 + np.abs(wandern(proben(0.11), 70, r)))
    g, f = (2.4, 3.0, 2.0)[v], (225, 190, 262)[v]
    return glanz(satt(waldraum(mische(0.6, (0, norm(schleif), 0.28), (0.09, tief(stein(r, g, 0.35, 0.8), 3200), 0.55), (0.09, pock(r, f, 0.3, 1.0, 0.7), 0.85), (0.09, trommel(r, f * 0.5, 0.3), 0.25),
        (0.105, schmatz(r, 0.07 + 0.02 * v, 520, 260, 300), 0.3), (0.2, klumpen(r, 0.22, 3 + v, (260, 460)), 0.16)), r, 0.12), 1.5), 450, 6)


def schritt(r, v):
    """Weicher Lederstiefel auf bemoostem Stein: Ferse, dann Ballen, das Moos gibt nach."""
    f = (242, 268, 222, 254)[v]
    n = proben(0.09)
    moos = band(rauschen(n, r), 350, 1500, 1) * verlauf(n, [(0, 0), (0.02, 1), (0.09, 0)]) * (0.4 + np.abs(wandern(n, 80, r)))
    return tief(mische(0.2, (0, pock(r, f, 0.13, 2.0, 0.7), 0.8), (0.05 + 0.007 * v, pock(r, f * 1.45, 0.1, 2.4, 0.8), (0.4, 0.32, 0.46, 0.36)[v]), (0.045 + 0.005 * v, norm(moos), 0.2)), 2600, 1)


def sprung(r, v):
    """Abstoßen vom Moos, der Umhang fliegt hoch."""
    stoff = atem(r, 0.22, [(0, 330), (0.12, 900), (0.22, 600)], [(0, 0), (0.07, 1), (0.22, 0)])
    return mische(0.3, (0, pock(r, (240, 268)[v], 0.14, 1.7, 0.7), 0.7), (0.02, stoff, 0.32), (0.03, leder(r, 0.1, 420, (640, 560)[v]), 0.16))


def landen(r, v):
    """Beide Stiefel ins Moos: satter Plumps, der Boden federt, ein Krümel rollt."""
    f = (212, 186)[v]
    return glanz(satt(waldraum(mische(0.4, (0, trommel(r, f * 0.5, 0.2), 0.32), (0, pock(r, f, 0.25, 1.6, 0.7), 0.9), (0.028 + 0.012 * v, pock(r, f * 1.4, 0.18, 1.9, 0.9), 0.5), (0.03, schmatz(r, 0.05, 480, 260, 260), 0.16),
        (0.14, klumpen(r, 0.12, 2, (300, 460)), 0.12)), r, 0.1, 0.2), 1.4), 350, 4)


def aufhelfen(r, v):
    """Hand gereicht: Ledergriff, dann ein kleiner warmer Aufstieg."""
    teile = [(t, wurzelsaite(r, f, 1.0, 1.2), s) for t, f, s in ((0.1, F4, 0.55), (0.1, F4 / 2, 0.35), (0.21, A4, 0.6), (0.32, D5, 0.7))]
    return waldraum(mische(1.3, (0, pock(r, 210, 0.2, 1.4, 0.8), 0.45), (0.01, leder(r, 0.16, 380, 620), 0.22), *teile), r, 0.2, 0.5, 1800)


def schluss(r, v):
    """Schlussbild: Der Riss am Himmel atmet auf. Einatmen, Wurzeln spannen sich, dann öffnet sich alles in Erdglocken, Licht und Tropfen."""
    auf = 1.75
    ein = atem(r, auf + 0.25, [(0, 220), (auf, 1500)], [(0, 0), (0.5, 0.25), (auf - 0.05, 1), (auf + 0.25, 0)])
    aus = atem(r, 3.6, [(0, 1700), (0.6, 900), (3.6, 230)], [(0, 0), (0.12, 1), (1.2, 0.5), (3.6, 0)])
    wurzeln = knarz(r, 1.6, [(0, 7), (1.0, 20), (1.6, 58)], 1.5) * verlauf(proben(1.6), [(0, 0.15), (1.4, 1), (1.6, 0)])
    regen = np.zeros(proben(auf))
    kette(regen, r, 0.3, auf - 0.05, [(0, 260), (1, 1000)], [(0, 4), (1, 26)], 1.0, 0.16, 0.6, 1.3)
    glocken = [(auf + t, erdglocke(r, f, 4.1 - t, 4.2, 0.4), s) for t, f, s in ((0, D3, 0.42), (0.07, A3, 0.26), (0.16, D4, 0.55), (0.29, A4, 0.28), (0.46, D5, 0.36))]
    licht = summen(r, 3.9, D5, [(1.0, 1.0), (1.498, 0.8), (2.0, 0.7), (2.245, 0.4), (2.997, 0.3)], [(0, 0), (0.7, 1), (1.6, 0.6), (3.9, 0)], 5.0)
    fallen = [(auf + t, tropfen(r, f, 0.8, 0.55), s) for t, f, s in ((0.55, D6, 0.13), (0.95, A5, 0.14), (1.3, E5, 0.15), (1.85, G5, 0.12), (2.5, D5, 0.12))]
    x = mische(5.85, (0, ein, 0.34), (0.12, wurzeln, 0.26), (0, norm(regen), 0.2), (auf - 0.03, trommel(r, 73.4, 1.3), 0.24), (auf, aus, 0.36), (auf, licht, 0.34), *glocken, *fallen)
    return draussen(x, r, 0.3, 1.2, 1800)[:proben(6.0)]


# --- Bedienung ---

def muenze(r, v):
    """Kleine, schwere Münzen aus altem Messing fallen in den Lederbeutel, mal auf den Holztisch."""
    toene = ((1318, 1568), (1175, 1760), (1397, 1175), (1318, 1760), (1047, 1397), (1568, 1175))[v]
    takt = ((0.0, 0.055), (0.0, 0.042), (0.0, 0.07), (0.0, 0.048), (0.0, 0.062), (0.0, 0.038))[v]
    beutel = pock(r, 300, 0.12, 1.5, 0.8) if v % 3 else holz(r, 370, 0.12, 0.5)
    teile = [(t, messing(r, f, 0.2, 0.13 + 0.03 * i), (0.6, 0.75)[i]) for i, (t, f) in enumerate(zip(takt, toene))]
    if v % 2:
        teile.append((takt[1] + 0.05, messing(r, toene[0] * 1.12, 0.12, 0.08), 0.35))
    return tief(mische(0.28, (0.0, beutel, 0.42), *teile), 5200, 1)


def kauf(r, v):
    """Gekauft: Münzen in den Beutel, der Holzstempel sitzt, ein warmer Zweiklang freut sich."""
    muenzen = [(0.045 * i, muenze(r, i), 0.3) for i in range(3)]
    stempel = [(0.13, holz(r, 215, 0.25, 0.9), 0.5), (0.13, pock(r, 200, 0.3, 1.2, 0.7), 0.7), (0.13, trommel(r, 98, 0.3), 0.35)]
    klang = [(0.15, wurzelsaite(r, D4, 1.1, 1.5), 0.5), (0.15, wurzelsaite(r, A4, 1.1, 1.4, 0.36), 0.5), (0.25, wurzelsaite(r, D5, 1.0, 1.3, 0.36), 0.6), (0.25, erdglocke(r, D4, 1.0, 1.5, 0.3), 0.22)]
    return waldraum(mische(1.25, *muenzen, *stempel, *klang), r, 0.16, 0.4, 1800)[:proben(1.4)]


def geht_nicht(r, v):
    """Freundliches Nein: zweimal auf den hohlen, bemoosten Stamm, der zweite Schlag tiefer."""
    klopf = lambda f: mische(0.24, (0, pock(r, f * 1.1, 0.22, 1.4, 0.8), 0.7), (0, holz(r, f, 0.2, 0.3), 0.6), (0, holz(r, f * 2.2, 0.12, 0.0), 0.22))
    return mische(0.42, (0, klopf(D4), 0.8), (0.135, klopf(H3), 1.0))


def knopf(r, v):
    """Daumen auf glattem Holz, darunter Moos."""
    return mische(0.16, (0, pock(r, 340, 0.12, 1.3, 0.5), 0.8), (0, holz(r, 490, 0.1, 0.3), 0.4))


def knopf_drueber(r, v):
    """Fingerkuppe streift Moos."""
    return tief(pock(r, 520, 0.06, 2.4, 0.5), 2200, 1)


def menue_auf(r, v):
    """Ein Buch mit Ledereinband klappt auf, zwei Wurzelsaiten gehen nach oben."""
    return waldraum(mische(0.62, (0, pock(r, 260, 0.2, 1.4, 0.6), 0.5), (0, holz(r, 330, 0.15, 0.5), 0.2), (0.01, tief(leder(r, 0.2, 340, 640), 2200), 0.34), (0.05, wurzelsaite(r, A3, 0.55, 0.7), 0.4), (0.13, wurzelsaite(r, D4, 0.48, 0.7), 0.5)), r, 0.12)


def menue_zu(r, v):
    """Das Buch klappt zu: zwei Saiten nach unten, dann der Deckel auf dem Holz."""
    return waldraum(mische(0.5, (0, leder(r, 0.14, 700, 360), 0.28), (0.0, wurzelsaite(r, D4, 0.4, 0.4), 0.4), (0.07, wurzelsaite(r, A3, 0.4, 0.4), 0.4), (0.14, pock(r, 215, 0.25, 1.3, 0.8), 0.75), (0.14, holz(r, 240, 0.2, 0.6), 0.3)), r, 0.12)


def skill(r, v):
    """Ein Keim geht auf: Erde bricht, Säfte steigen in Blasen hoch, die Knospe ploppt, und die hohle Wurzel klingt warm nach."""
    x = mische(1.7, (0, pock(r, 230, 0.25, 1.5, 0.9), 0.5), (0.02, schmatz(r, 0.3, 280, 900, 130), 0.42), (0.0, knarz(r, 0.32, [(0, 16), (0.32, 60)], 1.6) * verlauf(proben(0.32), [(0, 0.3), (0.25, 1), (0.32, 0)]), 0.22))
    kette(x, r, 0.04, 0.34, [(0, 300), (1, 1050)], [(0, 22), (1, 46)], 0.3, 0.05)
    auf = [(0.36, tropfen(r, D4, 1.1, 0.9), 0.45), (0.36, tropfen(r, A4, 1.1, 0.9), 0.5), (0.43, tropfen(r, D5, 1.0, 0.8), 0.45), (0.52, tropfen(r, G5, 0.8, 0.6), 0.22), (0.62, tropfen(r, A5, 0.8, 0.6), 0.24), (0.36, erdglocke(r, D4, 1.3, 1.8, 0.25), 0.3)]
    return waldraum(x * 1.7 + mische(1.7, *auf), r, 0.2, 0.6, 2000)[:proben(1.9)]


def skillpunkte(r, v):
    """Belohnung: vier gezupfte Schritte nach oben (der Anfang des Hauptthemas umgedreht), jeder von einem Tropfen begleitet."""
    schritte = [(0.0, D4, 0.6), (0.14, E4, 0.6), (0.28, G4, 0.68), (0.46, A4, 0.9)]
    teile = [(t, wurzelsaite(r, f * o, 1.4, 1.7, 0.38), s * st) for t, f, s in schritte for o, st in ((1, 0.8), (2, 0.5))] + [(t, tropfen(r, f * 2, 0.6, 0.4), s * 0.2) for t, f, s in schritte]
    ziel = [(0.46, wurzelsaite(r, D3, 1.4, 1.8), 0.5), (0.46, wurzelsaite(r, D4, 1.4, 1.8), 0.45), (0.46, erdglocke(r, D4, 1.5, 2.2, 0.35), 0.3), (0.46, pock(r, 210, 0.25, 1.6, 0.5), 0.3), (0.0, pock(r, 260, 0.2, 1.6, 0.5), 0.2)]
    return waldraum(mische(1.95, *teile, *ziel), r, 0.2, 0.7, 2000)[:proben(2.2)]
