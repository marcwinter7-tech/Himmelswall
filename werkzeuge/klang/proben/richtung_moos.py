"""Moosgrund: Der feuchte Waldboden lebt. Blasen im Moor, nasser Lehm, gebogene Wurzeln, Tropfen im hohlen Stamm.
Alles entsteht aus sehr vielen kleinen, kurz klingenden Hohlräumen. Gedämpfte Anschläge, kurzer, dichter Ausklang."""
from bausteine import *
from instrumente import FELL, floete, hoerner, streicher
from stoffe import geroell, stein

STAMM = [(148, 0.11, 0.8), (236, 0.10, 1.0), (395, 0.075, 0.9), (610, 0.05, 0.7), (930, 0.035, 0.5), (1420, 0.022, 0.3)]  # hohle, nasse Wurzel


# --- Grundklänge ---

def korn(aus, r, t, f, t60, st, steig=0.0, an=0.0015):
    """Ein kleiner Hohlraum klingt kurz auf (addiert in aus). steig: Blasen werden beim Aufsteigen enger und damit höher."""
    i = proben(t) if t > 0 else 0
    n = min(proben(t60 * 0.9), len(aus) - i)
    if n < 20:
        return
    u = np.arange(n) / RATE
    ph = 2 * np.pi * f * (u + steig * u * u / (2 * t60)) + r.uniform(0, 0.5)
    aus[i:i + n] += st * np.sin(ph) * np.exp(-6.91 * u / t60) * np.clip(u / an, 0, 1) * np.clip((n - np.arange(n)) / 60, 0, 1)


def blase(aus, r, t, f, st, steig=0.5, lang=1.0):
    """Eine Blase im Moor: Hohlraum, schiefer zweiter Teilton und die Haut, die mit einem nassen Tupfer reißt."""
    t60 = lang * r.uniform(0.8, 1.2) * 0.075 * (500 / f) ** 0.5
    korn(aus, r, t, f, t60, st, steig)
    korn(aus, r, t, f * r.uniform(1.55, 1.9), t60 * 0.55, st * r.uniform(0.2, 0.45), steig * 0.7)
    haut = band(rauschen(500, r), 900, min(5200, 2400 + f * 2), 1) * abfall(500, 0.012, 0.0005)
    i = proben(t) if t > 0 else 0
    m = min(500, len(aus) - i)
    if m > 0:
        aus[i:i + m] += norm(haut)[:m] * st * 0.42 * min(1.0, f / 420)


def kette(aus, r, ab, bis, bogen, rate, st=1.0, streu=0.07, steig=0.5, lang=1.0):
    """Blasenkette: bogen [(Anteil 0..1, Hertz)] ist der Tonbogen, rate [(Anteil, Blasen je Sekunde)] das Tempo."""
    b, q = np.array(bogen, float), np.array(rate, float)
    t = ab
    while t < bis:
        a = (t - ab) / (bis - ab)
        f = np.exp(np.interp(a, b[:, 0], np.log(b[:, 1])))
        blase(aus, r, t, f * np.exp(streu * r.standard_normal()), st * r.uniform(0.55, 1.0) * (0.45 + 0.55 * np.sin(np.pi * min(1, a * 0.8 + 0.2))), steig * r.uniform(0.5, 1.4), lang)
        t += r.uniform(0.65, 1.35) / np.interp(a, q[:, 0], q[:, 1])


def koerper(x, moden, anteil=0.6):
    """Schickt den Klang durch einen gedämpften Hohlraum."""
    n = proben(max(m[1] for m in moden))
    k = schwinger(n, *zip(*moden), 0.001)
    nass = signal.fftconvolve(x, k / np.sqrt(np.sum(k ** 2)))[:len(x)]
    return norm(x) * (1 - anteil) + norm(nass) * anteil


def kehle(r, sekunden, takt, resonanzen, unruhe=0.16):
    """Ruckelndes Reiben aus einzelnen Stößen, die Hohlräume anregen. resonanzen: [([(s, Hertz)], t60, Stärke)]."""
    n = proben(sekunden)
    aus = np.zeros(n + proben(0.3))
    f = verlauf(n, takt)
    bahnen = [(verlauf(n, h), d, s) for h, d, s in resonanzen]
    t = 0.0
    while t < sekunden:
        i = min(n - 1, proben(t))
        st = r.uniform(0.35, 1.0)
        for h, d, s in bahnen:
            korn(aus, r, t, h[i] * np.exp(0.045 * r.standard_normal()), d * r.uniform(0.7, 1.2), s * st * r.uniform(0.6, 1.0), 0.0, 0.0012)
        t += np.exp(unruhe * r.standard_normal()) / f[i]
    return norm(aus[:n])


