"""Kampfklänge: Treffer und Tod nach Stoff, Schläge auf die Mauer, Waffen, eigener Körper. Jede Funktion liefert eine Variante."""
from bausteine import *
from moos import *
from stoffe import *

MAUER = [(74, 0.5, 0.3), (109, 0.5, 0.45), (157, 0.85, 0.7), (211, 1.0, 1.0), (249, 0.95, 1.0), (307, 0.9, 1.0), (366, 0.8, 1.0), (447, 0.65, 0.95), (571, 0.45, 0.85), (735, 0.3, 0.65), (960, 0.18, 0.45)]  # dickes Mauerwerk


# --- Stoffe ---

def platte(r, f, t60=0.07):
    """Dünne Schieferplatte: viele schiefe Teiltöne, trockener Klack, sofort wieder still."""
    n = proben(t60 * 1.3 + 0.02)
    klang = schwinger(n, f * np.array([1, 1.47, 1.83, 2.36, 2.75, 3.3]) * r.uniform(0.95, 1.05, 6), t60 / (1 + 0.25 * np.arange(6)), [1, 0.9, 0.7, 0.45, 0.3, 0.2], 0.0004, r)
    return raender(norm(klang) + norm(band(rauschen(n, r), f, f * 3.5, 1) * abfall(n, 0.014, 0.0003)) * 0.6, 0.0002, 0.01)


def trudeln(r, f, erst, enger, anzahl, t60=0.06):
    """Eine Platte trudelt aus: Die Aufschläge folgen immer schneller und werden leiser."""
    zeiten = np.cumsum(np.concatenate([[0], erst * enger ** np.arange(anzahl - 1)]))
    return mische(zeiten[-1] + 0.12, *[(t, platte(r, f * (1.0, 1.13)[i % 2], t60), r.uniform(0.75, 1.0) * (1 - i / anzahl) ** 0.8) for i, t in enumerate(zeiten)])


def ast(r, f, sekunden=0.35, lang=1.0):
    """Schlag auf hohles, nasses Holz. f ist sein stärkster Hohlraum."""
    n = proben(sekunden)
    moden = np.array(STAMM)
    klang = schwinger(n, moden[:, 0] * f / 236 * r.uniform(0.96, 1.04, 6), moden[:, 1] * lang, moden[:, 2], 0.0007, r)
    return norm(norm(klang) + norm(band(rauschen(n, r), f * 1.5, f * 7, 1) * abfall(n, 0.022, 0.0004)) * 0.4)


def bruch(r, f, sekunden=0.12):
    """Ein Ast bricht: Fasern reißen in einer dichten, unregelmäßigen Folge."""
    return mische(sekunden + 0.15, *[(t, ast(r, f * r.uniform(0.8, 1.7), 0.12, 0.5), r.uniform(0.3, 1.0)) for t in np.concatenate([[0], np.sort(r.uniform(0, 1, 7) ** 1.4) * sekunden])])


def matsch(r, sekunden, unten=180, oben=1800):
    """Nasser Klatsch: Rauschen, das in Fetzen reißt und dabei dunkel wird."""
    n = proben(sekunden)
    fetzen = 0.35 + np.abs(wandern(n, 45, r))
    return norm(norm(band(rauschen(n, r), unten * 2, oben, 1) * abfall(n, sekunden * 0.4, 0.0005)) + norm(band(rauschen(n, r), unten, oben * 0.4, 1) * fetzen * abfall(n, sekunden, 0.004)) * 0.8)


def knistern(r, sekunden, von, bis, dichte):
    """Schmatzender Lehm ohne den Plopp am Ende."""
    return raender(schmatz(r, sekunden, von, bis, dichte)[:proben(sekunden)], 0.0004, 0.02)


# --- Treffer ---

def treffer_stein(r, v):
    """Pfeil fährt in bemoosten Fels: sattes Pock, nasser Matsch, Stein darunter, nur manchmal eine Blase."""
    f = (235, 262, 212, 285)[v]
    nass = (schmatz, knistern, knistern, knistern)[v]
    x = mische(0.4, (0, pock(r, f, 0.28, 1.0, 0.6), 0.95), (0.001, tief(stein(r, 0.9 + 0.2 * v, 0.12, 0.6), 4000), 0.36), (0.012, nass(r, 0.055 + 0.01 * v, 330, 760, 420), 0.32))
    if v == 3:
        blase(x, r, 0.15, 370, 0.12, 0.7)
    return tief(glanz(satt(x, 1.5), 1000, 3), 5500, 1)


