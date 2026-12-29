"""Stimmen, Schritte und Auftritte der Brocken. Jede Funktion liefert eine Variante. Keine menschlichen Laute."""
from bausteine import *
from moos import *
from stoffe import *


# --- Grundklänge der Körper ---

def platte(r, f):
    """Schieferplatte auf feuchtem Moos: schiefe Teiltöne, die sofort verschluckt werden."""
    n = proben(0.12)
    x = schwinger(n, f * np.array([1.0, 1.52, 2.14, 2.83, 3.7]) * r.uniform(0.95, 1.05, 5), [0.055, 0.045, 0.035, 0.025, 0.015], [0.8, 1.0, 0.75, 0.5, 0.3], 0.0006, r)
    return norm(norm(x) + norm(band(rauschen(n, r), f, 3200, 1)) * abfall(n, 0.025, 0.0004) * 0.75)


def erde(r, sekunden, huelle, takt=20, von=200, bis=1100):
    """Lockere Erde in Bewegung: dunkles Rauschen, das in Schüben krümelt."""
    n = proben(sekunden)
    return norm(band(braun(n, r), von, bis, 1) * (0.3 + np.abs(wandern(n, takt, r))) * verlauf(n, huelle))


def hauch(r, sekunden, bahn, weite=0.3):
    """Luft zieht durch einen Hohlraum: feste Rauschbänder werden der Bahn [(s, Hertz)] nach überblendet, so rutscht kein Ton."""
    n = proben(sekunden)
    lage = np.log2(verlauf(n, bahn))
    stufen = np.arange(np.min(lage) - 0.5, np.max(lage) + 0.5, 0.25)
    return norm(sum(band(rauschen(n, r), 2 ** g * 0.92, 2 ** g * 1.08, 1) * np.exp(-((lage - g) / weite) ** 2) for g in stufen))


# --- Stimmen ---

def laeufer_laut(r, v):
    """Gluckern in schnellen Blasenketten: fragend, schnatternd, zufrieden, aufgeregt, prustend, im Selbstgespräch."""
    dauer = (0.62, 0.78, 0.85, 0.72, 0.46, 0.88)[v]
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
    elif v == 3:  # aufgeregt: zwei Läufe nach oben, der zweite höher, dann ein Purzeln
        kette(x, r, 0.0, 0.19, [(0, 380), (1, 860)], [(0, 40), (1, 60)], 0.8, 0.04)
        kette(x, r, 0.25, 0.45, [(0, 480), (1, 1220)], [(0, 44), (1, 66)], 1.0, 0.04)
        kette(x, r, 0.48, 0.62, [(0, 900), (1, 420)], [(0, 40), (1, 26)], 0.6, 0.08)
    elif v == 4:  # Prusten: Kopf schütteln, das nasse Moos flattert und sprüht ein paar Tropfen
        n = len(x)
        flattern = np.clip(np.sin(2 * np.pi * np.cumsum(verlauf(n, [(0, 27), (0.4, 17)])) / RATE), 0, 1) ** 1.5
        x += norm(tief(band(rauschen(n, r), 330, 1100, 1), 1900) * flattern * verlauf(n, [(0, 0.5), (0.08, 1), (0.38, 0.25), (0.42, 0)])) * 0.8
        kette(x, r, 0.0, 0.34, [(0, 560), (0.3, 720), (1, 400)], [(0, 54), (1, 34)], 0.75, 0.16, 0.4, 0.7)
        blase(x, r, 0.39, 330, 0.6, 0.8)
    else:  # Selbstgespräch: kleine, tiefe Glucker in ungleichen Häppchen, ohne Ziel
        for ab, d, a, b in ((0.0, 0.09, 390, 340), (0.15, 0.05, 460, 450), (0.27, 0.16, 350, 480), (0.52, 0.06, 420, 360), (0.64, 0.13, 330, 270)):
            kette(x, r, ab, ab + d, [(0, a), (1, b)], [(0, 34), (1, 26)], r.uniform(0.6, 0.9), 0.06, 0.4, 1.1)
    atem = band(rauschen(len(x), r), 350, 1500, 1) * tief(np.abs(x), 18)
    x = koerper(x + norm(atem) * 0.12 * np.max(np.abs(x)), [(f * 1.5, d * 0.7, s) for f, d, s in STAMM], 0.35)
    return glanz(satt(x, 1.5), 900, 4)