def schmatz(r, sekunden, von=260, bis=700, dichte=170):
    """Nasser Lehm löst sich: dichtes Knistern winziger Blasen, das enger wird und mit einem Plopp abreißt."""
    n = proben(sekunden + 0.08)
    aus = np.zeros(n)
    for t in np.sort(sekunden * r.uniform(0, 1, int(dichte * sekunden)) ** 0.8):
        a = t / sekunden
        korn(aus, r, t, von * (bis / von) ** a * np.exp(0.33 * r.standard_normal()), r.uniform(0.012, 0.035), r.uniform(0.2, 1) * (0.25 + 0.75 * a), 0.4, 0.0008)
    nass = band(rauschen(n, r), min(von, bis) * 0.8, max(von, bis) * 1.7, 1) * (0.4 + np.abs(wandern(n, 28, r))) * verlauf(n, [(0, 0), (sekunden * 0.7, 1), (sekunden, 0.5), (sekunden + 0.03, 0)])
    aus = norm(aus) + norm(nass) * 0.45
    blase(aus, r, sekunden, bis * 0.75, 1.0, 1.1, 1.3)
    return norm(aus)


def pock(r, f=230.0, sekunden=0.3, weich=1.0, nass=0.5):
    """Dumpfer Schlag in Moos auf Lehm: kurzer Bauch, ein paar dicke Hohlräume und ein Klatsch, der sofort dunkel wird."""
    n = proben(sekunden)
    x = schlag(n, f * 1.15, f * 0.72, 0.009, 0.13, 0.0008) * 0.55
    x += schwinger(n, f * np.array([1.0, 1.42, 1.93, 2.71, 3.6, 5.1]) * r.uniform(0.94, 1.06, 6), [0.11, 0.09, 0.07, 0.05, 0.035, 0.02], [0.7, 0.55, 0.5, 0.4, 0.3, 0.25], 0.0008 * weich, r) * 0.65
    klatsch = band(rauschen(n, r), 500, 4400 / weich, 1) * abfall(n, 0.03, 0.0004) * 1.3 + band(rauschen(n, r), f * 0.9, 1300, 1) * abfall(n, 0.10, 0.003) * (0.6 + np.abs(wandern(n, 60, r)))
    return norm(norm(x) + norm(klatsch) * nass * 1.15)


def klumpen(r, sekunden, anzahl, f=(110, 300), abfallend=1.5):
    """Erdklumpen plumpsen herunter, jeder mit eigenem Gewicht, die kleineren zuletzt."""
    teile = []
    for t in np.sort(r.beta(1.0, abfallend, anzahl)) * sekunden:
        a = t / sekunden
        g = r.uniform(0, 1)
        teile.append((t, pock(r, f[1] * (f[0] / f[1]) ** g, 0.22, 1.8, 0.8), (0.35 + 0.65 * g) * (1 - 0.6 * a)))
    return mische(sekunden + 0.25, *teile)


def waldraum(x, r, anteil=0.2, sekunden=0.3, hell=1300.0):
    """Waldboden schluckt Hall: kurz, dicht und dunkel."""
    return draussen(x, r, anteil, sekunden, hell)


def trommel(r, freq, t60=0.7, v=1.0):
    """Große, weiche Trommel mit Moosschlägel: kaum Anschlag, viel Fell."""
    n = proben(t60 * 1.3 + 0.1)
    x = schwinger(n, freq * FELL * r.uniform(0.985, 1.015), t60 / (1 + 0.5 * np.arange(9)), [1, 0.8, 0.65, 0.5, 0.4, 0.3, 0.2, 0.15, 0.1], 0.004, r)
    x += schlag(n, freq * 1.6, freq, 0.025, t60 * 0.7, 0.003) * 0.7 + norm(band(rauschen(n, r), 180, 1500, 1)) * abfall(n, 0.08, 0.002) * 0.55
    return raender(satt(x, 1.4), 0.001, 0.08) * v


