"""Schattenrisse der Türme, die noch kommen. Wird von umrisse.py mitgezeichnet."""

W = "#ffffff"
umrisse = {}


def umriss(f):
    umrisse[f.__name__] = f
    return f


# --- Türme: gemeinsamer Unterbau, eigener Aufsatz ---
def unterbau(b, y=56, breit=20):
    b.vieleck([(50 - breit, y), (50 + breit, y), (50 + breit + 7, 97), (50 - breit - 7, 97)], W)
    b.kasten(50 - breit - 8, y - 11, breit * 2 + 16, 9, W, 2)


@umriss
def trommelturm(b):
    unterbau(b)
    b.kasten(30, 16, 40, 26, W, 4)
    b.kreis(50, 14, 20, W, ry=6)
    b.linie("M 16 6 L 32 12", W, 4)
    b.linie("M 84 6 L 68 12", W, 4)


@umriss
def netzturm(b):
    unterbau(b)
    b.weg("M 44 43 L 44 34 L 56 34 L 56 43 Z", W)
    for t in ["M 50 36 L 16 8", "M 50 36 L 38 2", "M 50 36 L 62 2", "M 50 36 L 84 8", "M 28 20 Q 50 8 72 20"]:
        b.linie(t, W, 3.4)
    for x, y in [(15, 8), (38, 2), (62, 2), (85, 8)]:
        b.kreis(x, y, 5.5, W)


@umriss
def boellerturm(b):
    unterbau(b)
    b.drehen(50, 34, -28)
    b.weg("M 26 24 L 66 20 L 76 16 L 76 46 L 66 42 L 26 40 Q 18 32 26 24 Z", W)
    b.drehen(0, 0, None)
    b.kreis(46, 36, 6, W)


@umriss
def oelturm(b):
    unterbau(b)
    b.drehen(50, 28, 28)
    b.weg("M 30 12 L 70 12 L 66 40 L 34 40 Z", W)
    b.drehen(0, 0, None)
    b.weg("M 76 28 Q 92 34 88 58 Q 86 68 82 58 Q 84 42 74 38 Z", W)


@umriss
def frostturm(b):
    unterbau(b)
    for g in (0, 60, 120):
        b.drehen(50, 22, g)
        b.linie("M 50 2 L 50 42", W, 5)
        b.linie("M 44 6 L 50 12 L 56 6", W, 3)
        b.linie("M 44 38 L 50 32 L 56 38", W, 3)
    b.drehen(0, 0, None)


@umriss
def falkenturm(b):
    unterbau(b)
    b.weg("M 50 40 Q 40 34 40 22 Q 22 26 4 8 Q 28 10 42 14 Q 46 4 54 6 L 64 12 L 56 15 Q 74 12 97 10 Q 80 28 60 24 Q 60 36 50 40 Z", W)


@umriss
def muenzturm(b):
    unterbau(b)
    b.kreis(50, 21, 21, W)
    b.kreis(50, 21, 14, W)
    b.kasten(47, 13, 6, 16, W, 1)


@umriss
def blitzturm(b):
    unterbau(b)
    b.kasten(47, 14, 6, 30, W, 1)
    b.kreis(50, 12, 10, W)
    b.vieleck([(20, 4), (34, 10), (26, 18), (36, 22), (14, 38), (20, 24), (12, 20)], W)
    b.vieleck([(80, 4), (66, 10), (74, 18), (64, 22), (86, 38), (80, 24), (88, 20)], W)


@umriss
def magnetturm(b):
    unterbau(b)
    b.weg("M 26 4 L 38 4 L 38 20 Q 38 30 50 30 Q 62 30 62 20 L 62 4 L 74 4 L 74 20 Q 74 43 50 43 Q 26 43 26 20 Z", W)
    b.kasten(24, 2, 16, 8, W, 1)
    b.kasten(60, 2, 16, 8, W, 1)


@umriss
def spiegelturm(b):
    unterbau(b)
    b.vieleck([(50, 0), (74, 22), (50, 44), (26, 22)], W)
    b.vieleck([(50, 10), (63, 22), (50, 34), (37, 22)], W)
    b.linie("M 80 14 L 96 6", W, 3.5)
    b.linie("M 82 26 L 98 30", W, 3.5)


@umriss
def flickturm(b):
    unterbau(b)
    b.drehen(50, 22, 40)
    b.kasten(46, 10, 8, 38, W, 3)
    b.kasten(33, -2, 34, 16, W, 3)
    b.drehen(0, 0, None)


@umriss
def raketenturm(b):
    unterbau(b)
    for x, y in [(32, 10), (50, 0), (68, 10)]:
        b.weg(f"M {x} {y} Q {x + 8} {y + 9} {x + 7} {y + 18} L {x + 7} 42 L {x - 7} 42 L {x - 7} {y + 18} Q {x - 8} {y + 9} {x} {y} Z", W)


@umriss
def portalturm(b):
    unterbau(b)
    b.linie("M 50 4 Q 74 4 74 23 Q 74 41 50 41 Q 26 41 26 23 Q 26 4 50 4 Z", W, 6)
    b.linie("M 50 23 Q 56 16 60 24 Q 60 34 48 33 Q 37 30 39 20 Q 44 11 54 12", W, 3)


@umriss
def sternenturm(b):
    unterbau(b)
    b.stern(50, 22, 25, 10, 5, W)
    b.stern(12, 14, 7, 3, 4, W)
    b.stern(88, 30, 7, 3, 4, W)
