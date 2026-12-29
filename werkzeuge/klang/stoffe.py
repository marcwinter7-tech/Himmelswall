"""Wiederkehrende Geräusche aus Stoffen: Stein, Geröll, Holz, Metall, Kristall, Knall und Luftzug.
Die einzelnen Effekte setzen sich aus diesen Schichten zusammen."""
import numpy as np

from bausteine import *


def stein(r, groesse=1.0, sekunden=0.35, hart=1.0):
    """Stein auf Stein. groesse 0.2 (Kiesel) bis 5 (Felsblock)."""
    n = proben(sekunden)
    grund = 620.0 / groesse ** 0.75
    k = 13
    freqs = grund * np.cumsum(np.concatenate([[1.0], r.uniform(0.22, 0.75, k - 1)]))
    dauern = 0.10 * groesse ** 0.45 * r.uniform(0.5, 1.2, k) / (1 + np.arange(k) * 0.16)
    staerken = r.uniform(0.5, 1.0, k) / (1 + np.arange(k) * 0.28)
    klang = schwinger(n, freqs, dauern, staerken, 0.0005, r)
    kratz = band(rauschen(n, r), max(300, grund * 1.4), min(11000, grund * 9)) * abfall(n, 0.045 * groesse ** 0.4, 0.0004)
    # Steine prallen fast immer doppelt auf, der zweite Kontakt kommt wenige Millisekunden später
    nach = proben(0.004 + 0.007 * r.uniform(0, 1) * groesse ** 0.3)
    x = klang * 0.5 + norm(kratz) * 0.8 * hart
    x[nach:] += x[:-nach].copy() * r.uniform(0.25, 0.6)
    # Nur große Brocken haben einen tiefen Bauch, Kiesel würden damit wie Wassertropfen klingen
    bauch = 0.85 * np.clip((groesse - 0.7) / 1.3, 0.0, 1.0)
    if bauch > 0:
        x += schlag(n, grund * 0.5, grund * 0.26, 0.012 * groesse ** 0.5, 0.12 * groesse ** 0.5, 0.001) * bauch
    return norm(x)


def geroell(r, sekunden, dichte, groesse=(0.25, 1.2), abfallend=1.6, dumpf=9000.0):
    """Viele einzelne Steine, die fallen und nachrollen. dichte in Steinen je Sekunde am Anfang."""
    aus = np.zeros(proben(sekunden + 0.5))
    vorrat = [stein(r, np.exp(r.uniform(np.log(groesse[0]), np.log(groesse[1]))), 0.3) for _ in range(14)]
    anzahl = int(dichte * sekunden)
    for _ in range(anzahl):
        wo = r.beta(1.0, abfallend) * sekunden
        x = vorrat[r.integers(len(vorrat))]
        schritt = r.uniform(0.85, 1.2)
        x = np.interp(np.arange(0, len(x) - 1, schritt), np.arange(len(x)), x)
        i = proben(wo)
        m = min(len(x), len(aus) - i)
        aus[i:i + m] += x[:m] * r.uniform(0.15, 1.0) ** 1.8 * (1 - 0.75 * wo / sekunden)
    return tief(aus, dumpf)


def holz(r, freq=420.0, sekunden=0.25, hohl=0.6):
    """Holzklotz oder Brett."""
    n = proben(sekunden)
    f = freq * np.array([1.0, 2.62, 4.1, 5.35, 7.2]) * r.uniform(0.97, 1.03, 5)
    klang = schwinger(n, f, [0.13, 0.07, 0.05, 0.035, 0.025], [1.0, 0.55, 0.3, 0.2, 0.12], 0.0006, r)
    klopf = band(rauschen(n, r), freq * 1.5, freq * 9) * abfall(n, 0.02, 0.0004)
    bauch = schlag(n, freq * 0.62, freq * 0.45, 0.02, 0.12)
    return norm(klang + norm(klopf) * 0.5 + bauch * hohl)


def knarren(r, sekunden, von=38.0, bis=70.0, resonanz=(310, 640, 1150, 1900)):
    """Holz unter Spannung: ruckelndes Reiben, das ein Brett zum Klingen bringt."""
    n = proben(sekunden)
    takt = np.interp(np.linspace(0, 1, n), [0, 1], [von, bis]) * np.exp(0.22 * wandern(n, 9, r))
    phase = np.cumsum(takt) / RATE
    ruck = np.flatnonzero(np.diff(np.floor(phase)) > 0)
    stoss = np.zeros(n)
    stoss[ruck] = r.uniform(0.35, 1.0, len(ruck))
    stoss = np.convolve(stoss, np.exp(-np.arange(90) / 14.0))[:n]
    stoss += rauschen(n, r) * 0.012
    aus = np.zeros(n)
    for i, f in enumerate(resonanz):
        aus += band(stoss, f * 0.94, f * 1.06, 1) / (1 + 0.45 * i)
    return norm(aus)


