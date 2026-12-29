"""Die Symbole im Skilltree: Bereiche und die Skills der ersten Stockwerke. Wird von symbole.py mitgezeichnet."""
import math
from symbolbasis import *


# --- Die Bereiche des Skilltrees ---

@symbol
def schuetze(b):
    b.kreis(46, 54, 40, ROT, licht=0.3)
    b.kreis(46, 54, 28, CREME, flach=True, innen=0, umriss=False)
    b.kreis(46, 54, 16, ROT, flach=True, innen=0, umriss=False)
    pfeil(b, 69, 31, 66, 135)


@symbol
def zerstoerer(b):
    b.stern(50, 52, 48, 27, 9, ROT, dreh=-80)
    b.stern(50, 52, 34, 20, 9, ORANGE, dreh=-70, flach=True, innen=0)
    b.stern(50, 52, 18, 11, 8, "#fff0a8", flach=True, innen=0)


@symbol
def baumeister(b):
    b.drehen(50, 50, -45)
    b.kasten(45, 32, 10, 62, HOLZ, 4)
    b.kasten(28, 8, 44, 25, STAHL, 4, licht=0.5)
    b.drehen(50, 50, 45)
    b.linie("M 50 60 L 50 45", STAHL2, 7)
    b.vieleck([(50, 2), (66, 40), (50, 48), (34, 40)], STAHL, licht=0.5)
    b.kasten(44, 60, 12, 33, ROT, 5)
    b.drehen(0, 0, None)


@symbol
def boegen(b):
    with b.gruppe(50, 50, -45):
        bogen(b)


@symbol
def kugeln(b):
    for x, y in [(22, 12), (50, 4), (78, 12)]:
        b.weg(f"M {x - 11} {y + 34} Q {x - 11} {y + 8} {x} {y} Q {x + 11} {y + 8} {x + 11} {y + 34} Z", "#e08a4a", licht=0.35)
        b.kasten(x - 12, y + 32, 24, 42, MESSING, 2, licht=0.4)
        b.kasten(x - 14, y + 72, 28, 9, MESSING2, 2)


@symbol
def boeller(b):
    b.linie("M 62 28 Q 70 8 84 14", CREME, 5)
    b.kreis(44, 60, 34, "#4b4566", licht=0.35)
    b.drehen(62, 34, 38)
    b.kasten(52, 24, 20, 14, STAHL2, 3)
    b.drehen(0, 0, None)
    b.stern(86, 15, 13, 5.5, 6, GLUT, flach=True)
    b.kreis(33, 48, 7, "#8d87ad", flach=True, innen=0, umriss=False)


@symbol
def faenger(b):
    b.weg("M 8 22 Q 50 2 92 22 Q 88 62 50 92 Q 12 62 8 22 Z", "#4f7f8f")
    for t in ["M 28 15 Q 32 50 50 90", "M 50 12 L 50 90", "M 72 15 Q 68 50 50 90", "M 12 34 Q 50 22 88 34", "M 20 53 Q 50 42 80 53", "M 32 71 Q 50 63 68 71"]:
        b.linie(t, CREME, 3.4, umriss=False)
    for x, y in [(10, 22), (50, 11), (90, 22), (50, 90)]:
        b.kreis(x, y, 7, MESSING, licht=0.4)


@symbol
def elemente(b):
    b.weg("M 40 4 C 44 24 66 34 66 60 C 66 80 54 92 37 92 C 20 92 8 80 8 62 C 8 46 20 42 22 26 C 30 32 32 38 32 44 C 40 34 42 20 40 4 Z", ORANGE, licht=0.3)
    b.weg("M 37 50 C 42 60 52 64 52 75 C 52 84 46 88 37 88 C 28 88 22 83 22 75 C 22 65 33 62 37 50 Z", GLUT, flach=True, innen=0, umriss=False)
    b.weg("M 75 34 C 82 50 94 58 94 72 C 94 84 86 92 75 92 C 64 92 56 84 56 72 C 56 58 68 50 75 34 Z", BLAU, licht=0.5)


@symbol
def risse(b):
    b.weg("M 54 2 L 60 16 L 72 24 L 70 38 L 80 50 L 71 62 L 74 76 L 60 84 L 50 98 L 42 84 L 29 78 L 31 62 L 21 50 L 31 36 L 28 24 L 44 16 Z", VIOLETT, licht=0.4)
    b.weg("M 52 20 L 57 32 L 64 42 L 60 54 L 63 66 L 50 82 L 40 68 L 42 56 L 36 46 L 44 34 Z", TUERKIS, flach=True)
    b.weg("M 51 34 L 55 46 L 52 56 L 50 68 L 46 56 L 47 46 Z", "#eafffb", flach=True, innen=0, umriss=False)
    b.stern(12, 24, 10, 4, 4, TUERKIS, flach=True)
    b.stern(88, 80, 10, 4, 4, VIOLETT, flach=True)


