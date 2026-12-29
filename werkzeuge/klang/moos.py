"""Moosgrund, die Klangrichtung des Spiels: Der feuchte Waldboden lebt. Blasen im Moor, nasser Lehm, gebogene Wurzeln, Tropfen im hohlen Stamm.
Hier stehen die Grundklänge. Alles entsteht aus sehr vielen kleinen, kurz klingenden Hohlräumen, mit gedämpftem Anschlag und kurzem, dichtem Ausklang."""
from bausteine import *
from instrumente import FELL
from stoffe import geroell, stein

STAMM = [(148, 0.11, 0.8), (236, 0.10, 1.0), (395, 0.075, 0.9), (610, 0.05, 0.7), (930, 0.035, 0.5), (1420, 0.022, 0.3)]  # hohle, nasse Wurzel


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