def treffer_schiefer(r, v):
    """Panzerling: mehrere dünne Lagen Schiefer klacken aufeinander und scheppern kurz nach, vom nassen Moos dazwischen gedämpft."""
    f = (690, 780, 620)[v]
    lagen = [(t, platte(r, f * h, 0.075), s) for t, h, s in zip((0, 0.007, 0.017, 0.031), ((1, 1.31, 0.84, 1.17), (1, 0.8, 1.24, 0.92), (1, 1.22, 1.45, 0.88))[v], (1.0, 0.7, 0.6, 0.45))]
    x = mische(0.32, *lagen, (0.055 + 0.008 * v, trudeln(r, f * 1.15, 0.04, 0.78, 5, 0.045), 0.36), (0, pock(r, 310, 0.12, 1.0, 0.4), 0.4))
    return tief(satt(x, 1.4), 3800, 1)


def treffer_lehm(r, v):
    """Werfer: satter Lehm, dahinter antwortet der hohle Stamm mit einem dunklen Bonk."""
    f = (168, 188, 152)[v]
    x = mische(0.42, (0, pock(r, f * 0.8, 0.3, 1.5, 0.5), 0.6), (0, matsch(r, 0.14, 170, 1500), 0.55), (0.014, ast(r, f * 1.65, 0.42, 2.9), 0.95), (0.02, knistern(r, 0.07 + 0.01 * v, 520, 240, 300), 0.25))
    return tief(satt(x, 1.6), 2600, 1) * verlauf(len(x), [(0, 1), (0.2, 1), (0.42, 0)])


def treffer_schwach(r, v):
    """Glut im Moos platzt satt auf, darin fallen verstreute, warme Tropfen in die hohle Wurzel."""
    grund = (293.7, 329.6, 261.6, 349.2)[v]
    tropfen = (((0.030, 2.0, 1.0), (0.105, 3.0, 0.6), (0.145, 2.52, 0.35), (0.26, 4.0, 0.22)), ((0.022, 3.0, 0.8), (0.078, 2.0, 1.0), (0.19, 3.37, 0.35)),
        ((0.036, 2.52, 1.0), (0.062, 4.0, 0.4), (0.15, 3.0, 0.55), (0.23, 2.0, 0.25)), ((0.026, 2.0, 0.9), (0.092, 2.52, 0.6), (0.118, 3.37, 0.5), (0.24, 3.0, 0.2)))[v]
    n = proben(0.75)
    x = mische(0.75, (0, pock(r, 185 + 8 * v, 0.3, 1.0, 0.7), 0.9), (0.004, schmatz(r, 0.07, 380, 950, 420), 0.4))
    nass = np.zeros(n)
    for t, h, st in tropfen:
        m = n - proben(t)
        f = grund * h * r.uniform(0.985, 1.015) * (1 + 0.012 * wandern(m, 8, r)) * (1 - 0.05 * np.exp(-np.arange(m) / RATE / 0.012))
        for teil, d, s in ((0.5, 0.26, 0.5), (1.0, 0.34, 1.0), (1.52, 0.16, 0.35), (2.09, 0.12, 0.3), (2.76, 0.08, 0.25)):
            nass[-m:] += st * s * gleiten(f * teil, r.uniform(0, 6)) * abfall(m, d, 0.002) * (1 + 0.3 * wandern(m, 14, r))
        blase(nass, r, t, grund * h * 0.7, 0.9 * st, 0.6, 1.0)
    # die Glut: warmer Schein aus Rauschen in den Hohlräumen, der aufgeht und flackernd verlischt
    glut = sum(band(rauschen(n, r), grund * h * 0.94, grund * h * 1.06, 1) * s for h, s in ((1, 1.0), (1.5, 0.9), (2, 0.8), (3, 0.6), (5, 0.4)))
    glut *= verlauf(n, [(0, 0), (0.035, 1), (0.2, 0.5), (0.6, 0)]) * (0.5 + np.abs(wandern(n, 30, r)))
    x += norm(koerper(nass, [(f * 1.9, d, s) for f, d, s in STAMM], 0.25)) * 0.9 + norm(glut) * 0.34
    return glanz(satt(waldraum(x, r, 0.16, 0.35, 2200), 1.6), 1200, 4)[:proben(0.8)]