def panzerling_laut(r, v):
    """Schweres Kauen im Lehm: mahlen, schmatzen, schlucken. Mal gemächlich, mal ein einziger sturer Mahlgang, mal zwei kurze Bisse."""
    dauer = (1.45, 1.6, 1.25, 0.95)[v]
    n = proben(dauer)
    bisse = (((0.0, 0.42), (0.5, 0.52)), ((0.0, 0.30), (0.36, 0.30), (0.74, 0.46)), ((0.0, 0.92),), ((0.0, 0.24), (0.28, 0.34)))[v]
    hoehe = (480, 540, 400, 600)[v]
    punkte, teile = [(0, 0)], []
    for ab, d in bisse:
        punkte += [(ab + 0.03, 0.25), (ab + d * 0.55, 1.0), (ab + d, 0.12)]
        teile += [(ab + d * 0.35, schmatz(r, d * 0.55, 190, hoehe, 150), 0.6), (ab + d * 0.5, pock(r, (135, 125, 112, 145)[v], 0.3, 2.2, 0.6), 0.7)]
    ende = bisse[-1][0] + bisse[-1][1]
    mahl = kehle(r, dauer, [(0, 25), (ende, 34), (dauer, 18)], [([(0, 96), (ende, 116)], 0.13, 1.0), ([(0, 205), (ende, 240)], 0.09, 1.0), ([(0, 335), (ende, 410)], 0.06, 0.9),
        ([(0, 560), (ende, 690)], 0.035, 0.7), ([(0, 1150), (ende, 1300)], 0.016, 0.45)], 0.3)
    sand = band(braun(n, r), 220, 1300, 1) * (0.3 + np.abs(wandern(n, 22, r)))
    h = verlauf(n, punkte + [(dauer, 0)])
    x = mische(dauer, (0, norm(mahl * h), 0.8), (0, norm(sand * h), 0.35), *teile)
    blase(x, r, ende + 0.12, 150, 0.85, 1.0, 1.9)  # Schlucken
    blase(x, r, ende + 0.21, 230, 0.4, 0.9, 1.5)
    return glanz(satt(waldraum(x, r, 0.15), 1.8), 500, 7)[:proben(1.7)]


def werfer_laut(r, v):
    """Ein schlaksiger hohler Stamm hat Zeit: Er setzt sich mit immer langsamerem Knarzen, und im Rumpf gurgelt Regenwasser."""
    dauer = (0.95, 1.0, 0.75, 1.35)[v]
    x = np.zeros(proben(dauer))
    tief_st = [(f * (0.95, 0.85, 1.1, 0.8)[v], d * 1.25, s) for f, d, s in STAMM]
    # Knarzer: (Beginn, Dauer, Takt am Anfang, Takt am Ende, Stärke), Gurgeln: (Beginn, Ende, Tonbogen, Stärke)
    knarzer = (((0.0, 0.66, 21, 8, 1.0),), ((0.62, 0.3, 22, 10, 0.5),), ((0.0, 0.24, 24, 15, 0.7), (0.3, 0.4, 19, 8, 1.0)), ((0.0, 1.05, 18, 6, 0.9),))[v]
    gurgeln = (((0.5, 0.85, (300, 210), 0.5),), ((0.0, 0.3, (240, 400), 0.9), (0.33, 0.66, (380, 200), 1.0)), ((0.18, 0.32, (330, 260), 0.35),), ((0.35, 0.6, (230, 330), 0.45), (0.85, 1.25, (320, 170), 0.6)))[v]
    for ab, d, a, b, st in knarzer:
        k = tief(knarz(r, d, [(0, a), (d, b)], 0.8, tief_st), 1500)
        x += mische(dauer, (ab, k * verlauf(len(k), [(0, 0.2), (0.12, 1), (d * 0.6, 0.7), (d, 0)]), st))
    nass = np.zeros(len(x))
    for ab, bis, (a, b), st in gurgeln:
        kette(nass, r, ab, bis, [(0, a), (1, b)], [(0, 24), (1, 14)], st, 0.09, 0.6, 1.6)
    x += koerper(nass, tief_st, 0.55) * 0.8
    return glanz(satt(waldraum(x, r, 0.16, 0.25), 1.4), 600, 4)[:proben(1.4)]