def knarz(r, sekunden, takt, spannung=1.3, st=STAMM):
    """Nasser, hohler Stamm wird gebogen: Ruck um Ruck, mit wachsender Spannung wandern seine Hohlräume nach oben."""
    x = kehle(r, sekunden, takt, [([(0, f), (sekunden, f * spannung)], d * 0.8, s) for f, d, s in st], 0.28)
    n = len(x)
    faser = band(rauschen(n, r), 800, 3600, 1) * np.clip(tief(np.abs(x), 90), 0, None) ** 1.5
    return norm(x + norm(faser) * 0.38)


def erdglocke(r, freq, sekunden, t60=3.2, hell=0.5):
    """Dunkle Glocke mit großer Terz, Klöppel mit Leder: starker Unterton, wenig Obertöne, jeder schwebt für sich."""
    n = proben(sekunden)
    t = np.arange(n) / RATE
    x = np.zeros(n)
    for v, d, s in [(0.5, 1.0, 0.65), (0.5035, 0.8, 0.13), (1.0, 0.9, 0.9), (1.0035, 0.8, 0.22), (1.253, 0.8, 0.5), (1.498, 0.65, 0.4), (2.003, 0.6, 0.75), (2.009, 0.5, 0.3), (2.52, 0.4, 0.5 * hell),
            (3.01, 0.34, 0.8 * hell), (3.36, 0.25, 0.4 * hell), (4.17, 0.18, 0.7 * hell), (5.4, 0.1, 0.5 * hell), (6.8, 0.05, 0.4 * hell)]:
        f = freq * v * r.uniform(0.998, 1.002)
        schweb = 1 + 0.16 * np.sin(2 * np.pi * r.uniform(0.5, 1.6) * t + r.uniform(0, 6))
        x += s * gleiten(f * (1 + 0.0006 * wandern(n, 3, r)), r.uniform(0, 6)) * np.exp(-6.91 * t / (t60 * d)) * schweb * np.clip(t / (0.004 + 0.003 / v), 0, 1)
    leder = pock(r, freq * 0.8, 0.2, 1.6, 0.9)
    return mische(sekunden, (0, norm(x), 0.9), (0, leder, 0.34))


# --- Moosläufer ---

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


# --- Die Großen ---

def panzer_laut(r, v):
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


def werfer_aus(r, v):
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


# --- Treffer und Tod ---

def treffer(r, v):
    """Pfeil fährt ins Moos: sattes Pock, nasser Matsch, ein Hauch Stein darunter, ein, zwei Blasen."""
    f = (235, 262, 212, 285)[v]
    x = mische(0.4, (0, pock(r, f, 0.28, 1.0, 0.6), 0.95), (0.001, tief(stein(r, 0.9 + 0.2 * v, 0.12, 0.6), 4000), 0.3), (0.012, schmatz(r, 0.055 + 0.01 * v, 330, 760, 420), 0.32))
    blase(x, r, 0.115 + 0.012 * v, (430, 350, 520, 390)[v], (0.17, 0.10, 0.06, 0.15)[v], 0.7)
    if v % 2:
        blase(x, r, 0.17 + 0.02 * v, 610 - 60 * v, 0.12, 0.7)
    return glanz(satt(x, 1.5), 1000, 3)


def treffer_schwach(r, v):
    """Glut im Moos platzt auf: derselbe Matsch, dazu drei satte Tropfen in der hohlen Wurzel, die nach oben klingen."""
    toene = ((587.3, 880.0, 1174.7), (659.3, 987.8, 1318.5))[v]
    x = mische(0.78, (0, pock(r, 190, 0.3, 1.0, 0.7), 0.75))
    ton = np.zeros(len(x))
    for i, f in enumerate(toene):
        t = 0.004 + (0.072, 0.066)[v] * i
        m = len(x) - proben(t)
        u = np.arange(m) / RATE
        schwapp = 1 + 0.011 * wandern(m, 7, r) * np.clip(u / 0.05, 0, 1)  # Wasser schwappt in der Wurzel und verbiegt den Ton
        for teil, d, st in ((0.5, 0.30, 0.45), (1.0, 0.46, 1.0), (1.013, 0.38, 0.6), (1.52, 0.20, 0.3), (2.09, 0.16, 0.28), (2.76, 0.11, 0.3), (3.9, 0.05, 0.2)):
            ton[proben(t):] += st * (0.75, 0.75, 0.85)[i] * gleiten(f * teil * schwapp, r.uniform(0, 6)) * abfall(m, d, 0.002) * (1 + 0.3 * wandern(m, 14, r))
        blase(ton, r, t, f * 0.8, 0.8, 0.45, 1.0)
    glut = band(rauschen(len(x), r), 900, 2600, 1) * verlauf(len(x), [(0, 0), (0.02, 1), (0.2, 0.35), (0.6, 0)]) * (0.4 + np.abs(wandern(len(x), 40, r)))
    x += norm(koerper(ton, [(f * 1.9, d, s) for f, d, s in STAMM], 0.22)) * 0.85 + norm(glut) * 0.14
    return satt(waldraum(x, r, 0.16, 0.35, 2200), 1.4)[:proben(0.8)]


