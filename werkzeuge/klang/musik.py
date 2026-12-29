"""Die sechs Stücke. "pause", "welle" und "anfuehrer" sind genau gleich lang (16 Takte bei 72 = 32 Takte bei 144) und
haben den gleichen Takt, damit klang.gd mitten im Stück an derselben Stelle überblenden kann.
"pause" und "welle" haben auch dieselben Harmonien: die Welle ist dasselbe Lied mit Trommeln."""
import numpy as np

import instrumente as inst
from bausteine import *
from mischpult import Mischpult
from moos import trommel
from stoffe import bronze
from thema import *

ZUPF_RUHIG = [0, 2, 3, 4, 3, 2, 1, 3]
ZUPF_WEIT = [0, 1, 2, 3, 4, 3, 2, 1]


def zupfmuster(folge, r, ab=0.0, takt=4.0, teile=8, muster=(ZUPF_RUHIG, ZUPF_WEIT), staerke=0.55, versatz=0, bass=True):
    """Laute zerlegt die Akkorde. Der erste Ton im Takt ist etwas stärker, die Muster wechseln ab."""
    noten = []
    for i, name in enumerate(folge):
        grund, toene = AKKORD[name]
        m = muster[i % len(muster)]
        for k in range(teile):
            b = ab + i * takt + k * takt / teile
            v = staerke * (1.18 if k == 0 else 1.0 if k % 4 == 0 else 0.82) * r.uniform(0.92, 1.06)
            noten.append((b, takt / teile * 3.0, toene[m[k % len(m)]] + versatz, v))
        if bass:
            noten.append((ab + i * takt, takt * 0.9, grund + (12 if grund < 43 else 0), staerke * 1.1))
    return noten


def flaeche(folge, ab=0.0, takt=4.0, staerke=0.6, stimmen=(1, 2, 3), versatz=0):
    """Liegende Akkorde für die Streicher."""
    return [(ab + i * takt, takt * 1.02, AKKORD[n][1][s] + versatz, staerke) for i, n in enumerate(folge) for s in stimmen]


def basslinie(folge, muster, ab=0.0, takt=4.0, tiefer=0):
    """muster: [(Schlag im Takt, Dauer, 0 Grundton / 7 Quinte / 12 Oktave, Stärke)]"""
    return [(ab + i * takt + b, d, AKKORD[n][0] - tiefer + (s if s != 7 or n not in ("C/E", "G/H") else 12), v) for i, n in enumerate(folge) for b, d, s, v in muster]


def titel():
    """Fernweh: Laute allein, dann die Flöte mit dem Hauptthema, die Streicher tragen den zweiten Teil nach oben."""
    r = zufall(101)
    p = Mischpult(72, 18, 3.0, 5000, 1)
    s, l = p.schlag, p.laenge
    akkorde = ["Dm9", "Ct"] + TEIL_A + TEIL_B
    p.spur(inst.laute(zupfmuster(akkorde, r, staerke=0.55), s, l, r), -4.5, -0.28, -11)
    # zweite Laute antwortet im zweiten Teil weiter oben, nur auf den Nebenzeiten
    oben = [(b + 0.5, 1.0, m + 12, v * 0.6) for b, _, m, v in zupfmuster(TEIL_B, r, 40.0, teile=4, bass=False)]
    p.spur(inst.laute(oben, s, l, r), -12.0, 0.45, -8)
    p.spur(inst.floete(setzen(MELODIE_A, 8, staerke=0.72) + setzen(MELODIE_B, 40, staerke=0.86), s, l, r, 1.1), 0.0, 0.08, -9)
    # Geigen: erst Gegenstimme leise, im zweiten Teil die Melodie eine Oktave tiefer
    p.spur(inst.streicher(setzen(ausschnitt(GEGEN_A, 16, 32), 8, staerke=0.55) + setzen(GEGEN_B, 40, staerke=0.8), s, l, r, 0.3, 0.4, 3000), -8.0, 0, -8)
    p.spur(inst.streicher(setzen(MELODIE_B, 40, versatz=-12, staerke=0.7), s, l, r, 0.22, 0.35, 3200), -5.0, 0, -8)
    p.spur(inst.streicher(flaeche(akkorde[:10], 0, staerke=0.5) + flaeche(TEIL_B, 40, staerke=0.8), s, l, r, 0.9, 0.9, 1700), -10.0, 0, -8)
    celli = [(b, d, m - 12 if m > 50 else m, v) for b, d, m, v in basslinie(TEIL_A[4:] + TEIL_B, [(0, 3.95, 0, 0.8)], 24)]
    p.spur(inst.streicher(celli, s, l, r, 0.35, 0.5, 1400, 4), -9.0, 0, -12)
    p.spur(inst.bass(basslinie(TEIL_A + TEIL_B, [(0, 2.8, 0, 0.8), (3, 1.0, 7, 0.5)], 8), s, l, r), -8.0, 0.0, -18)
    p.spur(inst.hoerner(setzen(ausschnitt(GEGEN_B, 16, 28), 40, versatz=0, staerke=0.55), s, l, r), -9.0, -0.35, -6)
    p.schlaege([(40 + t * 4 + b, inst.grosse_trommel(r, v, 55)) for t in range(8) for b, v in ((0, 0.42), (2.5, 0.2), (3, 0.28))], -11.0, 0.0, -8)
    b1 = inst.becken(r, 6 * s, 3.5, 0.5)
    wo = proben((56 - 6) * s)
    spur = np.zeros((proben(l), 2))
    spur[wo:wo + len(b1)] = b1[:len(spur) - wo]
    p.spur(spur, -16.0, 0, -8)
    return p.fertig(), 72, 72


