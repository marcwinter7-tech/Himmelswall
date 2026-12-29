"""Farben, Sammelstelle und die Dinge, aus denen symbole.py und symbole_skills.py weitere Symbole bauen."""

HOLZ, HOLZ2, MESSING, MESSING2, STEIN, STEIN2 = "#b07c4c", "#7d5434", "#eab04a", "#c98a2e", "#b9b0a2", "#948c88"
CREME, ROT, ROT2, STAHL, STAHL2, DUNKEL = "#f3e6cf", "#d9503f", "#a83636", "#aab4c4", "#6f7a90", "#3c2f45"
ORANGE, GLUT, TUERKIS, VIOLETT, GRUEN, BLAU = "#ff9a2e", "#ffd35a", "#5fe0d0", "#a478ea", "#7fbf4a", "#5aa7e8"
UM = "#1a1221"

symbole = {}


def symbol(f):
    symbole[f.__name__] = f
    return f


def pfeil(b, x, y, laenge, grad, farbe=HOLZ, spitze=STAHL, feder=ROT, dick=5.0):
    """Pfeil mit Mitte (x, y), zeigt bei 0 Grad nach rechts"""
    h = laenge / 2
    b.drehen(x, y, grad)
    b.linie(f"M {x - h + 4} {y} L {x + h - 10} {y}", farbe, dick)
    b.vieleck([(x + h - 15, y - 9), (x + h + 3, y), (x + h - 15, y + 9)], spitze)
    b.vieleck([(x - h - 3, y - 9), (x - h + 10, y - 9), (x - h + 17, y), (x - h + 10, y + 9), (x - h - 3, y + 9), (x - h + 3, y)], feder)
    b.drehen(0, 0, None)


@symbol
def muenze(b):
    b.kreis(50, 50, 43, MESSING2)
    b.kreis(48.5, 48, 36, MESSING, licht=0.5, innen=0)
    b.vieleck([(34, 66), (34, 44), (30, 44), (30, 32), (38, 32), (38, 37), (45, 37), (45, 32), (55, 32), (55, 37), (62, 37), (62, 32), (70, 32), (70, 44), (66, 44), (66, 66)], "#ffdf86", innen=1.6, umriss=True)
    b.weg("M 44 66 L 44 57 Q 50 49 56 57 L 56 66 Z", MESSING2, flach=True, innen=1.4)


@symbol
def skillpunkt(b):
    b.stern(50, 52, 46, 21, 5, TUERKIS, licht=0.6)
    b.stern(49, 51, 20, 9, 5, "#e9fffa", flach=True, innen=0, umriss=False)


@symbol
def stern(b):
    b.stern(50, 52, 46, 21, 5, "#ffc83a", licht=0.6)
    b.stern(49, 51, 20, 9, 5, "#fff3c4", flach=True, innen=0, umriss=False)


@symbol
def bogen(b):
    b.linie("M 26 12 L 26 88", CREME, 2.6)
    b.weg("M 23 8 Q 33 6 40 13 C 62 28 62 72 40 87 Q 33 94 23 92 Q 22 86 29 83 C 50 68 50 32 29 17 Q 22 14 23 8 Z", HOLZ, licht=0.35)
    b.kasten(47, 41, 11, 18, ROT, 3)
    pfeil(b, 54, 50, 78, 0)


@symbol
def pistole(b):
    b.weg("M 27 46 L 47 46 L 43 58 Q 39 82 40 89 L 17 89 Q 14 85 17 78 Q 26 60 27 46 Z", HOLZ, licht=0.3)
    b.weg("M 40 57 Q 56 60 60 47 L 66 47 Q 65 68 43 66 Z", MESSING)
    b.weg("M 12 26 Q 12 20 18 20 L 88 20 L 88 40 L 66 40 Q 62 48 52 48 L 24 48 Q 14 44 12 26 Z", STAHL, licht=0.5)
    b.kasten(84, 16, 10, 28, MESSING, 3)
    b.kreis(48, 34, 10, STAHL2)
    b.kreis(48, 34, 3.4, DUNKEL, flach=True, innen=0)
    b.weg("M 16 20 L 8 10 L 20 10 L 27 20 Z", STAHL2)