def tot(r, v):
    """Feuchtes Aufplatzen: Haut reißt, Druck entweicht, Blasen quellen nach, dann plumpsen die Erdklumpen."""
    dauer = (1.1, 1.0, 1.2)[v]
    n = proben(0.5)
    platz = schlag(n, 170 - 12 * v, 66, 0.022, 0.3, 0.001) * 0.8 + norm(band(rauschen(n, r), 300, 3800, 1) * abfall(n, 0.10, 0.0005)) * 0.75 + norm(band(rauschen(n, r), 180, 700, 1) * abfall(n, 0.32, 0.004)) * 0.5
    x = mische(dauer, (0, pock(r, 150 + 12 * v, 0.4, 1.0, 0.6), 0.8), (0, platz, 0.75), (0.005, schmatz(r, 0.13 + 0.03 * v, 620, 240, 380), 0.55),
        (0, tief(stein(r, 2.2, 0.3, 0.8), 2200), 0.28))
    kette(x, r, 0.07, 0.42, ([(0, 260), (1, 640)], [(0, 420), (1, 230)], [(0, 240), (0.4, 520), (1, 300)])[v], [(0, 42), (1, 16)], 0.34, 0.2, 0.8, 1.2)
    x += mische(dauer, (0.2, klumpen(r, dauer - 0.45, 9 + v, (120, 330), 1.1), 0.72))
    return glanz(satt(waldraum(x, r, 0.16), 1.6), 700, 4)[:proben(1.3)]


# --- Glocke ---

def glocke(r, v):
    """Dunkel und voll, Leder am Klöppel. Mal einmal, mal zweimal, mal mit weichem Nachschlag angeschlagen."""
    f = 293.66 * (1.0, 0.9975, 1.0025)[v]
    x = mische(3.6, (0, erdglocke(r, f, 3.6, 4.8, (0.5, 0.42, 0.58)[v]), 0.9))
    if v:
        x += mische(3.6, ((0.42, 0.27)[v - 1], erdglocke(r, f, 3.1, 4.2, 0.35), (0.6, 0.38)[v - 1]))
    return waldraum(x, r, 0.2, 0.6, 1400)[:proben(3.9)]


# --- Hochbau ---

def bau_ruck(r, v):
    """Die Krone löst sich: tiefer Ruck, Wurzeln reißen aus dem Lehm, der Boden saugt nach."""
    x = mische(1.5, (0, trommel(r, 49, 0.9), 0.9), (0, pock(r, 120, 0.4, 1.4, 0.8), 0.6), (0.03, knarz(r, 0.95, [(0, 46), (0.95, 9)], 0.8), 0.55),
        (0.12, schmatz(r, 0.55, 170, 520, 170), 0.5), (0.3, klumpen(r, 0.9, 12, (85, 240)), 0.5))
    for t in (0.0, 0.11, 0.17, 0.34, 0.52):
        x += mische(1.5, (t, tief(stein(r, 2.4, 0.25, 0.6), 1800), 0.3))
    return glanz(satt(waldraum(x, r, 0.2, 0.5, 900), 1.9), 350, 4)[:proben(1.6)]


# Grundton unter jedem Schlag (MIDI), passend zu den Harmonien der Musik: der Bass steigt mit der Mauer
SCHLAGTON = [38, 38, 40, 40, 41, 41, 43, 43, 45, 45, 45, 45, 47, 47, 47, 47, 48, 48, 48]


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