@symbol
def rufe(b):
    b.weg("M 10 40 Q 8 34 14 33 C 40 34 50 26 62 8 Q 70 0 78 10 C 96 32 96 58 84 78 Q 78 86 70 80 C 58 68 46 62 20 62 Q 14 62 13 56 Z", MESSING, licht=0.45)
    b.kreis(76, 44, 13, MESSING2, ry=33)
    b.kreis(77, 44, 7, DUNKEL, ry=25, flach=True, innen=0)
    b.weg("M 26 62 L 40 62 L 38 92 Q 32 97 26 92 Z", ROT)


@symbol
def tuerme(b):
    with b.gruppe(50, 50, 0, 0.6, -28, -6):
        turm(b)
    with b.gruppe(50, 50, 0, 0.78, 14, 10):
        turm(b)


@symbol
def verbindungen(b):
    b.linie("M 24 72 L 50 24 L 78 66 Z", MESSING, 5)
    b.kreis(24, 72, 16, BLAU, licht=0.4)
    b.kreis(50, 24, 16, TUERKIS, licht=0.4)
    b.kreis(78, 68, 16, VIOLETT, licht=0.4)


# --- Einzelne Skills ---

@symbol
def zwei_finger(b):
    pfeil(b, 40, 42, 84, -45)
    pfeil(b, 62, 60, 84, -45)


@symbol
def zittern_verboten(b):
    b.linie("M 8 24 L 92 24", TUERKIS, 4)
    b.linie("M 8 76 L 92 76", TUERKIS, 4)
    pfeil(b, 50, 50, 88, 0, dick=7)


@symbol
def splitterpfeil(b):
    pfeil(b, 32, 68, 68, -45)
    for x, y, g in [(74, 58, 100), (42, 24, -30), (82, 18, 45), (88, 40, 70), (62, 10, 10)]:
        b.drehen(x, y, g)
        b.vieleck([(x - 5, y + 8), (x, y - 10), (x + 6, y + 7)], ORANGE)
        b.drehen(0, 0, None)


@symbol
def groessere_trommel(b):
    b.kreis(50, 50, 44, STAHL, licht=0.5)
    for i in range(6):
        w = math.radians(60 * i - 90)
        b.kreis(50 + 26 * math.cos(w), 50 + 26 * math.sin(w), 9.5, MESSING, licht=0.4)
    b.kreis(50, 50, 7, DUNKEL, flach=True)


@symbol
def beidhaendig(b):
    with b.gruppe(50, 50, -14, 0.74, 14, -16):
        pistole(b)
    with b.gruppe(50, 50, -14, 0.74, -10, 14):
        pistole(b)


@symbol
def querschlaeger(b):
    b.linie("M 10 14 L 44 74 L 76 34", CREME, 5)
    b.kasten(16, 78, 60, 14, STEIN, 4)
    b.drehen(82, 25, 40)
    b.weg("M 73 40 L 73 22 Q 73 10 82 4 Q 91 10 91 22 L 91 40 Z", MESSING, licht=0.4)
    b.drehen(0, 0, None)
    b.stern(44, 74, 13, 6, 6, GLUT, flach=True)


@symbol
def adleraugen(b):
    b.weg("M 4 52 Q 28 20 58 24 Q 84 28 96 48 Q 76 80 48 78 Q 20 76 4 52 Z", CREME, licht=0.3)
    b.kreis(52, 50, 22, ORANGE, flach=True)
    b.kreis(52, 50, 10, UM, flach=True, innen=0, umriss=False)
    b.kreis(45, 42, 5, "#ffffff", flach=True, innen=0, umriss=False)
    b.weg("M 2 36 Q 30 4 72 12 Q 88 16 98 30 Q 60 16 2 36 Z", HOLZ2)


@symbol
def pfeilhagel(b):
    pfeil(b, 24, 40, 62, 90)
    pfeil(b, 76, 36, 62, 90)
    pfeil(b, 50, 60, 66, 90)