def treffer_front(r, v):
    """Prallt an der Felsplatte ab: trockenes, totes Tock ohne Nachklang, der Pfeil hüpft einmal weg."""
    n = proben(0.09)
    f = (430, 475, 395)[v]
    tock = schwinger(n, f * np.array([1, 1.62, 2.21, 3.05]) * r.uniform(0.97, 1.03, 4), [0.045, 0.035, 0.028, 0.02], [1, 0.8, 0.6, 0.3], 0.0004, r)
    x = mische(0.2, (0, norm(tock), 1.0), (0, tief(stein(r, 1.3, 0.05, 0.9), 3200), 0.6), (0, schlag(n, 230, 170, 0.01, 0.06), 0.5), (0.062 + 0.012 * v, ast(r, 640 + 50 * v, 0.05, 0.35), 0.2))
    return tief(satt(x, 3.2), 3600, 1)


# --- Tod ---

def tot_stein(r, v):
    """Feuchtes Aufplatzen: Haut reißt, Druck entweicht, Blasen quellen nach, dann plumpsen die Erdklumpen."""
    dauer = (1.1, 1.0, 1.2, 1.05)[v]
    n = proben(0.5)
    platz = schlag(n, 170 - 12 * v, 66, 0.022, 0.3, 0.001) * 0.8 + norm(band(rauschen(n, r), 300, 3800, 1) * abfall(n, 0.10, 0.0005)) * 0.75 + norm(band(rauschen(n, r), 180, 700, 1) * abfall(n, 0.32, 0.004)) * 0.5
    x = mische(dauer, (0, pock(r, 150 + 12 * v, 0.4, 1.0, 0.6), 0.8), (0, platz, 0.75), (0.005, schmatz(r, 0.13 + 0.02 * v, 620, 240, 380), 0.55),
        (0, tief(stein(r, 2.2, 0.3, 0.8), 2200), 0.28))
    kette(x, r, 0.07, 0.42, ([(0, 260), (1, 640)], [(0, 420), (1, 230)], [(0, 240), (0.4, 520), (1, 300)], [(0, 520), (0.5, 280), (1, 450)])[v], [(0, 42), (1, 16)], 0.34, 0.2, 0.8, 1.2)
    x += mische(dauer, (0.2, klumpen(r, dauer - 0.45, 9 + v, (120, 330), 1.1), 0.72))
    return tief(glanz(satt(waldraum(x, r, 0.16), 1.6), 700, 4), 6000, 1)[:proben(1.3)]


def tot_schiefer(r, v):
    """Der Schieferstapel bricht auf, die Lagen rutschen übereinander weg, die letzten Platten trudeln im Moos aus."""
    f = (560, 620, 500)[v]
    n = proben(0.55)
    rutsch = sum(band(rauschen(n, r), f * h * 0.9, f * h * 1.1, 1) for h in (0.8, 1.3, 2.1)) * (0.2 + np.abs(wandern(n, 38, r))) * verlauf(n, [(0, 0.3), (0.12, 1), (0.55, 0)])
    lagen = [(0.9 * t, platte(r, f * r.uniform(0.7, 1.6), r.uniform(0.06, 0.1)), r.uniform(0.35, 0.8) * (1 - t)) for t in np.sort(r.uniform(0, 1, 16) ** 1.5) * 0.7]
    x = mische(1.25, (0, pock(r, 170, 0.35, 1.0, 0.6), 0.8), (0, schlag(proben(0.3), 150, 72, 0.02, 0.25), 0.5), (0, platte(r, f, 0.12), 0.9), (0.011, platte(r, f * 1.36, 0.1), 0.7),
        (0.03, norm(rutsch), 0.4), *lagen, ((0.36, 0.3, 0.42)[v], trudeln(r, f * 1.1, (0.13, 0.15, 0.11)[v], 0.8, 9 - v, 0.075), 0.55), ((0.52, 0.62, 0.3)[v], trudeln(r, f * 0.74, 0.1, 0.76, 7, 0.08), 0.45))
    return tief(satt(waldraum(x, r, 0.14), 1.5), 3600, 1)[:proben(1.25)]