def pause():
    """Dorfflöte und Laute am Stand: das Thema klein und freundlich, im zweiten Teil singt die Laute."""
    r = zufall(202)
    p = Mischpult(72, 16, 1.5, 4500, 2)
    s, l = p.schlag, p.laenge
    p.spur(inst.laute(zupfmuster(TEIL_A + TEIL_B, r, staerke=0.5), s, l, r), -4.0, -0.3, -13)
    a = verzieren(setzen(MELODIE_A, 0, staerke=0.62), {0, 6, 8, 12, 14, 20})
    b = setzen(GEGEN_B, 32, staerke=0.40)
    p.spur(inst.floete(a + b, s, l, r, 1.5, 5.3, 1.0), -2.0, 0.18, -10)
    solo = [(t, d * 1.6, m, v) for t, d, m, v in verzieren(setzen(MELODIE_B, 32, staerke=0.85), {0, 5, 11, 16})]
    solo += [(t, d, m - 12, v * 0.5) for t, d, m, v in solo if d >= 1.6 and t % 2 == 0]
    p.spur(inst.laute(solo, s, l, r), 1.5, 0.22, -11)
    p.spur(inst.bass(basslinie(TEIL_A + TEIL_B, [(0, 1.8, 0, 0.75), (2, 1.0, 7, 0.45), (3.5, 0.5, 0, 0.35)]), s, l, r), -7.0, 0, -20)
    p.spur(inst.streicher(flaeche(TEIL_A + TEIL_B, 0, staerke=0.6, stimmen=(1, 2)), s, l, r, 1.0, 1.0, 1300), -13.0, 0, -8)
    hand = []
    for t in range(16):
        laut = 0.30 if t < 8 else 0.42
        for b_, art, v in ((0, "dum", 1.0), (1.5, "tek", 0.35), (2, "dum", 0.6), (3, "tek", 0.5), (3.5, "tek", 0.3)):
            if t >= 2:
                hand.append((t * 4 + b_ + r.normal(0, 0.006), inst.rahmentrommel(r, art, laut * v * r.uniform(0.85, 1.1))))
    p.schlaege(hand, -8.5, -0.1, -14)
    p.schlaege([(t * 0.5 + r.normal(0, 0.006), inst.rassel(r, (0.5 if t % 2 else 0.28) * r.uniform(0.8, 1.1))) for t in range(64, 128)], -19.0, 0.4, -16)
    return p.fertig(-18.5), 72, 64


