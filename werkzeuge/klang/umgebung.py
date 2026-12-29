"""Leise Endlosschleifen: Wind mit Vögeln über der Mauer und das Leben unten im Dorf."""
import numpy as np

from bausteine import *
from mischpult import UEBERHANG
from stoffe import *

DAUER = 40  # Sekunden, gleichzeitig Schläge bei Tempo 60


def _rund(x):
    """Was über das Ende hinausreicht, kommt an den Anfang. Beim Schreiben folgt noch die Stille für Godots Schleifensprung (siehe mischpult.py)."""
    n = DAUER * RATE
    y = x[:n].copy()
    rest = x[n:]
    y[:len(rest)] += rest
    return y


def _kreis(n, tempo, r):
    """Langsame Zufallskurve 0..1, die nach n Proben wieder am Anfang ankommt."""
    t = np.arange(n) / n * 2 * np.pi
    x = sum(np.sin(k * t + r.uniform(0, 6.28)) / k ** 0.5 for k in range(1, int(tempo * DAUER) + 1))
    x = (x - x.min()) / (x.max() - x.min())
    return x


def _rauschkreis(n, unten, oben, r):
    """Rauschband, das nahtlos rund läuft (im Frequenzbereich gebaut)."""
    f = np.fft.rfftfreq(n, 1 / RATE)
    form = 1 / (1 + (unten / np.maximum(f, 1)) ** 4) / (1 + (f / oben) ** 4) / np.sqrt(np.maximum(f, 20))
    x = np.fft.irfft(form * np.exp(1j * r.uniform(0, 2 * np.pi, len(f))), n)
    return x / np.std(x)


def _platz(x, n, wo_s, seite, st):
    aus = np.zeros((n, 2))
    i = proben(wo_s)
    m = min(len(x), n - i)
    w = (seite + 1) * np.pi / 4
    aus[i:i + m, 0] = x[:m] * np.cos(w) * st
    aus[i:i + m, 1] = x[:m] * np.sin(w) * st
    return aus


def _vogel(r, art):
    """Drei erfundene Vogelstimmen: Triller, Zweitonruf und Geplauder."""
    teile, t = [], 0.0
    if art == 0:
        f = r.uniform(3300, 4200)
        for k in range(r.integers(6, 12)):
            teile.append((t, [(0, f * 1.12), (0.03, f), (0.06, f * 0.9)], 0.06, 0.5 + 0.5 * np.sin(np.pi * (k + 1) / 12)))
            t += 0.085
    elif art == 1:
        f = r.uniform(2300, 2900)
        for a, d in ((1.0, 0.22), (0.80, 0.34), (0.80, 0.30))[:r.integers(2, 4)]:
            teile.append((t, [(0, f * a * 0.97), (0.04, f * a), (d, f * a * 0.99)], d, 0.9))
            t += d + 0.07
    else:
        for _ in range(r.integers(5, 10)):
            f, d = r.uniform(2600, 5200), r.uniform(0.05, 0.13)
            teile.append((t, [(0, f), (d * 0.5, f * r.uniform(0.75, 1.35)), (d, f * r.uniform(0.7, 1.2))], d, r.uniform(0.4, 1)))
            t += d + r.uniform(0.02, 0.10)
    aus = np.zeros(proben(t + 0.1))
    for wo, kurve, d, v in teile:
        n = proben(d)
        f = verlauf(n, kurve)
        x = (gleiten(f) + 0.12 * gleiten(f * 2)) * np.sin(np.linspace(0, np.pi, n)) ** 1.3 * v
        aus[proben(wo):proben(wo) + n] += x[:len(aus) - proben(wo)]
    return aus


def wind():
    r = zufall(606)
    n = DAUER * RATE
    lang = n + proben(5)
    boee = _kreis(n, 0.12, r)
    x = np.zeros((n, 2))
    for k in range(2):
        eigen = np.clip(0.75 * boee + 0.25 * _kreis(n, 0.3, r), 0, 1)
        x[:, k] = _rauschkreis(n, 60, 380, r) * (0.35 + 0.65 * eigen) + _rauschkreis(n, 350, 1300, r) * 0.30 * eigen ** 1.7 + _rauschkreis(n, 1800, 6000, r) * 0.06 * eigen ** 2.5
    gesamt = np.zeros((lang, 2))
    gesamt[:n] = x / np.std(x)
    voegel = np.zeros((lang, 2))
    wo = 1.5
    while wo < DAUER - 1:
        art, seite, nah = int(r.choice([0, 1, 2], p=[0.3, 0.3, 0.4])), r.uniform(-0.8, 0.8), r.uniform(0.25, 1.0)
        for _ in range(r.integers(1, 4)):
            voegel += _platz(_vogel(r, art), lang, min(wo, DAUER - 0.5), seite, nah)
            wo += r.uniform(1.0, 1.8)
        wo += r.uniform(0.8, 3.0)
    hall = falten(voegel, hallantwort(1.3, r, 6000, 0.02))[:lang]
    gesamt += (voegel * 0.6 + hall * 0.8) * 0.42
    y = _rund(gesamt)
    return begrenzen(y * db(-31 - lautheit(y)), -6)


def dorf():
    """Gemurmel vom Markt, Hammer und Amboss, Holzhacken, Karrenräder. Alles weit unten, deshalb dumpf und mit Hall."""
    r = zufall(707)
    lang = proben(DAUER + 5)
    x = np.zeros((lang, 2))
    for i in range(11):
        grund = [98, 118, 132, 185, 205, 228, 110, 245, 150, 196, 290][i]
        stimme = murmeln(r, DAUER + 4, grund)  # die letzten Sätze laufen über den Schleifenpunkt hinweg
        x += _platz(raender(stimme, 0.3, 0.3), lang, 0.0, r.uniform(-0.8, 0.8), r.uniform(0.35, 1.0))
    for start, seite in ((4.0, 0.5), (17.5, 0.55), (31.0, 0.5)):
        amboss = metall(zufall(71), 1180, 0.9, 0.7, 7)
        for k in range(r.integers(4, 7)):
            x += _platz(amboss, lang, start + k * 0.62 + r.normal(0, 0.02), seite, 0.34 * (1.0 if k % 2 == 0 else 0.55))
    for k in range(5):
        x += _platz(holz(r, 210, 0.3, 1.1), lang, 10.0 + 1.35 * k + r.normal(0, 0.05), -0.6, 0.55)
    karren = knarren(r, 6.0, 7, 9, (260, 480, 900)) * verlauf(proben(6.0), [(0, 0), (2, 0.6), (4, 0.6), (6, 0)])
    x += _platz(karren, lang, 24.0, -0.2, 0.35)
    fern = tief(x, 2300, 1)
    hall = falten(fern, hallantwort(1.1, r, 3000, 0.03, True, 0.9))[:lang]
    y = _rund(hoch(fern * 0.45 + hall * 1.1, 120))
    return begrenzen(y * db(-31 - lautheit(y)), -6)


def bauen():
    ogg_schreiben(ZIEL / "umgebung" / "wind.ogg", np.concatenate([wind(), np.zeros((UEBERHANG, 2))]), 3)
    ogg_schreiben(ZIEL / "umgebung" / "dorf.ogg", np.concatenate([dorf(), np.zeros((UEBERHANG, 2))]), 3)
    return {"wind": (60, DAUER), "dorf": (60, DAUER)}