def tot_lehm(r, v):
    """Der Lehmbauch platzt, der Stamm darin bricht, dann plumpst alles in schweren, nassen Batzen herunter."""
    b = (0.09, 0.14, 0.06)[v]
    x = mische(1.2, (0, matsch(r, 0.4, 150, 1700), 0.85), (0, pock(r, 118 - 6 * v, 0.4, 1.6, 0.6), 0.9), (0.01, schmatz(r, 0.16, 560, 190, 300), 0.45), (b, bruch(r, 290 + 25 * v, 0.13), 0.75),
        *[(t, pock(r, f, 0.3, 2.2, 0.9), s) for t, f, s in zip(((0.36, 0.55, 0.68), (0.42, 0.52, 0.8), (0.33, 0.6, 0.74))[v], (112, 150, 185), (0.95, 0.6, 0.4))],
        ((0.37, 0.43, 0.34)[v], matsch(r, 0.2, 160, 1000), 0.4), ((0.56, 0.7, 0.5)[v], ast(r, 250, 0.3, 1.5), 0.32))
    if v == 0:
        blase(x, r, 0.86, 210, 0.2, 0.9, 1.4)
    return tief(glanz(satt(waldraum(x, r, 0.15), 1.6), 600, 3), 4200, 1)[:proben(1.2)]


def anfuehrer_tot(r, v):
    """Ein ganzer Hügel sackt zusammen: Er reißt auf, rutscht, schlägt in zwei Wellen auf, das Moor gurgelt nach, zuletzt fallen Klumpen."""
    dauer = 4.4
    n = proben(dauer)
    huelle = verlauf(n, [(0, 0.12), (0.5, 0.25), (0.9, 0.5), (0.97, 1.0), (1.4, 0.55), (1.6, 0.5), (1.7, 0.95), (2.6, 0.35), (4.4, 0)])
    hang = norm(band(braun(n, r), 140, 950, 1) * (0.35 + np.abs(wandern(n, 16, r))) * huelle)
    grund = norm(tief(braun(n, r), 110) * huelle)
    gurgeln = np.zeros(n)
    kette(gurgeln, r, 0.3, 1.0, [(0, 380), (1, 170)], [(0, 16), (1, 30)], 0.5, 0.25, 0.7, 1.5)
    kette(gurgeln, r, 1.3, 3.6, [(0, 420), (0.4, 260), (1, 140)], [(0, 26), (1, 5)], 0.8, 0.28, 0.8, 1.8)
    aufschlag = lambda f: satt(mische(1.6, (0, trommel(r, f, 1.2), 1.0), (0, pock(r, f * 2.6, 0.45, 1.3, 0.8), 0.9), (0, matsch(r, 0.8, 130, 1300), 0.6), (0, tief(stein(r, 4.0, 0.6, 0.9), 1800), 0.5)), 2.2)
    x = mische(dauer, (0, pock(r, 130, 0.4, 1.0, 0.7), 0.5), (0, bruch(r, 210, 0.5), 0.45), (0.05, knarz(r, 0.85, [(0, 34), (0.85, 12)], 0.75), 0.3), (0, hang, 0.5), (0, grund, 0.35), (0, gurgeln, 0.32),
        (0.92, aufschlag(46), 1.1), (1.62, aufschlag(39), 0.85), (1.0, klumpen(r, 2.7, 34, (75, 280), 1.5), 0.6), (1.0, geroell(r, 2.2, 22, (1.0, 3.2), 1.7, 1500), 0.3))
    return tief(satt(glanz(waldraum(x, r, 0.24, 0.8, 1100), 300, 5), 1.9), 3600, 1)[:proben(4.4)] * verlauf(n, [(0, 1), (3.4, 1), (4.4, 0)])