def _trommelsatz(p, r, takte, dichte, gross=1.0):
    """Treibende Rahmentrommeln im 3+3+2, darunter große Trommeln, darüber Schellen. dichte je Takt 0 bis 3."""
    hand, klein, gross_, schelle, holz = [], [], [], [], []
    for t in range(takte):
        d = dichte[t]
        o = t * 4
        ruck = lambda: r.normal(0, 0.012)
        for b, art, v in ((0, "dum", 1.0), (1.5, "dum", 0.7), (3, "dum", 0.8), (0.5, "tek", 0.25), (1, "tek", 0.45), (2, "tek", 0.6), (2.5, "tek", 0.3), (3.5, "tek", 0.4)):
            hand.append((o + b + ruck(), inst.rahmentrommel(r, art, v * r.uniform(0.86, 1.08) * (0.8 if d == 0 else 1.0))))
        if d >= 1:
            for k in range(16):
                if k % 4 != 0 and (k % 2 == 1 or d >= 2):
                    klein.append((o + k * 0.25 + ruck() * 0.6, inst.rahmentrommel(r, "wisch", (0.35 + 0.35 * (k % 3 == 0)) * r.uniform(0.7, 1.1))))
            gross_ += [(o, inst.grosse_trommel(r, 0.95 * gross)), (o + 1.5, inst.grosse_trommel(r, 0.55 * gross)), (o + 3, inst.grosse_trommel(r, 0.65 * gross))]
        elif t % 2 == 0:
            gross_.append((o, inst.grosse_trommel(r, 0.8 * gross)))
        if d >= 2:
            schelle += [(o + b + ruck(), inst.schellen(r, v * r.uniform(0.85, 1.05), True)) for b, v in ((1, 0.8), (3, 1.0), (0.5, 0.3), (1.5, 0.35), (2.5, 0.4), (3.5, 0.35))]
        if d >= 3:
            holz += [(o + b, inst.stock(r, v)) for b, v in ((0, 0.6), (0.75, 0.45), (1.5, 0.6), (2.5, 0.5), (3, 0.6), (3.5, 0.4))]
        if t % 8 == 7:  # Übergang: Wirbel über die letzten beiden Schläge
            for k in range(8):
                gross_.append((o + 2 + k * 0.25, inst.grosse_trommel(r, (0.35 + 0.075 * k) * gross, 66 + 2 * (k % 2) * 8)))
    p.schlaege(hand, -2.5, -0.18, -14)
    p.schlaege(klein, -14.0, 0.3, -14)
    p.schlaege(gross_, -2.5, 0.0, -11)
    if schelle:
        p.schlaege(schelle, -13.0, 0.35, -12)
    if holz:
        p.schlaege(holz, -13.0, -0.4, -10)


def welle():
    """Dasselbe Lied im Sturm: Trommeln im 3+3+2, jagender Bass und Streicher, das Thema darüber in langen Bögen."""
    r = zufall(303)
    p = Mischpult(144, 32, 1.6, 5000, 3)
    s, l = p.schlag, p.laenge
    akk = [a for a in TEIL_A + TEIL_B for _ in range(2)]
    _trommelsatz(p, r, 32, [0] * 4 + [1] * 4 + [2] * 8 + [1] * 4 + [2] * 4 + [3] * 8)
    lauf = [(0, 0.5, 0, 1.0), (0.5, 0.5, 0, 0.55), (1, 0.5, 12, 0.6), (1.5, 0.5, 0, 0.9), (2, 0.5, 0, 0.5), (2.5, 0.5, 12, 0.55), (3, 0.5, 7, 0.85), (3.5, 0.5, 0, 0.6)]
    p.spur(inst.bass(basslinie(akk, lauf), s, l, r, 0.9), -5.0, 0, -22)
    # Laute hämmert Achtel über einem gehaltenen Ton
    p.spur(inst.laute(zupfmuster(akk, r, teile=8, muster=([3, 1, 4, 3, 1, 4, 3, 2], [4, 2, 3, 4, 2, 3, 4, 1]), staerke=0.75, bass=False), s, l, r, 0.004), -6.5, -0.35, -15)
    # Streicher: kurze Bogenstriche, Betonung wie die Trommel
    stoss = []
    for i, n in enumerate(akk):
        if i < 4:
            continue
        for k in range(8):
            v = (1.0 if k in (0, 3, 6) else 0.5) * (0.6 if i < 8 else 0.85)
            stoss += [(i * 4 + k * 0.5, 0.26, AKKORD[n][1][0], v), (i * 4 + k * 0.5, 0.26, AKKORD[n][1][1], v * 0.8)]
    p.spur(inst.streicher(stoss, s, l, r, 0.03, 0.09, 3000, 4), -7.0, 0, -14)
    p.spur(inst.floete(setzen(MELODIE_A, 0, 2, staerke=0.85) + setzen(MELODIE_B, 32, 2, staerke=0.9), s, l, r, 0.9, 5.4), 0.0, 0.2, -10)
    p.spur(inst.laute(setzen(MELODIE_A, 0, 2, versatz=-12, staerke=0.8), s, l, r, 0.004), -6.0, 0.35, -12)
    p.spur(inst.streicher(setzen(ausschnitt(GEGEN_A, 16, 32), 0, 2, staerke=0.6) + setzen(MELODIE_B, 32, 2, versatz=-12, staerke=0.9), s, l, r, 0.16, 0.3, 3600), -3.0, 0, -10)
    p.spur(inst.hoerner(setzen(GEGEN_B, 32, 2, versatz=-12, staerke=0.8), s, l, r), -6.0, -0.3, -8)
    b1 = inst.becken(r, 6 * s, 2.5, 0.7)
    spur = np.zeros((proben(l), 2))
    for takt in (16, 32):
        wo = proben((takt * 4 - 6) * s)
        spur[wo:wo + len(b1)] += b1[:len(spur) - wo]
    p.spur(spur, -12.0, 0, -10)
    return p.fertig(-17.5), 144, 128