@symbol
def turm(b):
    b.vieleck([(27, 44), (73, 44), (79, 92), (21, 92)], STEIN, licht=0.3)
    b.kasten(18, 32, 64, 15, HOLZ, 3)
    b.vieleck([(12, 34), (50, 4), (88, 34)], ROT, licht=0.3)
    b.weg("M 42 92 L 42 74 Q 50 62 58 74 L 58 92 Z", DUNKEL, flach=True)
    b.kasten(32, 54, 14, 7, STEIN2, 2, flach=True, innen=0)
    b.kasten(56, 58, 12, 7, STEIN2, 2, flach=True, innen=0)


@symbol
def amboss(b):
    b.weg("M 34 56 L 66 56 Q 64 70 80 78 L 80 90 L 20 90 L 20 78 Q 36 70 34 56 Z", STAHL2)
    b.weg("M 6 38 Q 22 36 28 30 L 92 30 L 92 42 Q 74 44 70 58 L 34 58 Q 28 46 6 38 Z", STAHL, licht=0.55)
    b.stern(54, 16, 13, 5, 4, GLUT, flach=True)


@symbol
def werkstatt(b):
    for i in range(8):
        b.drehen(42, 56, i * 45)
        b.kasten(34, 17, 16, 18, MESSING, 3, flach=True, innen=0)
    b.drehen(0, 0, None)
    b.kreis(42, 56, 30, MESSING, licht=0.45, innen=0)
    b.kreis(42, 56, 12, DUNKEL, flach=True)
    b.drehen(66, 40, 42)
    b.kasten(61, 30, 10, 58, HOLZ, 4)
    b.kasten(46, 10, 42, 22, STAHL, 5, licht=0.5)
    b.drehen(0, 0, None)


@symbol
def mauer(b):
    zinnen = "M 8 90 L 8 24 L 26 24 L 26 36 L 41 36 L 41 24 L 59 24 L 59 36 L 74 36 L 74 24 L 92 24 L 92 90 Z"
    b.weg(zinnen, STEIN, licht=0.45)
    for x, y, w in [(16, 46, 22), (45, 46, 20), (71, 46, 14), (14, 60, 13), (33, 60, 24), (63, 60, 20), (17, 74, 20), (43, 74, 16), (65, 74, 18)]:
        b.kasten(x, y, w, 9, STEIN2, 2.5, flach=True, innen=0, umriss=False)


@symbol
def mauerkraft(b):
    b.weg("M 50 92 C 20 70 6 52 6 33 C 6 16 18 8 29 8 C 39 8 46 14 50 22 C 54 14 61 8 71 8 C 82 8 94 16 94 33 C 94 52 80 70 50 92 Z", ROT, licht=0.45)
    for x, y, w in [(17, 28, 20), (43, 32, 18), (67, 28, 18), (24, 43, 22), (52, 46, 24), (35, 58, 15), (55, 60, 13)]:
        b.kasten(x, y, w, 8.5, "#f08a6c", 2.5, flach=True, innen=0, umriss=False)


@symbol
def dorf(b):
    b.kasten(66, 14, 12, 26, STEIN2, 2)
    b.vieleck([(18, 48), (82, 48), (82, 90), (18, 90)], "#efe0c0")
    b.vieleck([(6, 52), (50, 12), (94, 52), (84, 58), (16, 58)], ROT, licht=0.35)
    b.weg("M 40 90 L 40 74 Q 50 64 60 74 L 60 90 Z", HOLZ2, flach=True)
    b.kasten(24, 65, 11, 12, GLUT, 1.5, flach=True)
    b.kasten(65, 65, 11, 12, GLUT, 1.5, flach=True)