def panzer_bricht(r, v):
    """Die große Felsplatte reißt ab: Riss läuft durch den Stein, kurzer Moment Luft, schwerer Fall, Scherben kippen nach."""
    fall = (0.34, 0.27)[v]
    risse = [(fall * 0.75 * a ** 0.7, tief(stein(r, 1.3 + 1.4 * a, 0.25, 1.0), 2600), 0.75 - 0.3 * a) for a in np.sort(r.uniform(0, 1, 8))]
    x = mische(1.35, (0, tief(stein(r, 2.2, 0.4, 1.0), 2800), 0.9), (0, platte(r, 390 + 40 * v, 0.2), 0.6), *risse, (0.02, knarz(r, fall, [(0, 60), (fall, 24)], 0.8), 0.3),
        (fall, pock(r, 135, 0.4, 1.2, 0.7), 0.9), (fall, trommel(r, 58, 0.5), 0.7), (fall, platte(r, 270, 0.26), 0.75), (fall, tief(stein(r, 3.6, 0.5), 2000), 0.6),
        (fall + 0.12, trudeln(r, 420 + 50 * v, 0.15, 0.78, 7, 0.1), 0.42), (fall + 0.06, klumpen(r, 0.6, 9, (130, 340)), 0.4))
    return tief(glanz(satt(waldraum(x, r, 0.18, 0.4), 1.6), 500, 3), 3800, 1)[:proben(1.4)]


# --- An der Mauer ---

def hieb(r, sekunden, ort, wucht):
    """Schlag, wie man ihn oben durch das Mauerwerk hört: Alle Steine dröhnen mit, kurz darauf kommt er vom Fuß der Mauer zurück."""
    n = proben(0.55 * wucht)
    druck = band(rauschen(n, r), 170, 900, 1) * (0.5 + np.abs(wandern(n, 24, r))) * abfall(n, 0.55 * wucht, 0.001)
    stoss = mische(sekunden, (0, pock(r, 190 / wucht, 0.3, 1.8, 0.8), 1.0), (0, norm(druck), 0.9), (0, tief(stein(r, 2.2 * wucht, 0.4, 0.8), 1700), 0.6), (0.095 * wucht, pock(r, 165 / wucht, 0.3, 2.2, 0.8), 0.6))
    return koerper(glanz(stoss, 260, 6), [(f * ort, d * wucht, s) for f, d, s in MAUER], 0.72)


def mauer_hieb(r, v):
    """Ein Brocken schlägt auf die Mauer ein: dumpfes Dröhnen aus dem Inneren, etwas Mörtel rieselt."""
    x = mische(0.88, (0, hieb(r, 0.88, (1.0, 1.09, 0.93, 1.16)[v], 1.0), 1.0), (0, schlag(proben(0.4), 130, 68, 0.02, 0.32, 0.001), 0.3), (0.12, geroell(r, 0.35, 22, (0.4, 0.7), 1.4, 1700), 0.12))
    return satt(x, 2.0) * verlauf(len(x), [(0, 1), (0.5, 0.9), (0.88, 0)])


def hieb_gross(r, v):
    """Derselbe Schlag vom Anführer: Die ganze Mauer dröhnt, Fugen knirschen, Brocken lösen sich."""
    x = mische(1.45, (0, hieb(r, 1.45, (0.84, 0.77, 0.9)[v], 1.5), 1.0), (0, trommel(r, 48 + 3 * v, 0.8), 0.34), (0.05, knarz(r, 0.5, [(0, 42), (0.5, 14)], 0.8), 0.22),
        (0.2, klumpen(r, 0.9, 9, (150, 340), 1.2), 0.3), (0.15, geroell(r, 0.8, 24, (0.8, 2.2), 1.5, 1500), 0.2))
    return satt(x, 2.2) * verlauf(len(x), [(0, 1), (0.8, 0.85), (1.45, 0)])