def anfuehrer():
    """Der Berg kommt: Orgelpunkt auf D, das Thema tief in Hörnern und Celli, Chor, doppelt so viele Trommeln."""
    r = zufall(404)
    p = Mischpult(144, 32, 2.2, 4200, 4)
    s, l = p.schlag, p.laenge
    akk = [a for a in TEIL_A + TEIL_DUNKEL for _ in range(2)]
    _trommelsatz(p, r, 32, [1] * 8 + [2] * 8 + [2] * 8 + [3] * 8, 1.15)
    tiefe = [(t * 4 + b, inst.grosse_trommel(r, v, 38)) for t in range(32) for b, v in ((0, 1.0),) + (((2.5, 0.6), (3.5, 0.7)) if t % 2 else ())]
    p.schlaege(tiefe, -7.0, 0, -10)
    stampf = [(0, 0.9, 0, 1.0), (1.5, 0.5, 0, 0.7), (2, 0.5, 0, 0.5), (3, 0.9, 0, 0.9)]
    pedal = [(b, d, 38 if b < 64 else m, v) for b, d, m, v in basslinie(akk, stampf)]
    p.spur(inst.bass(pedal, s, l, r), -7.0, 0, -22)
    # Celli und Bässe: brummender Halbton im Orgelpunkt
    unruhe = []
    for i, n in enumerate(akk):
        g = 38 if i < 16 else AKKORD[n][0] - (12 if AKKORD[n][0] > 45 else 0)
        for k in range(8):
            unruhe.append((i * 4 + k * 0.5, 0.3, g + (12 if k in (3, 6) else 0) + (1 if k == 7 and i % 4 == 3 else 0), 1.0 if k in (0, 3, 6) else 0.6))
    p.spur(inst.streicher(unruhe, s, l, r, 0.03, 0.1, 2200, 5), -6.0, 0, -14)
    p.spur(inst.hoerner(setzen(MELODIE_A, 0, 2, versatz=-24, staerke=0.95) + setzen(MELODIE_DUNKEL, 64 / 2, 2, versatz=-12, staerke=0.95), s, l, r, 1.1), 0.5, -0.15, -9)
    p.spur(inst.streicher(setzen(MELODIE_A, 0, 2, versatz=-12, staerke=0.75) + setzen(MELODIE_DUNKEL, 32, 2, staerke=0.8), s, l, r, 0.14, 0.3, 3400), -3.5, 0, -9)
    p.spur(inst.chor(flaeche(akk[16:], 64, staerke=0.8, stimmen=(0, 1, 2)) + flaeche(TEIL_A[4:], 32, 8.0, 0.6, (0, 1)), s, l, r), -5.5, 0, -7)
    p.spur(inst.laute(zupfmuster(akk, r, teile=8, muster=([1, 0, 0, 1, 0, 0, 2, 0],), staerke=0.8, versatz=-12, bass=False), s, l, r, 0.004), -11.0, 0.35, -16)
    spur = np.zeros((proben(l), 2))
    for takt in (8, 16, 24, 32):
        b1 = inst.becken(r, 5 * s, 2.8, 0.8)
        wo = proben((takt * 4 - 5) * s)
        spur[wo:wo + len(b1)] += b1[:len(spur) - wo]
    p.spur(spur, -11.0, 0, -9)
    return p.fertig(-17.0), 144, 128