def metall(r, freq, sekunden, t60=0.4, teile=8, dehnung=1.0):
    """Kleines Metallteil: Riegel, Hülse, Münze. Teiltöne eines freien Stabs, leicht verstimmt."""
    n = proben(sekunden)
    stab = np.array([1.0, 2.756, 5.404, 8.933, 13.34, 1.72, 3.91, 6.8])[:teile] ** dehnung
    f = freq * stab * r.uniform(0.985, 1.015, len(stab))
    d = t60 / (1 + 0.35 * np.arange(len(stab)))
    s = np.array([1.0, 0.7, 0.45, 0.28, 0.15, 0.3, 0.3, 0.2])[:teile] * r.uniform(0.7, 1.1, len(stab))
    klick = hoch(rauschen(n, r), 3500) * abfall(n, 0.008, 0.0003)
    return norm(schwinger(n, f, d, s, 0.0004, r) + norm(klick) * 0.4)


def kristall(r, freq, sekunden=0.6, t60=0.5):
    """Himmelssplitter: glasiger, heller Klang mit Schwebung."""
    n = proben(sekunden)
    f, d, s = [], [], []
    for i, (v, st) in enumerate([(1.0, 1.0), (2.0, 0.35), (2.71, 0.6), (4.16, 0.4), (5.43, 0.3), (7.9, 0.16)]):
        for seite in (-1, 1):
            f.append(freq * v * (1 + seite * r.uniform(0.0008, 0.0025)))
            d.append(t60 / (1 + 0.42 * i))
            s.append(st * r.uniform(0.7, 1.0) * (1.0 if seite < 0 else 0.4))
    spitz = hoch(rauschen(n, r), 5000) * abfall(n, 0.012, 0.0003)
    return norm(schwinger(n, f, d, s, 0.0005, r) + norm(spitz) * 0.5)


def bronze(r, freq, sekunden, t60=5.0, haerte=0.5):
    """Glocke mit den typischen unharmonischen Teiltönen: Unterton, Prime, Mollterz, Quinte, Oktave und darüber.
    freq ist der hörbare Schlagton."""
    n = proben(sekunden)
    # Verhältnis zum Schlagton, Dauer, Stärke
    teile = [(0.5, 1.0, 0.55), (1.0, 0.62, 0.75), (1.183, 0.55, 0.8), (1.506, 0.36, 0.42), (2.0, 0.42, 1.0), (2.514, 0.22, 0.35),
        (2.662, 0.2, 0.3), (3.011, 0.18, 0.42), (4.166, 0.11, 0.3), (5.433, 0.07, 0.22), (6.796, 0.05, 0.16), (8.215, 0.035, 0.1)]
    f, d, s = [], [], []
    for v, dauer, st in teile:
        weite = r.uniform(0.0004, 0.0014)
        for seite, anteil in ((-1, 1.0), (1, 0.6)):
            f.append(freq * v * (1 + seite * weite))
            d.append(t60 * dauer)
            s.append(st * anteil * (1.0 if v < 3 else haerte * 1.6))
    kloeppel = band(rauschen(n, r), 900, 5200) * abfall(n, 0.02, 0.0005)
    dumpf = schlag(n, freq * 0.9, freq * 0.5, 0.012, 0.08)
    return norm(schwinger(n, f, d, s, 0.0012, r) + norm(kloeppel) * 0.35 * haerte + dumpf * 0.4)


def knall(r, sekunden=0.5, druck=1.0, tief_hz=62.0, hell=1.0):
    """Explosion oder Schuss: Druckstoß, drei Rauschschichten mit eigener Dauer, tiefer Körper."""
    n = proben(sekunden)
    t = np.arange(n) / RATE
    breite = 0.0011 * druck
    stoss = np.where(t < 4 * breite, (1 - t / breite) * np.exp(-t / breite * 0.8), 0.0) * np.clip(t / 0.00012, 0, 1)
    spitz = hoch(rauschen(n, r), 2500) * abfall(n, 0.035 * druck, 0.0002)
    mitte = band(rauschen(n, r), 350, 2600) * abfall(n, 0.11 * druck, 0.0005)
    unten = band(rauschen(n, r), 60, 420) * abfall(n, 0.24 * druck, 0.002)
    koerper = schlag(n, tief_hz * 3.4, tief_hz, 0.022 * druck, 0.28 * druck, 0.0012)
    x = stoss * 0.9 + norm(spitz) * 0.55 * hell + norm(mitte) * 0.85 + norm(unten) * 0.8 + koerper * 1.1
    return satt(x, 2.2)