def wurf(r, v):
    """Der gespannte Stamm schnellt los und zittert nach, der Lehmklumpen reißt ab und flattert davon."""
    n = proben(0.75)
    t = np.arange(n) / RATE
    zittern = 0.5 + 0.5 * np.cos(2 * np.pi * np.cumsum(verlauf(n, [(0, 31 + 3 * v), (0.4, 21)])) / RATE)
    stamm = sum(band(rauschen(n, r), f * 0.95, f * 1.05, 1) * s for f, _, s in STAMM[1:5]) * zittern ** 2 * np.exp(-t / 0.11)
    luft = sum(band(rauschen(n, r), f * 0.8, f * 1.25, 1) * s for f, s in ((330, 1.0), (560, 0.8), (900, 0.4))) * verlauf(n, [(0, 0), (0.1, 1), (0.3, 0.5), (0.75, 0)])
    luft *= 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(verlauf(n, [(0, 13 + v), (0.75, 8)])) / RATE)
    x = mische(0.8, (0, ast(r, 255 + 22 * v, 0.5, 2.4), 1.0), (0, norm(stamm), 0.6), (0.004, bruch(r, 340, 0.04), 0.35), (0.02, schmatz(r, 0.09, 300, 800, 300), 0.42), (0.03, norm(luft), 0.5), (0, schlag(proben(0.3), 140, 75, 0.03, 0.22, 0.002), 0.5))
    return tief(satt(waldraum(x, r, 0.12), 1.5), 3600, 1)[:proben(0.85)]


def einschlag(r, v):
    """Der Lehmklumpen klatscht auf die Mauer: breiter nasser Schlag, die Mauer dröhnt, Batzen rutschen ab."""
    x = mische(1.25, (0, matsch(r, 0.38, 170, 2300), 1.0), (0, pock(r, 128 + 9 * v, 0.4, 1.0, 0.8), 0.9), (0, hieb(r, 1.0, 0.95 + 0.06 * v, 1.15), 0.8), (0, trommel(r, 54, 0.5), 0.35),
        (0.02, schmatz(r, 0.2 + 0.03 * v, 680, 210, 340), 0.5), (0.24, klumpen(r, 0.7, 7 + v, (120, 340), 1.2), 0.55))
    return tief(glanz(satt(waldraum(x, r, 0.18, 0.45), 1.8), 500, 4), 4000, 1)[:proben(1.35)]


def explosion(r, v):
    """Himmelssplitter platzt: runder Druck, eine glühende Welle geht auf, Glutkörner knistern und verlöschen im Moos."""
    n = proben(1.25)
    glut = sum(band(rauschen(n, r), f * 0.88, f * 1.14, 1) * s for f, s in ((220, 1.0), (330, 1.0), (440, 0.9), (660, 0.8), (990, 0.5)))
    glut *= verlauf(n, [(0, 0.2), (0.05, 1), (0.3, 0.5), (1.2, 0)]) * (0.55 + 0.45 * np.abs(wandern(n, 19, r)))
    koerner = np.zeros(n)
    for t in r.beta(1.1, 2.4, 34) * 1.05:
        korn(koerner, r, 0.04 + t, r.uniform(520, 1700), r.uniform(0.02, 0.045), r.uniform(0.2, 1.0) * (1 - 0.8 * t), 0.3)
    x = mische(1.3, (0, tief(knall(r, 0.7, 1.5 + 0.15 * v, 50 + 4 * v, 0.2), 2400), 0.8), (0, trommel(r, 66 + 4 * v, 0.6), 0.4), (0, norm(glut), 1.0), (0, norm(koerner), 0.3), (0.015, schmatz(r, 0.12, 300, 820, 340), 0.3),
        (0.3, klumpen(r, 0.6, 6, (150, 380)), 0.28))
    return tief(satt(waldraum(x, r, 0.24, 0.6, 1500), 1.7), 4000, 1)[:proben(1.45)]


def splitter_fall(r, v):
    """Erdkrümel und Steinchen rieseln ins Moos."""
    x = mische(0.85, (0, geroell(r, 0.6, 42 + 5 * v, (0.4, 0.7), 1.3, 1700), 0.8), (0.02, klumpen(r, 0.5, 6 + v, (260, 480), 1.2), 0.32))
    return tief(x, 2600, 1)


# --- Waffen ---

def bogen_spannen(r, v):
    """Der Bogen biegt sich: warmes Holz knarrt immer enger, Leder reibt, die Sehne spannt sich."""
    n = proben(1.0)
    holzig = knarz(r, 1.0, [(0, 13 + 2 * v), (0.5, 24), (1.0, 44 + 5 * v)], 1.4, [(f * 1.35, d * 0.8, s) for f, d, s in STAMM]) * verlauf(n, [(0, 0.3), (0.15, 0.7), (0.6, 0.6), (0.9, 1.0), (1.0, 0.0)])
    leder = band(rauschen(n, r), 380, 1700, 1) * (0.3 + np.abs(wandern(n, 32, r))) * verlauf(n, [(0, 0), (0.04, 1), (0.22, 0.25), (0.8, 0.35), (1, 0)])
    sehne = saite(98, 1.0, r, 0.9, 0.3, 0.4, 900) * verlauf(n, [(0, 0), (0.7, 0.1), (0.95, 0.4), (1, 0)])
    return mische(1.0, (0, holzig, 0.8), (0, norm(leder), 0.3), (0, sehne, 0.2))