def werfer_ausholen(r, v):
    """Ein nasser Baumstamm saugt sich voll: Auftakt aus schwerem Holzruck und dickem Gluck, dann steigen Gluckern und Luftholen im hohlen Rumpf bis zum Anschlag."""
    dauer = (1.0, 1.1, 0.92)[v]
    n = proben(dauer)
    lage = (1.0, 0.9, 1.1)[v]
    rucke = ((0.0, 0.42, 0.76), (0.0, 0.56), (0.0, 0.34, 0.74))[v]  # Anteile der Dauer
    fuellt = lambda von, bis: [(0, von * lage), (dauer * 0.5, (von * bis) ** 0.5 * lage * 0.92), (dauer, bis * lage)]  # wie eine Flasche, die voll wird
    schwall = verlauf(n, [(0, 0.35), (dauer * 0.5, 0.55), (dauer - 0.03, 1.5), (dauer, 0)])
    luft = (hauch(r, dauer, fuellt(210, 520)) + hauch(r, dauer, fuellt(470, 1050)) * 0.9) * schwall * (1 + 0.3 * wandern(n, 11, r))
    nass = np.zeros(n)
    kette(nass, r, 0.06, dauer - 0.04, [(0, 190 * lage), (0.5, 270 * lage), (1, 560 * lage)], [(0, 9), (0.6, 15), (1, 26)], 1.0, 0.15, 0.9, 1.6)
    kette(nass, r, dauer * 0.3, dauer - 0.04, [(0, 420 * lage), (1, 940 * lage)], [(0, 9), (1, 24)], 0.75, 0.15, 0.7, 1.4)
    nass = koerper(nass * verlauf(n, [(0, 0.7), (dauer, 1.4)]), [(f * lage, d * 1.4, s) for f, d, s in STAMM[:5]], 0.5)
    x = mische(dauer + 0.12, (0, norm(luft), 0.8), (0, norm(nass), 0.65), (0, tief(holz(r, 400 * lage, 0.2, 0.5), 1700), 0.75))
    for i, a in enumerate(rucke):  # das schwere Holz gibt nach, jedes Mal enger und stärker
        hoehe, d = lage * 0.78 * 1.17 ** i, 0.13
        ruck = kehle(r, d, [(0, 48), (d, 30)], [([(0, f * hoehe)], t * 1.3, s) for f, t, s in STAMM[:5]], 0.3) * verlauf(proben(d), [(0, 1), (d, 0.2)])
        x += mische(dauer + 0.12, (dauer * a, ruck, 0.5 + 0.06 * i), (dauer * a, pock(r, 165 * hoehe / 0.78, 0.25, 1.6, 0.6), 0.42 if i else 0.8))
    blase(x, r, 0.07, 260 * lage, 0.7, 1.0, 2.0)
    blase(x, r, 0.105, 520 * lage, 0.75, 0.9, 1.7)
    return tief(glanz(satt(waldraum(x, r, 0.12, 0.2), 1.8), 350, 5), 2600, 1)[:proben(1.2)]


