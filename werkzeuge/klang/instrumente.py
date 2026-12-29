"""Die Kapelle: Flöte, Laute, Bass, Streicher, Horn, Chor und Trommeln.
Einstimmige Instrumente bekommen eine ganze Linie auf einmal, damit Bindungen und Atem zusammenhängen.
Eine Note ist (Beginn in Schlägen, Dauer in Schlägen, Tonhöhe als MIDI-Zahl, Stärke 0 bis 1)."""
from functools import lru_cache

import numpy as np

from bausteine import *


def hertz(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def _saege(f, r):
    """Sägezahn mit geglätteter Kante (kein Rauheitsflirren in den Höhen)."""
    dt = f / RATE
    p = (np.cumsum(dt) + r.uniform(0, 1)) % 1.0
    y = 2 * p - 1
    a = p < dt
    u = p[a] / dt[a]
    y[a] -= u + u - u * u - 1
    b = p > 1 - dt
    u = (p[b] - 1) / dt[b]
    y[b] -= u * u + u + u + 1
    return y


def _linie(noten, schlag_s, n, r, an, ab, gleiten_s, ansatz_cent, atem=0.0):
    """Tonhöhenkurve (als MIDI), Hüllkurve und Ansatzstellen einer gebundenen Linie."""
    hoehe = np.full(n, float(noten[0][2]))
    laut = np.zeros(n)
    beginne = []
    ende_vorher = -9.0
    vorher = None
    for i, (b, d, m, v) in enumerate(noten):
        neu = b - ende_vorher > 0.02
        t0 = b * schlag_s + r.normal(0, 0.005)
        t1 = (b + d) * schlag_s
        folgt = i + 1 < len(noten) and noten[i + 1][0] - (b + d) < 0.02
        i0 = max(0, proben(t0))
        i1 = min(n, proben(t1 + (0.0 if folgt else ab * 2.5)))
        if i1 - i0 < 8:
            continue
        t = np.arange(i1 - i0) / RATE
        # Tonhöhe: beim neuen Ansatz von unten, bei Bindungen vom letzten Ton herübergleiten
        if neu or vorher is None:
            hoehe[i0:] = m
            hoehe[i0:i1] -= ansatz_cent / 100 * np.exp(-t / 0.028)
        else:
            hoehe[i0:] = m
            hoehe[i0:i1] += (vorher - m) * np.exp(-(t / gleiten_s) ** 1.6)
        dauer = max(t1 - t0, 0.05)
        bogen = v * (0.86 + 0.14 * np.sin(np.pi * np.clip(t / dauer, 0, 1)) - 0.12 * np.clip(t / dauer - 0.6, 0, 1))
        if neu:
            h = bogen * (1 - np.exp(-t / an))
        else:
            h = bogen * (1 - 0.35 * np.exp(-((t - 0.008) / 0.016) ** 2))
            m0 = min(proben(0.03), len(t))
            h[:m0] = laut[i0 - 1] * (1 - np.linspace(0, 1, m0)) + h[:m0] * np.linspace(0, 1, m0) if i0 > 0 else h[:m0]
        if not folgt:
            stelle = max(0.0, t1 - t0 - atem)
            h *= np.where(t > stelle, np.exp(-(np.maximum(t - stelle, 0)) / (ab / 2.2)), 1.0)
        laut[i0:i1] = h
        beginne.append((i0, v, neu, dauer))
        ende_vorher = b + d
        vorher = m
    return hoehe, laut, beginne


def _vibrato(n, beginne, r, tempo, ab_s):
    """Bebung, die auf langen Tönen erst nach einer Weile einsetzt."""
    tiefe = np.zeros(n)
    for i0, _, _, dauer in beginne:
        m = min(n - i0, proben(dauer))
        t = np.arange(m) / RATE
        tiefe[i0:i0 + m] = np.clip((t - ab_s) / 0.45, 0, 1) if dauer > ab_s + 0.1 else 0.0
    tiefe = tief(tiefe, 6, 1)
    return gleiten(tempo * (1 + 0.06 * wandern(n, 1.5, r))) * tiefe * (1 + 0.15 * wandern(n, 2, r))


def floete(noten, schlag_s, laenge_s, r, hauch=1.0, tempo=5.0, weich=0.0):
    """Holzflöte: wenige Obertöne, Hauch rund um den Ton, spuckender Ansatz, Bebung in Tonhöhe und Lautstärke."""
    n = proben(laenge_s)
    hoehe, laut, beginne = _linie(noten, schlag_s, n, r, 0.028 + 0.02 * weich, 0.10, 0.016, 45, 0.03)
    vib = _vibrato(n, beginne, r, tempo, 0.28)
    f = hertz(hoehe + 0.13 * vib + 0.03 * wandern(n, 4, r))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    a = laut * (1 + 0.13 * vib) * (1 + 0.03 * wandern(n, 9, r))
    x = np.zeros(n)
    for k, st in enumerate((1.0, 0.42, 0.26, 0.085, 0.06, 0.028, 0.015), 1):
        hell = np.clip(a, 0, 1.2) ** (1 + (0.55 + 0.35 * weich) * (k - 1))
        # über 4,5 kHz verliert das Holz die Obertöne
        x += np.sin(k * phase + 0.4 * k) * hell * st / (1 + (f * k / 4500.0) ** 2)
    luft = band(rauschen(n, r), 900, 7500, 1)
    nah = sum(tief(rauschen(n, r), 140) * np.sin(k * phase) * s for k, s in ((1, 9.0), (2, 6.0), (3, 3.0)))
    ansatz = np.zeros(n)
    for i0, v, neu, _ in beginne:
        m = min(n - i0, proben(0.09))
        ansatz[i0:i0 + m] += v * (1.0 if neu else 0.3) * np.exp(-np.arange(m) / RATE / 0.016) * np.clip(np.arange(m) / RATE / 0.003, 0, 1)
    x += luft * (0.035 * a + 0.16 * ansatz) * hauch + nah * a * 0.055 * hauch
    x += band(rauschen(n, r), 500, 1500, 1) * ansatz * 0.22 * hauch
    return glocke_eq(x, 1100, 0.8, 2.0)


@lru_cache(maxsize=512)
def _lautenton(midi, staerke, wahl):
    r = zufall([midi, staerke, wahl, 5])
    f = hertz(midi)
    t60 = 3.6 * (220.0 / f) ** 0.45
    s = min(t60 * 0.75, 3.2)
    v = staerke / 4
    hz = 1500 + 3600 * v
    x = saite(f * 2 ** (-0.8 / 1200), s, r, t60, 0.50 + 0.14 * v, 0.17, hz)
    x += 0.75 * saite(f * 2 ** (1.7 / 1200), s, r, t60 * 0.9, 0.48 + 0.14 * v, 0.2, hz)
    n = len(x)
    finger = band(rauschen(n, r), 900, 4200) * abfall(n, 0.014, 0.001)
    x = x + norm(finger) * 0.10 * np.max(np.abs(x))
    return raender(x, 0.0008, 0.3)


def _korpus(r, moden, dauer=0.16):
    n = proben(dauer)
    k = schwinger(n, [m[0] for m in moden], [m[1] for m in moden], [m[2] for m in moden], 0.0008, r)
    return k / np.sqrt(np.sum(k ** 2))


LAUTENBAUCH = [(112, 0.16, 1.0), (176, 0.12, 0.8), (228, 0.11, 0.9), (305, 0.09, 0.7), (412, 0.08, 0.7), (538, 0.06, 0.6), (715, 0.05, 0.55),
    (960, 0.04, 0.45), (1280, 0.03, 0.4), (1740, 0.025, 0.35), (2300, 0.02, 0.3), (3100, 0.015, 0.2)]


def laute(noten, schlag_s, laenge_s, r, wackeln=0.007):
    """Laute mit Doppelsaiten: jede Note eine echte Saitenrechnung, dahinter ein Holzkorpus."""
    n = proben(laenge_s)
    x = np.zeros(n + proben(4))
    for b, d, m, v in noten:
        i = max(0, proben(b * schlag_s + r.normal(0, wackeln)))
        ton = _lautenton(int(m), int(np.clip(round(v * 4), 1, 4)), int(r.integers(3)))
        klingt = min(len(ton), proben(d * schlag_s + 0.12))
        x[i:i + klingt] += raender(ton[:klingt], 0.0005, 0.10) * v * r.uniform(0.9, 1.08)
    x = x[:n]
    bauch = falten(x, _korpus(zufall(77), LAUTENBAUCH))[:n]
    return x * 0.75 + bauch * 0.55


def bass(noten, schlag_s, laenge_s, r, kurz=1.0):
    """Gezupfter Kontrabass: dunkle Saite, viel Holz, runder Grundton."""
    n = proben(laenge_s)
    x = np.zeros(n + proben(3))
    for b, d, m, v in noten:
        f = hertz(m)
        s = min(d * schlag_s * kurz + 0.08, 2.2)
        i = max(0, proben(b * schlag_s + r.normal(0, 0.005)))
        ton = saite(f, s, r, 1.9, 0.38, 0.22, 700 + 900 * v)
        t = np.arange(len(ton)) / RATE
        ton = ton + 0.55 * np.sin(2 * np.pi * f * t) * np.exp(-t / 0.42) * np.clip(t / 0.006, 0, 1)
        ton += norm(band(rauschen(len(ton), r), 300, 1600)) * abfall(len(ton), 0.02, 0.001) * 0.10
        x[i:i + len(ton)] += raender(ton, 0.001, 0.07) * v
    x = x[:n]
    bauch = falten(x, _korpus(zufall(78), [(62, 0.2, 0.7), (105, 0.16, 1.0), (170, 0.12, 0.8), (260, 0.09, 0.6), (420, 0.06, 0.5), (700, 0.04, 0.4)]))[:n]
    return tief(x * 0.8 + bauch * 0.45, 3500, 1)


def streicher(noten, schlag_s, laenge_s, r, an=0.35, ab=0.45, hell=2600.0, spieler=5, rau=1.0):
    """Streichergruppe in Stereo: mehrere leicht verstimmte Spieler, jeder mit eigener Bebung und Bogenrauschen."""
    n = proben(laenge_s)
    aus = np.zeros((n, 2))
    for b, d, m, v in noten:
        i = max(0, proben(b * schlag_s))
        dauer = d * schlag_s
        k = min(proben(dauer + ab * 2.2), n - i)
        if k < 50:
            continue
        t = np.arange(k) / RATE
        h = (1 - np.exp(-t / (an / 2.2))) * np.where(t > dauer, np.exp(-np.maximum(t - dauer, 0) / (ab / 2.2)), 1.0) * raender(np.ones(k), 0.002, 0.02)
        h *= v * (0.88 + 0.12 * np.sin(np.pi * np.clip(t / dauer, 0, 1)))
        for j in range(spieler):
            versatz = r.normal(0, 5.0)
            beben = np.sin(2 * np.pi * r.uniform(4.7, 6.1) * t + r.uniform(0, 6)) * np.clip((t - 0.2) / 0.5, 0, 1) * r.uniform(5, 11)
            f = hertz(m) * 2 ** ((versatz + beben + 3 * wandern(k, 3, r)) / 1200)
            x = _saege(f, r) + rauschen(k, r) * 0.05 * rau
            seite = 0.5 + 0.42 * (2 * j / max(1, spieler - 1) - 1)
            aus[i:i + k, 0] += x * h * np.cos(seite * np.pi / 2) / spieler
            aus[i:i + k, 1] += x * h * np.sin(seite * np.pi / 2) / spieler
    aus = tief(aus, hell, 1)
    aus = tief(aus, hell * 2.0, 2)
    for f, q, g in ((290, 1.2, 3.5), (480, 1.5, 2.5), (1150, 1.4, 2.0), (2600, 1.0, -2.5)):
        aus = glocke_eq(aus, f, q, g)
    return hoch(aus, 70)


def hoerner(noten, schlag_s, laenge_s, r, kraft=1.0):
    """Hörner: weicher Ansatz, bei mehr Kraft mehr Glanz."""
    n = proben(laenge_s)
    x = np.zeros(n)
    for stimme in range(2):
        hoehe, laut, beginne = _linie(noten, schlag_s, n, r, 0.05, 0.16, 0.03, 60)
        f = hertz(hoehe + 0.06 * _vibrato(n, beginne, r, 4.8, 0.5) + 0.03 * (stimme - 0.5))
        phase = 2 * np.pi * np.cumsum(f) / RATE
        a = np.clip(laut * kraft, 0, 1.3)
        for k in range(1, 15):
            x += np.sin(k * phase + 0.3 * k * stimme) * a ** (1 + 0.30 * (k - 1)) * k ** -0.65 / (1 + (f * k / 2600.0) ** 3)
        x += band(rauschen(n, r), 300, 2200, 1) * a * 0.02
    return glocke_eq(glocke_eq(x * 0.5, 450, 1.0, 4), 1300, 1.2, 2)


def chor(noten, schlag_s, laenge_s, r, vokal=(410, 780, 2500)):
    """Dunkler Chor auf O, in Stereo."""
    n = proben(laenge_s)
    aus = np.zeros((n, 2))
    for b, d, m, v in noten:
        i = max(0, proben(b * schlag_s))
        dauer = d * schlag_s
        k = min(proben(dauer + 0.9), n - i)
        t = np.arange(k) / RATE
        h = (1 - np.exp(-t / 0.16)) * np.where(t > dauer, np.exp(-np.maximum(t - dauer, 0) / 0.2), 1.0) * raender(np.ones(k), 0.002, 0.05) * v
        for j in range(6):
            beben = np.sin(2 * np.pi * r.uniform(4.6, 5.8) * t + r.uniform(0, 6)) * np.clip((t - 0.3) / 0.6, 0, 1) * 14
            x = _saege(hertz(m) * 2 ** ((r.normal(0, 8) + beben + 5 * wandern(k, 4, r)) / 1200), r)
            x = tief(x, 700, 1) + rauschen(k, r) * 0.03
            s = r.uniform(0.15, 0.85)
            aus[i:i + k, 0] += x * h * np.cos(s * np.pi / 2) / 6
            aus[i:i + k, 1] += x * h * np.sin(s * np.pi / 2) / 6
    return sum(band(aus, f * 0.86, f * 1.14, 1) * g for f, g in zip(vokal, (1.0, 0.7, 0.16)))


# --- Trommeln: jeder Schlag ist eine eigene Rechnung mit etwas Zufall ---

FELL = np.array([1.0, 1.594, 2.136, 2.296, 2.653, 2.918, 3.156, 3.501, 4.06])


def rahmentrommel(r, art, v):
    """Handtrommel: "dum" (Mitte, tief), "tek" (Rand, hell), "wisch" (Fingerwirbel)."""
    if art == "dum":
        n = proben(0.55)
        f = 92 * r.uniform(0.985, 1.015)
        x = schwinger(n, f * FELL, 0.36 / (1 + 0.55 * np.arange(9)), [1, 0.5, 0.35, 0.22, 0.2, 0.15, 0.1, 0.08, 0.05], 0.0012, r)
        x += schlag(n, f * 1.7, f, 0.018, 0.24, 0.001) * 0.9 + norm(band(rauschen(n, r), 200, 1500)) * abfall(n, 0.03, 0.001) * 0.22
    elif art == "tek":
        n = proben(0.22)
        f = 330 * r.uniform(0.97, 1.03)
        x = schwinger(n, f * FELL, 0.10 / (1 + 0.25 * np.arange(9)), [0.6, 0.8, 0.8, 0.6, 0.6, 0.5, 0.5, 0.4, 0.3], 0.0006, r) * 0.6
        x += norm(band(rauschen(n, r), 1400, 6500)) * abfall(n, 0.045, 0.0005) * 0.75
    else:
        n = proben(0.12)
        x = norm(band(rauschen(n, r), 900, 4500)) * abfall(n, 0.07, 0.006) * 0.5 + schwinger(n, 210 * FELL[:4], [0.07] * 4, [0.4, 0.3, 0.2, 0.1], 0.001, r)
    return raender(norm(x), 0.0003, 0.03) * v


def grosse_trommel(r, v, freq=52.0):
    """Bauchhohe Standtrommel, mit Schlägeln gespielt."""
    n = proben(1.5)
    f = freq * r.uniform(0.985, 1.015)
    x = schwinger(n, f * FELL, 0.95 / (1 + 0.6 * np.arange(9)), [1, 0.65, 0.5, 0.3, 0.3, 0.2, 0.16, 0.12, 0.1], 0.0015, r)
    x += schlag(n, f * 2.6, f, 0.028, 0.6, 0.0012) * 1.1
    x += norm(band(rauschen(n, r), 180, 2600)) * abfall(n, 0.05, 0.0008) * (0.15 + 0.3 * v)
    return raender(satt(x, 1.2 + v), 0.0004, 0.2) * v


def stock(r, v):
    """Schlägel auf dem Holzrand."""
    n = proben(0.12)
    x = schwinger(n, [620 * r.uniform(0.98, 1.02), 1490, 2480, 3900], [0.05, 0.035, 0.025, 0.02], [1, 0.8, 0.5, 0.3], 0.0004, r)
    return norm(x + norm(hoch(rauschen(n, r), 2500)) * abfall(n, 0.02, 0.0003) * 0.4) * v


def schellen(r, v, kurz=False):
    """Schellenkranz: viele kleine Bleche, die nacheinander klappern."""
    n = proben(0.32)
    x = np.zeros(n)
    for _ in range(10):
        i = int(r.uniform(0, 0.018 if kurz else 0.035) * RATE)
        m = n - i
        x[i:] += schwinger(m, r.uniform(3600, 9800, 5), r.uniform(0.05, 0.10 if kurz else 0.22, 5), r.uniform(0.3, 1, 5), 0.0004, r) * r.uniform(0.4, 1)
    x += norm(hoch(rauschen(n, r), 6000)) * abfall(n, 0.05, 0.001) * 1.5
    return raender(norm(x), 0.0003, 0.05) * v


def rassel(r, v):
    n = proben(0.09)
    return norm(band(rauschen(n, r), 3500, 9500, 1) * verlauf(n, [(0, 0), (0.018, 1), (0.045, 0.3), (0.09, 0)])) * v


def becken(r, anschwellen, ausklang, v):
    """Hängendes Becken, das anschwillt und stehen bleibt (Stereo)."""
    n = proben(anschwellen + ausklang)
    t = np.arange(n) / RATE
    h = np.where(t < anschwellen, (t / max(anschwellen, 1e-3)) ** 2.4, np.exp(-(t - anschwellen) / (ausklang / 4.5)))
    aus = np.zeros((n, 2))
    for k in range(2):
        rausch = band(rauschen(n, r), 2800, 12000, 1) + band(rauschen(n, r), 500, 2800, 1) * 0.5
        blech = sum(np.sin(2 * np.pi * f * t + r.uniform(0, 6)) for f in r.uniform(420, 7800, 46)) * 0.06
        aus[:, k] = (rausch * h + blech * h * 0.8)
    return raender(aus / np.max(np.abs(aus)), 0.002, 0.3) * v