@symbol
def schnelle_finger(b):
    b.kreis(56, 54, 38, CREME, licht=0.4)
    b.kasten(49, 3, 14, 12, MESSING, 3)
    b.linie("M 56 54 L 56 30", DUNKEL, 6, umriss=False)
    b.linie("M 56 54 L 74 62", ROT, 5, umriss=False)
    b.linie("M 4 38 L 22 38", TUERKIS, 5)
    b.linie("M 0 56 L 14 56", TUERKIS, 5)
    b.linie("M 6 74 L 22 74", TUERKIS, 5)


@symbol
def ruhige_hand(b):
    b.kreis(50, 50, 36, "#e9dcc4", licht=0.3)
    b.kreis(50, 50, 24, STAHL2, flach=True)
    for x1, y1, x2, y2 in [(50, 4, 50, 34), (50, 66, 50, 96), (4, 50, 34, 50), (66, 50, 96, 50)]:
        b.linie(f"M {x1} {y1} L {x2} {y2}", ROT, 5.5)
    b.kreis(50, 50, 6, GLUT, flach=True)


@symbol
def volles_magazin(b):
    b.weg("M 22 6 L 66 6 Q 66 50 84 88 L 40 96 Q 22 60 22 6 Z", STAHL2, licht=0.35)
    for i, (x, y) in enumerate([(32, 16), (33, 34), (36, 52), (42, 70)]):
        b.kasten(x, y, 30, 11, MESSING, 4, flach=True)


@symbol
def dicke_luft(b):
    b.weg("M 22 80 Q 2 78 6 58 Q 6 44 20 42 Q 20 18 44 16 Q 60 4 74 20 Q 92 24 88 44 Q 100 56 90 70 Q 80 84 64 78 Q 44 92 22 80 Z", "#c9a4a0", licht=0.4)
    b.stern(50, 50, 24, 13, 8, ORANGE, flach=True)
    b.stern(50, 50, 11, 6, 8, "#fff0a8", flach=True, innen=0, umriss=False)


@symbol
def brandsatz(b):
    b.weg("M 52 2 C 58 26 88 36 88 64 C 88 84 72 96 50 96 C 28 96 12 82 12 62 C 12 44 26 38 28 20 C 38 28 42 34 42 42 C 52 32 56 18 52 2 Z", ROT, licht=0.3)
    b.weg("M 52 32 C 56 46 74 52 74 70 C 74 84 64 90 50 90 C 36 90 27 82 27 70 C 27 58 36 56 39 46 C 43 50 45 52 46 56 C 52 50 54 42 52 32 Z", ORANGE, flach=True, innen=0, umriss=False)
    b.weg("M 50 60 C 53 68 62 70 62 78 C 62 86 57 89 50 89 C 43 89 38 85 38 78 C 38 71 47 69 50 60 Z", GLUT, flach=True, innen=0, umriss=False)


@symbol
def wucht(b):
    b.stern(26, 50, 26, 13, 8, ORANGE, licht=0.3)
    for x, h in [(52, 22), (68, 32), (84, 42)]:
        b.linie(f"M {x} {50 - h} Q {x + 12} 50 {x} {50 + h}", CREME, 7)


@symbol
def gute_schule(b):
    b.weg("M 26 52 L 26 74 Q 50 90 74 74 L 74 52 Z", "#4b4566")
    b.vieleck([(2, 42), (50, 18), (98, 42), (50, 66)], "#6a6290", licht=0.4)
    b.linie("M 50 42 L 84 50 L 84 72", MESSING, 4)
    b.kreis(84, 76, 7, MESSING)


@symbol
def flinke_maurer(b):
    for x, y in [(4, 62), (50, 62), (27, 78), (-18, 78), (72, 78)]:
        x0, x1 = max(x, 4), min(x + 42, 96)
        b.kasten(x0, y, x1 - x0, 15, "#d08058", 2)
    b.drehen(56, 34, 52, 0.95, 0, 8)
    b.linie("M 56 26 L 56 12", STAHL2, 6)
    b.vieleck([(56, 70), (74, 30), (56, 24), (38, 30)], STAHL, licht=0.5)
    b.kasten(50, -14, 12, 28, HOLZ, 5)
    b.drehen(0, 0, None)


@symbol
def sparfuchs(b):
    b.weg("M 34 28 L 66 28 C 92 50 98 92 72 92 L 28 92 C 2 92 8 50 34 28 Z", HOLZ, licht=0.35)
    b.weg("M 30 8 Q 40 14 50 8 Q 60 14 70 8 L 65 28 L 35 28 Z", HOLZ)
    b.linie("M 32 29 L 68 29", ROT, 7)
    b.kreis(50, 62, 17, MESSING, licht=0.45)