def anfuehrer_laut(r, v):
    """Der Hügel döst: Luft zieht langsam durch Gras, Wurzeln und Höhlen ein und wieder aus, dazwischen löst sich ein Tropfen."""
    dauer = (2.7, 2.4, 2.75)[v]
    n = proben(dauer)
    # ein und lang wieder aus / nur ein tiefes Seufzen / langes Luftholen, dann ein weiches Aus
    zug = ([(0, 0), (0.6, 0.6), (0.95, 0.08), (1.45, 1.0), (1.9, 0.6), (dauer, 0)], [(0, 0), (0.55, 1.0), (1.2, 0.55), (dauer, 0)], [(0, 0), (1.05, 0.7), (1.4, 0.06), (1.8, 1.0), (2.1, 0.7), (dauer, 0)])[v]
    wende = (0.95, 0.4, 1.4)[v]
    lage = (1.0, 0.88, 1.1)[v]
    bahn = lambda f: [(0, f * 0.85 * lage), (wende * 0.8, f * 1.15 * lage), (wende + 0.4, f * lage), (dauer, f * 0.7 * lage)]
    luft = hauch(r, dauer, bahn(190)) * 0.35 + hauch(r, dauer, bahn(340)) * 0.6 + hauch(r, dauer, bahn(720)) * 0.8 + hauch(r, dauer, bahn(1450), 0.5) * 0.7
    gras = band(rauschen(n, r), 1000, 2800, 1) * np.clip(wandern(n, 24, r), 0, None) ** 2
    x = norm(luft * verlauf(n, zug) * (1 + 0.2 * wandern(n, 5, r))) + norm(gras * verlauf(n, zug)) * 0.2
    for t, f in (((1.05, 420), (2.1, 300)), ((1.3, 340), (1.42, 520)), ((1.42, 380), (2.3, 280)))[v]:
        blase(x, r, t, f, 0.4, 0.8, 1.6)
    return tief(waldraum(x, r, 0.2, 0.4, 1600), 3200, 1)[:proben(2.8)]


def anfuehrer_ruf(r, v):
    """Ein Hang rutscht ab, und darunter atmet das Moor: Einatmen, Grollen, das sich öffnet, Klumpen, letzte große Blasen."""
    dauer = (3.2, 2.8, 3.3)[v]
    n = proben(dauer)
    # zwei Wellen, die zweite größer / kurzes Luftholen und ein einziger langer Ausbruch / drei Anläufe, jeder weiter offen
    h = verlauf(n, ([(0, 0), (0.3, 0.22), (0.5, 0.18), (0.72, 0.9), (0.92, 0.75), (1.22, 0.13), (1.4, 0.13), (1.68, 1.0), (2.05, 0.7), (2.6, 0.12), (3.2, 0)],
        [(0, 0), (0.2, 0.25), (0.36, 0.15), (0.6, 1.0), (1.1, 0.85), (1.45, 0.95), (2.1, 0.2), (2.8, 0)],
        [(0, 0), (0.12, 0.55), (0.4, 0.12), (0.62, 0.75), (1.0, 0.15), (1.35, 1.0), (1.95, 0.8), (2.6, 0.12), (3.3, 0)])[v])
    gipfel, tal, hoch2, aus = ((0.72, 1.35, 1.75, 2.8), (0.6, 1.1, 1.45, 2.4), (0.62, 1.0, 1.45, 2.8))[v]
    lage = (1.0, 0.92, 1.06)[v]
    auf = lambda zu, offen: [(0, zu * lage), (gipfel, offen * 0.9 * lage), (tal, (zu, offen, zu)[v] * lage), (hoch2, offen * 1.1 * lage), (aus, zu * 0.85 * lage)]
    grollen = kehle(r, dauer, [(0, 20), (gipfel, 40), (tal, (27, 43, 27)[v]), (hoch2, 47), (aus - 0.2, 22), (dauer, 13)], [(auf(78, 98), 0.16, 0.65), (auf(150, 215), 0.10, 1.0), (auf(265, 390), 0.07, 1.0),
        (auf(450, 640), 0.045, 0.8), (auf(760, 1050), 0.028, 0.5), (auf(1300, 1700), 0.015, 0.25)], 0.22)
    hang = band(braun(n, r), 130, 900, 1) * (0.35 + np.abs(wandern(n, 17, r)))
    moor = tief(braun(n, r), 120) * (1 + 0.3 * wandern(n, 5, r))
    x = norm(grollen * h) + norm(hang * h) * 0.4 + norm(moor * h) * 0.2
    kette(x, r, 0.05, gipfel - 0.12, [(0, 120), (1, 300)], [(0, 9), (1, 24)], 0.3, 0.2, 0.7, 1.6)
    kette(x, r, 1.0, dauer - 0.3, [(0, 330), (0.5, 260), (1, 130)], [(0, 15), (1, 5)], 0.42, 0.28, 0.8, 1.8)
    rutsch = klumpen(r, 1.5, 20, (75, 230), 1.6)
    geroell_dumpf = geroell(r, 1.2, 24, (1.0, 3.0), 1.6, 1500)
    ab = (1.6, 0.55, 1.3)[v]
    x = mische(dauer + 0.2, (0, norm(x), 0.95), (ab, norm(rutsch), 0.42), (ab, norm(geroell_dumpf), 0.2))
    return glanz(satt(waldraum(x, r, 0.2, 0.5, 1000), 1.4), 260, 7)[:proben(3.5)]