def schluss():
    """Über den Baumkronen: die Geste des Themas steigt fünfmal höher und landet zum ersten Mal in D-Dur."""
    r = zufall(505)
    p = Mischpult(72, 6, 3.2, 5500, 5)
    s, l = p.schlag, p.laenge
    akk = ["Dm", "F", "B", "C"]
    weg = folge_lesen("d2:1.5 a1:.5 d2:1 e2:1 | f2:1.5 c2:.5 f2:1 g2:1 | b2:1.5 f2:.5 b2:1 c3:1 | c3:1.5 g2:.5 c3:1 e3:1 | d3:6 -:2")
    p.spur(inst.floete(setzen(weg, 0, staerke=0.8, betonung=0.3), s, l, r, 1.0), 0.0, 0.1, -8)
    p.spur(inst.streicher([(b, d, m - 12, v * (0.6 + 0.4 * b / 16)) for b, d, m, v in setzen(weg, 0, staerke=0.8)], s, l, r, 0.2, 0.5, 3600), -2.5, 0, -8)
    p.spur(inst.streicher(flaeche(akk, 0, staerke=0.7) + [(16, 6.5, m, 1.0) for m in (50, 57, 62, 66, 69)], s, l, r, 0.6, 1.0, 2400), -6.0, 0, -8)
    p.spur(inst.hoerner([(8, 2, 58, 0.6), (10, 2, 62, 0.65), (12, 2, 60, 0.75), (14, 2, 64, 0.85), (16, 6, 66, 1.0)], s, l, r), -4.5, -0.3, -7)
    p.spur(inst.hoerner([(8, 4, 46, 0.6), (12, 4, 48, 0.75), (16, 6, 50, 0.95)], s, l, r), -6.0, 0.3, -7)
    p.spur(inst.chor([(8, 4, m, 0.6) for m in (58, 65)] + [(12, 4, m, 0.8) for m in (60, 67)] + [(16, 6, m, 1.0) for m in (57, 62, 66)], s, l, r), -8.0, 0, -6)
    p.spur(inst.laute(zupfmuster(akk, r, staerke=0.65) + [(16 + 0.06 * i, 7, m, 0.95) for i, m in enumerate((38, 50, 57, 62, 66, 69, 74))]
        + [(18 + 0.5 * i, 3, m, 0.5 - 0.03 * i) for i, m in enumerate((69, 74, 78, 81, 86))], s, l, r), -5.0, -0.25, -10)
    p.spur(inst.bass(basslinie(akk, [(0, 2.8, 0, 0.8), (3, 1, 7, 0.6)]) + [(16, 4, 38, 1.0)], s, l, r), -5.0, 0, -18)
    trommel = [(b, inst.grosse_trommel(r, v)) for b, v in ((8, 0.4), (10, 0.35), (11, 0.4), (12, 0.6), (13, 0.5), (14, 0.65), (16, 1.0), (18, 0.4))]
    trommel += [(14 + k * 0.25, inst.grosse_trommel(r, 0.3 + 0.07 * k, 66)) for k in range(1, 8)] + [(16, inst.grosse_trommel(r, 1.0, 40))]
    p.schlaege(trommel, -5.0, 0, -9)
    b1 = inst.becken(r, 8 * s, 5.0, 0.9)
    spur = np.zeros((proben(l), 2))
    wo = proben(8 * s)
    spur[wo:wo + len(b1)] = b1[:len(spur) - wo]
    p.spur(spur, -11.0, 0, -8)
    glocken = [(16, bronze(r, 587.33, 4.0, 4.5, 0.4) * 0.8), (17, bronze(r, 880.0, 3.5, 3.5, 0.4) * 0.45), (18, bronze(r, 739.99, 3.5, 3.5, 0.4) * 0.4), (20, bronze(r, 1174.66, 3.0, 3.0, 0.4) * 0.3)]
    p.schlaege(glocken, -9.0, 0.25, -6)
    return p.fertig(-17.0, False, 21.0), 0, 0