def bogen_schuss(r, v):
    """Loslassen: Die Sehne schlägt satt ins Leder, die hölzernen Arme federn hörbar nach, der Pfeil zieht davon."""
    f = (92, 97, 88, 102)[v]
    n = proben(0.75)
    federn = 1 + verlauf(n, [(0, 0.45), (0.12, 0.35), (0.45, 0)]) * np.cos(2 * np.pi * np.cumsum(verlauf(n, [(0, 25 + v), (0.5, 15)]) * (1 + 0.12 * wandern(n, 6, r))) / RATE)
    sehne = norm(saite(f, 0.75, r, 1.7, 0.12, 0.42, 900)) * federn * verlauf(n, [(0, 1), (0.08, 0.9), (0.4, 0.5), (0.75, 0)])
    arme = ast(r, 270 + 14 * v, 0.75, 3.2) * federn
    pfeil = band(rauschen(n, r), 500, 1500, 1) * verlauf(n, [(0, 0), (0.025, 1), (0.12, 0.4), (0.35, 0)])
    leder = band(rauschen(n, r), 450, 2300, 1) * abfall(n, 0.035, 0.0004)
    x = mische(0.75, (0, sehne, 1.2), (0, schlag(n, 330 + 15 * v, 125, 0.010, 0.13, 0.0006), 0.4), (0, arme, 0.85), (0, norm(leder), 0.3), (0.004, norm(pfeil), 0.18))
    return tief(satt(waldraum(x, r, 0.12), 1.7), 2600, 1)[:proben(0.75)]


def pistole_schuss(r, v):
    """Handgemachte Donnerbüchse: dicker Pulverschlag, der hohle Lauf brummt nach, Rauch pufft heraus, der Holzschaft schluckt den Rückstoß."""
    n = proben(0.4)
    lauf = [(f * (1, 1.06, 0.95, 1.11)[v], d, s) for f, d, s in ((224, 0.18, 1.0), (405, 0.15, 1.0), (640, 0.11, 0.9), (890, 0.08, 0.7), (1310, 0.05, 0.4))]
    rauch = band(rauschen(n, r), 260, 1300, 1) * verlauf(n, [(0, 0), (0.03, 1), (0.12, 0.45), (0.4, 0)])
    x = koerper(mische(0.6, (0, tief(knall(r, 0.42, 0.9, 74 + 4 * v, 0.6), 4500), 1.0)), lauf, 0.6)
    x += mische(0.6, (0.01, norm(rauch), 0.3), (0.03, ast(r, 330, 0.2, 0.8), 0.25), (0.05, tief(metall(r, 820 + 50 * v, 0.12, 0.05, 4), 2200), 0.1))
    return tief(satt(draussen(x, r, 0.3, 0.7, 1500), 1.6), 4600, 1)[:proben(0.95)]


def pistole_laden(r, v):
    """Lauf auf, Ladung hinein, Lauf zu, Hahn spannen: Holz und Leder vorn, das Eisen nur als dunkler Klack. Die Zeiten gehören zur Animation."""
    n = proben(0.16)
    reiben = norm(band(rauschen(n, r), 420, 1900, 1) * (0.3 + np.abs(wandern(n, 60, r))) * verlauf(n, [(0, 0), (0.05, 1), (0.16, 0)]))
    eisen = lambda f, d: tief(metall(r, f, d, d * 0.45, 4), 2400)
    x = mische(1.2,
        (0.02, eisen(760, 0.12), 0.35), (0.03, ast(r, 380, 0.15), 0.5), (0.10, reiben, 0.25),
        (0.46, reiben[::-1], 0.28), (0.60, ast(r, 270, 0.25, 1.2), 0.85), (0.605, eisen(610, 0.2), 0.35), (0.602, pock(r, 210, 0.15, 1.4, 0.5), 0.4),
        (0.86, reiben, 0.3), (0.93, eisen(820, 0.1), 0.3), (1.02, eisen(690, 0.17), 0.45), (1.022, ast(r, 320, 0.17, 1.1), 0.8))
    return satt(x, 1.3)