# --- Schritte ---

def laeufer_schritt(r, v):
    """Hüpfer ins nasse Moos: kleiner Tupfer, das Polster gibt nach. Nur manchmal steigt danach eine Blase auf."""
    x = mische(0.2, (0, pock(r, (300, 345, 270, 320, 285)[v], 0.12, 1.3, 0.8), 0.8))
    for t in r.uniform(0.01, 0.04, 3):
        blase(x, r, t, r.uniform(420, 750), 0.08, 0.6, 0.6)
    if v in (1, 4):
        blase(x, r, 0.085, (610, 470)[v == 4], 0.17, 0.6, 0.8)
    return tief(x, 4500, 1)


def panzerling_schritt(r, v):
    """Schwer in den Lehm gestapft, der Fuß löst sich schmatzend, und eine Platte klappert leise nach."""
    ab = (0.10, 0.13, 0.085, 0.12)[v]
    x = mische(0.42, (0, pock(r, (125, 112, 138, 118)[v], 0.32, 1.7, 0.8), 0.9), (0.02, erde(r, 0.16, [(0, 1), (0.16, 0)], 30), 0.3), (0.05, schmatz(r, 0.07, 240, (430, 360, 500, 400)[v], 150), 0.11),
        (ab, platte(r, (640, 560, 720, 600)[v]), 0.27), (ab + (0.05, 0.065, 0.04, 0.09)[v], platte(r, (780, 700, 650, 820)[v]), (0.14, 0.17, 0.14, 0.11)[v]))
    return tief(glanz(satt(x, 1.5), 300, 5), 3800, 1)


def werfer_schritt(r, v):
    """Ein langes Bein tappt auf: hohler Holzfuß, vom Moos halb verschluckt."""
    f = (235, 262, 214, 248)[v]
    fuss = koerper(tief(holz(r, f * 1.55, 0.22, 0.4), 2200), [(g * f / 236 * r.uniform(0.95, 1.05), d * 0.65, s) for g, d, s in STAMM], 0.45)
    x = mische(0.32, (0, fuss, 0.6), (0, pock(r, f * 0.8, 0.24, 1.8, 0.9), 0.5), (0.004, erde(r, 0.14, [(0, 0.6), (0.02, 1), (0.14, 0)], 40, 350, 1500), 0.3))
    if v % 2:  # das Gelenk gibt nach
        x += mische(0.32, (0.09, knarz(r, 0.1, [(0, 45), (0.1, 28)], 0.9) * verlauf(proben(0.1), [(0, 0), (0.02, 1), (0.1, 0)]), 0.16))
    return glanz(x, 350, 3)