def zischen(r, sekunden, mitten, breite=0.5, huelle=None):
    """Luftzug: Rauschen, dessen Tonlage einer Kurve [(Sekunde, Hertz)] folgt."""
    n = proben(sekunden)
    f = verlauf(n, mitten)
    # Schmales Rauschband wird mit einem gleitenden Träger an seinen Platz geschoben
    lauf = np.zeros(n)
    for anteil, st in ((1.0, 1.0), (1.45, 0.5), (0.68, 0.6)):
        lauf += tief(rauschen(n, r), max(20.0, float(np.mean(f)) * breite * 0.4)) * gleiten(f * anteil, r.uniform(0, 6)) * st
    h = np.ones(n) if huelle is None else verlauf(n, huelle)
    return norm(norm(lauf) * h)


def ton(freq, sekunden, t60, weich=0.4, an=0.003):
    """Runder, warmer Ton für Bedienklänge: Grundton mit wenigen, schnell verklingenden Obertönen (wie Marimba)."""
    n = proben(sekunden)
    return schwinger(n, freq * np.array([1.0, 2.0, 3.93, 9.2]), t60 * np.array([1.0, 0.45, 0.22, 0.06]),
        [1.0, 0.22 * weich, 0.32 * weich, 0.10 * weich], an)


def murmeln(r, sekunden, grund=130.0, dumpf=2400.0):
    """Unverständliche Stimme: Stimmband-Impulse durch wandernde Vokalfilter, im Silbentakt."""
    n = proben(sekunden)
    f0 = grund * np.exp(0.10 * wandern(n, 1.6, r) + 0.05 * wandern(n, 5, r))
    phase = np.cumsum(f0) / RATE
    saege = 2 * (phase % 1.0) - 1
    quelle = tief(saege, 900, 1) + rauschen(n, r) * 0.03
    vokale = [(720, 1150, 2500), (430, 1950, 2600), (300, 2200, 2900), (480, 850, 2450), (330, 760, 2300), (550, 1500, 2400)]
    huelle, mix = np.zeros(n), np.zeros((n, len(vokale)))
    t = r.uniform(0, 0.4)
    while t < sekunden - 0.3:
        for _ in range(r.integers(3, 9)):
            d = r.uniform(0.11, 0.24)
            i, m = proben(t), min(proben(d), n - proben(t))
            if m <= 10:
                break
            b = np.sin(np.linspace(0, np.pi, m)) ** 0.8 * r.uniform(0.5, 1.0)
            huelle[i:i + m] = np.maximum(huelle[i:i + m], b)
            mix[i:i + m, r.integers(len(vokale))] += b
            t += d * r.uniform(0.85, 1.1)
        t += r.uniform(0.35, 1.8)
    aus = np.zeros(n)
    for k, form in enumerate(vokale):
        if mix[:, k].max() > 0:
            x = sum(band(quelle, f * 0.91, f * 1.09, 1) * s for f, s in zip(form, (1.0, 0.6, 0.25)))
            aus += x * tief(mix[:, k], 25, 1)
    return norm(tief(aus * huelle, dumpf))


def horn(freq, sekunden, r, huelle, rau=0.0):
    """Blashorn: Obertöne werden mit der Lautstärke mehr."""
    n = proben(sekunden)
    h = verlauf(n, huelle)
    f = freq * (1 + 0.004 * np.sin(2 * np.pi * 5.1 * np.arange(n) / RATE) * np.clip(np.arange(n) / RATE - 0.4, 0, 1)) * (1 - 0.03 * np.exp(-np.arange(n) / RATE / 0.03))
    x = np.zeros(n)
    for k in range(1, 13):
        x += gleiten(f * k, r.uniform(0, 0.3)) * h ** (1 + 0.35 * k) * k ** -0.75
    x += band(rauschen(n, r), 400, 2500) * h * (0.06 + rau)
    return norm(glocke_eq(x, 520, 1.2, 5))