def hochbau():
    """Die Mauer wächst: Die Flöte fragt mit der Geste des Themas, Hörner und Flöte reichen sie höher und höher, der Bass steigt mit den Steinen.
    Eine halbe Sekunde Stille. Beim Schlussstein (genau 10,0 s) geht D-Dur auf, mit dem Licht singen alle das Thema zu Ende."""
    r = zufall(606)
    vor, nach = Mischpult(72, 5, 0.9, 2600, 6), Mischpult(72, 5, 2.6, 5000, 7)
    s, l = vor.schlag, vor.laenge

    def geste(ab, *toene, v=0.7):
        """Ton, Quarte darunter, Ton, Schritt nach oben: das Thema in zwei Schlägen, bei weniger Tönen nur sein Anfang."""
        return [(ab + b, d, m, v + 0.05 * i) for i, ((b, d), m) in enumerate(zip(((0, 0.75), (0.75, 0.25), (1, 0.5), (1.5, 0.5)), toene))]

    def streicher(p, noten, pegel, an, ab, hell, hall=-10, spieler=5):
        p.spur(inst.streicher(noten, s, l, r, an, ab, hell, spieler), pegel, 0, hall)

    # Vor dem Ruck fast nichts: leere Quinte, ein ferner Ruf. Danach wächst Schlag für Schlag eine Stimme dazu.
    streicher(vor, [(0.1, 3.9, 38, 0.4), (0.6, 3.4, 45, 0.3), (2, 2, 50, 0.5), (2, 2, 53, 0.4)], -11, 0.9, 0.5, 900)
    folge = [(4, 2, 38), (6, 1, 40), (7, 1, 41), (8, 1, 43), (9, 1, 45), (10, 1, 47), (11, 0.22, 48)]
    streicher(vor, [(b, d, m - t, 0.45 + 0.08 * (b - 4)) for b, d, m in folge for t in (0, 12)], -5, 0.12, 0.15, 1000)
    # Celli laufen im Raster der Steine, ab den Details doppelt so schnell
    lauf = [(4 + 0.5 * i, 0.5) for i in range(10)] + [(9 + 0.25 * i, 0.25) for i in range(9)]
    grund = lambda b: [m for ab, _, m in folge if ab <= b][-1]
    streicher(vor, [(b, d * 0.6, grund(b) + (12, 19, 24, 19)[i % 4], 0.5 + 0.06 * (b - 4) + 0.2 * (i % 2 == 0)) for i, (b, d) in enumerate(lauf)], -9, 0.03, 0.12, 2300, -12)
    mitte = [(4, 2, 57), (5, 1, 53), (6, 1, 55), (6, 1, 60), (7, 1, 57), (7, 1, 60), (8, 1, 59), (8, 1, 62), (9, 1, 60), (9, 1, 64), (10, 1, 62), (10, 1, 67), (11, 0.22, 64), (11, 0.22, 67)]
    streicher(vor, [(b, d, m, 0.35 + 0.09 * (b - 4)) for b, d, m in mitte], -6, 0.25, 0.15, 1700)
    streicher(vor, [(8, 1, 67, 0.4), (9, 1, 69, 0.55), (9, 1, 72, 0.4), (10, 1, 71, 0.75), (10, 1, 74, 0.7), (11, 0.22, 72, 1.0), (11, 0.22, 79, 0.9)], -8, 0.3, 0.12, 3200)
    vor.spur(inst.floete([(0.4, 0.9, 74, 0.5), (1.3, 0.55, 69, 0.4)], s, l, r, 1.6, 4.6, 0.8), -18, -0.4, -2)
    vor.spur(inst.floete(geste(6, 72, 67, 72, 74) + geste(8.99, 76, 72, 76, 81) + [(11, 0.22, 84, 0.95)], s, l, r, 1.3, 4.6, 0.8), -5.5, -0.25, -8)
    vor.spur(inst.hoerner(geste(4, 62, 57, 62, 64, v=0.5) + geste(8, 67, 62, v=0.65) + geste(10, 71, 67, v=0.8) + [(11, 0.22, 72, 0.95)], s, l, r, 0.8), -6, 0.35, -9)
    # Weiche Trommeln in den Lücken zwischen den Steinen, am Ende ein Wirbel
    puls = [(2, 0.8), (2.4, 0.3), (3.5, 0.3), (3.75, 0.4), (4.75, 0.45), (5.25, 0.4), (5.75, 0.55), (6.75, 0.55), (7.25, 0.5), (7.75, 0.65), (8.25, 0.55), (8.75, 0.7)]
    puls += [(9.125 + 0.25 * i, 0.45 + 0.07 * i) for i in range(9)]
    vor.schlaege([(b, trommel(r, (55, 73.4, 73.4)[i % 3], 0.45, v)) for i, (b, v) in enumerate(puls)], -7, -0.1, -14)

    # Schlussstein: der ganze Akkord steht auf einmal, tief und breit
    akkorde = [(12, 2, (50, 57, 62, 66)), (14, 0.5, (50, 55, 59, 62)), (14.5, 0.5, (52, 57, 61, 64)), (15, 3.1, (50, 57, 62, 66))]
    streicher(nach, [(b, d, m - t, 0.9) for b, d, m in ((12, 2, 38), (14, 0.5, 43), (14.5, 0.5, 45), (15, 3.1, 38)) for t in (0, 12)], -2, 0.03, 0.9, 1400)
    streicher(nach, [(b, d, m, 0.8) for b, d, a in akkorde for m in a], 0, 0.04, 0.9, 2900, -8, 6)
    # Mit dem Licht das Thema: Hörner, Geigen in Oktaven, Flöte. Es landet auf der großen Terz, zuletzt hebt sich noch die Quinte.
    thema = geste(13, 74, 69, 74, 76, v=0.75) + [(15, 3, 78, 0.95)]
    streicher(nach, [(12, 1, 69, 0.9), (12, 1, 74, 0.8), (12, 1, 78, 0.5)] + thema + [(b, d, m - 12, v) for b, d, m, v in thema] + [(16, 2, 81, 0.6), (16, 2, 86, 0.3)], 0, 0.06, 0.9, 4200, -7, 6)
    nach.spur(inst.hoerner([(12.02, 0.98, 62, 0.8)] + [(b, d, m - 12, v) for b, d, m, v in thema], s, l, r, 0.95), -3.5, -0.4, -7)
    nach.spur(inst.hoerner([(12.02, 1.98, 54, 0.75), (14, 0.5, 55, 0.7), (14.5, 0.5, 57, 0.75), (15, 3, 57, 0.8)], s, l, r, 0.85), -6, 0.4, -7)
    nach.spur(inst.floete(thema[:-1] + [(15, 1, 78, 0.8), (16, 2, 81, 0.75)], s, l, r, 1.2, 4.6, 0.8), -5, 0.15, -7)
    schlaege = [(12, 36.7, 1.0), (12, 73.4, 1.0), (13, 73.4, 0.4), (13.75, 55, 0.35), (14, 73.4, 0.5), (14.5, 55, 0.5), (14.75, 55, 0.45), (15, 73.4, 0.8), (15, 36.7, 0.7), (16, 73.4, 0.35)]
    nach.schlaege([(b, trommel(r, f, 1.0, v)) for b, f, v in schlaege], -3.5, 0, -10)

    n = proben(16)
    bogen = db(verlauf(n, [(0, -6), (1.7, -3), (3.3, 2), (6.5, 2.5), (8.2, 2), (8.5, -0.5), (9.3, 0.5)]))
    tor = verlauf(n, [(0, 1), (9.33, 1), (9.375, 0.3), (9.41, 0.02), (9.5, 0.002), (9.9, 0)])
    x = vor._summe(False)[:n] * (bogen * tor)[:, None] + nach._summe(False)[:n]
    x = hoch(raender(x, 0.002, 1.8), 32)
    x = glocke_eq(verdichten(x * db(-18 - lautheit(x)), -18.0, 1.5, 0.04, 0.3), 260, 0.8, -1.5)
    x = x + hoch(x, 1300, 1) * 0.5
    for _ in range(3):
        x = begrenzen(x * db(-16.0 - lautheit(x)), -2.2)
    return x, 0, 0


STUECKE = {"titel": titel, "pause": pause, "welle": welle, "anfuehrer": anfuehrer, "schluss": schluss, "hochbau": hochbau}
GUETE = 5


def bauen(nur=None):
    """Schreibt die Stücke und gibt je Name (Tempo, Schläge der Schleife) zurück."""
    aus = {}
    for name, f in STUECKE.items():
        if nur and name not in nur:
            continue
        x, tempo, schlaege = f()
        ogg_schreiben(ZIEL / "musik" / f"{name}.ogg", x, GUETE)
        aus[name] = (tempo, schlaege)
    return aus