def anfuehrer_schritt(r, v):
    """Ein Hügel setzt auf: breiter Bauch, die Erde darunter gibt knirschend nach, Klumpen rollen von den Flanken."""
    dauer = (0.8, 0.95, 0.7, 0.9)[v]
    f = (88, 78, 97, 83)[v]
    x = mische(dauer, (0, pock(r, f, 0.5, 1.6, 0.6), 0.8), (0, pock(r, f * 2.3, 0.3, 1.6, 0.9), 0.65), (0, trommel(r, f * 0.75, 0.4), 0.3),
        (0.01, erde(r, 0.45, [(0, 0.7), (0.05, 1), (0.45, 0)], 26), 0.5), (0.12, klumpen(r, dauer - 0.4, (6, 9, 5, 7)[v], (130, 330)), 0.32), (0.05, schmatz(r, (0.2, 0.28, 0.16, 0.24)[v], 160, 380, 140), 0.25))
    return glanz(satt(waldraum(x, r, 0.18, 0.35, 1000), 1.9), 260, 7)[:proben(1.1)]


# --- Auftritt und Rüstung ---

def auftauchen(r, v):
    """Ein Brocken wühlt sich hoch: Die Erde rumort, reißt schmatzend auf, dann schüttelt er sich, und die Krümel fliegen."""
    durch, dauer = ((0.45, 1.15), (0.58, 1.35), (0.34, 0.95))[v]  # Augenblick des Durchbruchs, Gesamtdauer
    n = proben(dauer)
    wuehlen = erde(r, durch + 0.12, [(0, 0.15), (durch * 0.6, 0.5), (durch, 1), (durch + 0.12, 0)], 15, 160, 900)
    stoesse = [(durch * a, pock(r, f, 0.25, 2.0, 0.8), s) for a, f, s in ((0.05, 130, 0.35), (0.42, 150, 0.45), (0.72, 175, 0.55))]
    ab = durch + 0.14
    schwung = verlauf(n, [(ab, (15, 13, 17)[v]), (dauer, (9, 7, 11)[v])]) * np.exp(0.12 * wandern(n, 5, r))
    schuetteln = np.clip(np.sin(2 * np.pi * np.cumsum(schwung) / RATE) + 0.15, 0, 1) * (1 + 0.3 * wandern(n, 8, r))
    fell = tief(band(rauschen(n, r), 280, 1100, 1), 2000) * schuetteln * verlauf(n, [(ab, 0), (ab + 0.05, 1), (dauer - 0.1, 0.15), (dauer, 0)])
    x = mische(dauer, (0, wuehlen, 0.6), *stoesse, (durch - 0.2, schmatz(r, 0.2, 220, (560, 470, 640)[v], 170), 0.55), (durch, pock(r, (165, 145, 185)[v], 0.35, 1.4, 0.9), 0.9),
        (0, norm(fell), 0.42), (ab, klumpen(r, dauer - ab - 0.25, (9, 11, 7)[v], (190, 480)), 0.4))
    return glanz(satt(waldraum(x, r, 0.15), 1.5), 400, 4)[:proben(1.4)]


def platten_klappern(r, v):
    """Schieferplatten auf nassem Rücken rücken sich zurecht: ein paar matte Klapperer, die ausrollen."""
    zeiten = ((0.0, 0.07, 0.125, 0.21, 0.26), (0.0, 0.045, 0.16, 0.2, 0.31, 0.40), (0.0, 0.09, 0.15, 0.19))[v]
    hoehen = r.permutation([520, 610, 690, 790, 580, 860])
    x = mische(zeiten[-1] + 0.14, *[(t + r.uniform(0, 0.006) * (t > 0), platte(r, f), (0.95 - 1.6 * t) * r.uniform(0.75, 1)) for t, f in zip(zeiten, hoehen)], (0, pock(r, 210, 0.16, 1.8, 0.7), 0.35))
    return tief(waldraum(x, r, 0.12, 0.15), 2600, 1)
