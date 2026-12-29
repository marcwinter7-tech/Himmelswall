"""Zeichnet alle Symbole der Oberfläche nach assets/bilder/symbole/.
Aufruf: ~/bl/bin/python werkzeuge/bilder/symbole.py [Übersicht.png]"""
import os
import sys
from PIL import Image
import symbole_skills # meldet seine Symbole selbst an
from symbolbasis import *
from zeichner import Bild

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/bilder/symbole")


# --- Oberfläche ---

@symbol
def schloss(b):
    b.linie("M 30 46 L 30 32 Q 30 12 50 12 Q 70 12 70 32 L 70 46", STAHL2, 10)
    b.kasten(16, 44, 68, 48, MESSING2, 8, licht=0.35)
    b.kreis(50, 63, 7, DUNKEL, flach=True, innen=0, umriss=False)
    b.kasten(47, 64, 6, 16, DUNKEL, 2, flach=True, innen=0, umriss=False)


@symbol
def haken(b):
    b.linie("M 16 54 L 40 78 L 86 24", GRUEN, 15)


@symbol
def kreuz(b):
    b.linie("M 22 22 L 78 78", ROT, 15)
    b.linie("M 78 22 L 22 78", ROT, 15, umriss=False)


@symbol
def glocke(b):
    b.kreis(50, 84, 9, MESSING2)
    b.weg("M 50 8 Q 58 8 58 16 Q 78 22 78 50 Q 78 66 92 78 L 8 78 Q 22 66 22 50 Q 22 22 42 16 Q 42 8 50 8 Z", MESSING, licht=0.45)


@symbol
def sanduhr(b):
    b.weg("M 26 14 L 74 14 Q 74 38 56 50 Q 74 62 74 86 L 26 86 Q 26 62 44 50 Q 26 38 26 14 Z", "#cfe6ee", licht=0.4)
    b.weg("M 34 30 L 66 30 Q 60 42 50 47 Q 40 42 34 30 Z", MESSING, flach=True, innen=0, umriss=False)
    b.weg("M 31 82 Q 34 66 50 62 Q 66 66 69 82 Z", MESSING, flach=True, innen=0, umriss=False)
    b.kasten(18, 6, 64, 11, HOLZ, 4)
    b.kasten(18, 83, 64, 11, HOLZ, 4)


@symbol
def brocken(b):
    b.weg("M 14 90 Q 2 62 16 40 Q 26 16 54 16 Q 82 18 90 46 Q 98 72 84 90 Z", STEIN2, licht=0.3)
    b.weg("M 10 52 Q 10 26 34 16 Q 56 6 78 20 Q 94 34 90 52 Q 80 40 70 48 Q 60 34 48 44 Q 34 34 26 48 Q 16 42 10 52 Z", "#6fae3a", licht=0.35)
    b.kreis(36, 62, 7, GLUT, flach=True)
    b.kreis(64, 62, 7, GLUT, flach=True)
    b.linie("M 38 79 Q 50 73 62 79", DUNKEL, 4.5, umriss=False)


@symbol
def anfuehrer(b):
    with b.gruppe(50, 92, 0, 0.86):
        brocken(b)
    b.vieleck([(24, 32), (17, 6), (37, 17), (50, 1), (63, 17), (83, 6), (76, 32)], MESSING, licht=0.45)


@symbol
def person(b):
    b.weg("M 10 94 Q 10 58 50 58 Q 90 58 90 94 Z", CREME)
    b.kreis(50, 32, 24, CREME, licht=0.3)


@symbol
def kopieren(b):
    b.kasten(10, 8, 56, 66, "#d8c6a4", 6)
    b.kasten(32, 26, 56, 66, CREME, 6, licht=0.3)
    for y in (44, 58, 72):
        b.linie(f"M 44 {y} L 76 {y}", HOLZ2, 4, umriss=False)


@symbol
def tonne(b):
    b.weg("M 20 30 L 80 30 L 74 94 L 26 94 Z", STAHL2, licht=0.3)
    b.kasten(12, 18, 76, 14, STAHL, 4, licht=0.4)
    b.kasten(38, 8, 24, 11, STAHL2, 3)
    for x in (38, 50, 62):
        b.linie(f"M {x} 44 L {x} 82", DUNKEL, 4, umriss=False)


@symbol
def zahnrad(b):
    for i in range(8):
        b.drehen(50, 50, i * 45)
        b.kasten(41, 3, 18, 20, STAHL, 3, flach=True, innen=0)
    b.drehen(0, 0, None)
    b.kreis(50, 50, 36, STAHL, licht=0.45, innen=0)
    b.kreis(50, 50, 14, DUNKEL, flach=True)


@symbol
def pfeil_hoch(b):
    b.vieleck([(50, 6), (92, 50), (68, 50), (68, 92), (32, 92), (32, 50), (8, 50)], GRUEN, licht=0.4)


@symbol
def schwachstelle(b):
    b.stern(50, 50, 47, 34, 8, ORANGE, licht=0.4)
    b.kreis(50, 50, 20, "#ffe9a0", flach=True, innen=0, umriss=False)


@symbol
def benommen(b):
    b.linie("M 50 50 Q 58 42 62 52 Q 64 68 46 68 Q 26 66 28 46 Q 32 22 56 24 Q 84 28 82 58 Q 78 90 46 88", VIOLETT, 9)
    b.stern(20, 20, 13, 5, 5, GLUT, flach=True)
    b.stern(86, 14, 11, 4.4, 5, GLUT, flach=True)


if __name__ == "__main__":
    os.makedirs(ZIEL, exist_ok=True)
    alle = []
    for name, f in symbole.items():
        b = Bild()
        f(b)
        im = b.bild(128)
        im.save(os.path.join(ZIEL, name + ".png"))
        alle.append((name, im))
    if len(sys.argv) > 1:
        spalten = 11
        bogen_ = Image.new("RGB", (spalten * 150, (len(alle) + spalten - 1) // spalten * 150), "#5b3d28")
        for i, (n, im) in enumerate(alle):
            bogen_.paste(im, (i % spalten * 150 + 11, i // spalten * 150 + 11), im)
        bogen_.save(sys.argv[1])
    print(len(alle), "Symbole")