def pistole_leer(r, v):
    """Der Hahn fällt auf nichts: kleiner, trockener Holzklick."""
    return tief(mische(0.16, (0, ast(r, 450, 0.12, 0.6), 0.8), (0, metall(r, 880, 0.08, 0.03, 4), 0.35), (0.05, ast(r, 560, 0.1, 0.5), 0.25)), 2600, 1)


def turm_schuss(r, v):
    """Schützenturm: kleiner, schneller Bogen, leichter und kürzer als der eigene."""
    f = (165, 175, 156, 185)[v]
    n = proben(0.28)
    sehne = saite(f, 0.28, r, 0.2, 0.4, 0.4, 2000) * np.linspace(1, 0, n)
    pfeil = band(rauschen(n, r), 600, 1700, 1) * verlauf(n, [(0, 0), (0.02, 1), (0.2, 0)])
    return tief(satt(mische(0.3, (0, norm(sehne), 0.5), (0, schlag(n, 420, 190, 0.008, 0.08, 0.0006), 0.45), (0, ast(r, 400 + 22 * v, 0.22, 0.9), 0.7), (0.004, norm(pfeil), 0.22)), 1.3), 3600, 1)


# --- Eigener Körper ---

def getroffen(r, v):
    """Du wirst getroffen: dumpfer Stoß in Leder und Bauch, der Brustkorb brummt kurz nach."""
    n = proben(0.5)
    brust = koerper(mische(0.5, (0, schlag(n, 190, 72, 0.03, 0.24, 0.001), 0.6), (0, matsch(r, 0.16, 220, 1500), 1.0)), [(118, 0.26, 0.5), (187, 0.26, 0.8), (292, 0.24, 1.0), (455, 0.18, 0.9), (680, 0.1, 0.6)], 0.5)
    x = mische(0.55, (0, brust, 1.0), (0, pock(r, 240 - 25 * v, 0.3, 1.5, 0.9), 0.8), (0.05 + 0.02 * v, matsch(r, 0.14, 220, 1100), 0.25))
    return tief(satt(glanz(x, 400, 4), 2.6), 2800, 1)


def benommen(r, v):
    """Umgehauen: dumpfer Schlag, dann Rauschen und Gluckern wie unter Wasser, das langsam klar wird."""
    dauer = 2.1
    n = proben(dauer)
    wasser = np.zeros(n)
    kette(wasser, r, 0.14, 1.1, [(0, 260), (0.4, 190), (1, 330)], [(0, 26), (1, 11)], 0.9, 0.35, 0.7, 1.8)
    kette(wasser, r, 0.75, 1.75, [(0, 430), (0.5, 620), (1, 380)], [(0, 12), (1, 6)], 0.55, 0.3, 0.6, 1.3)
    rausch = band(rauschen(n, r), 130, 2600, 1) * np.clip(0.6 + 0.2 * wandern(n, 3.5, r), 0.35, 1) * verlauf(n, [(0, 0), (0.12, 1), (1.0, 0.7), (2.1, 0)])
    x = norm(wasser) * 0.75 + norm(rausch) * 0.75
    # das Ohr taucht auf: von ganz dumpf zu offen überblenden
    klar = verlauf(n, [(0, 0), (0.4, 0), (1.7, 1), (2.1, 1)])
    x = tief(x, 330, 1) * 1.5 * (1 - klar) + tief(x, 2400, 1) * klar
    x *= verlauf(n, [(0, 1), (1.4, 0.7), (2.1, 0)])
    stoss = mische(0.7, (0, schlag(proben(0.6), 160, 52, 0.05, 0.4, 0.001), 0.6), (0, pock(r, 165, 0.4, 1.8, 0.9), 1.0), (0, tief(stein(r, 2.5, 0.3, 0.4), 1200), 0.3))
    return satt(mische(dauer, (0, satt(stoss, 1.6), 0.8), (0, norm(x), 0.85)), 1.4)
