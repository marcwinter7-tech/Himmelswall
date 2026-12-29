"""Schattenrisse der Waffen und Türme, die noch kommen, nach assets/bilder/umrisse/.
Aufruf: ~/bl/bin/python werkzeuge/bilder/umrisse.py [Übersicht.png]"""
import math
import os
import sys
from PIL import Image
from umrisse_tuerme import W, umriss, umrisse
from zeichner import Bild

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/bilder/umrisse")


def schaft(b, y=50):
    """Gewehrschaft links, Griff und Abzug"""
    b.weg(f"M 2 {y + 6} L 26 {y - 8} L 40 {y - 8} L 40 {y + 8} L 30 {y + 8} L 6 {y + 26} Z", W)
    b.weg(f"M 38 {y + 8} L 48 {y + 8} L 44 {y + 26} L 34 {y + 26} Z", W)


# --- Bögen ---
@umriss
def armbrust(b):
    b.kasten(6, 46, 74, 9, W, 3)
    b.weg("M 4 50 L 4 72 L 14 72 L 24 55 Z", W)
    b.weg("M 70 8 Q 92 26 86 50 Q 92 76 70 92 Q 80 70 76 50 Q 80 30 70 8 Z", W)
    b.linie("M 70 10 L 44 50 L 70 90", W, 2.4)
    b.weg("M 34 55 L 44 55 L 40 72 L 32 72 Z", W)


@umriss
def sturmbogen(b):
    b.weg("M 26 4 Q 74 14 66 50 Q 74 86 26 96 Q 54 76 52 50 Q 54 24 26 4 Z", W)
    b.linie("M 28 8 L 28 92", W, 2.4)
    for y in (32, 50, 68):
        b.linie(f"M 72 {y} Q 80 {y - 9} 86 {y} Q 91 {y + 7} 98 {y - 2}", W, 4)


@umriss
def ballista(b):
    b.weg("M 20 94 L 44 60 L 56 60 L 80 94 L 66 94 L 50 72 L 34 94 Z", W)
    b.weg("M 2 44 Q 26 20 50 40 Q 74 20 98 44 Q 74 34 50 54 Q 26 34 2 44 Z", W)
    b.kasten(45, 14, 10, 56, W, 2)
    b.vieleck([(50, 0), (60, 18), (40, 18)], W)


@umriss
def sternenbogen(b):
    b.weg("M 34 4 Q 80 12 70 50 Q 80 88 34 96 Q 60 76 57 50 Q 60 24 34 4 Z", W)
    b.linie("M 36 8 L 20 50 L 36 92", W, 2.4)
    b.stern(34, 50, 20, 8, 5, W, dreh=0)
    b.stern(86, 20, 9, 3.5, 4, W)
    b.stern(90, 74, 7, 3, 4, W)


# --- Kugeln ---
@umriss
def jagdgewehr(b):
    schaft(b, 54)
    b.kasten(40, 46, 58, 8, W, 2)
    b.kasten(40, 56, 34, 6, W, 2)
    b.kasten(38, 30, 34, 11, W, 4)


@umriss
def schrotflinte(b):
    schaft(b, 52)
    b.kasten(40, 40, 54, 9, W, 2)
    b.kasten(40, 51, 54, 9, W, 2)
    b.kasten(52, 62, 28, 9, W, 4)


@umriss
def kurbelkanone(b):
    for y in (28, 39, 50):
        b.kasten(42, y, 54, 8, W, 2)
    b.kasten(84, 24, 8, 38, W, 2)
    b.kreis(32, 44, 21, W)
    b.linie("M 32 44 L 14 24 L 6 24", W, 6)
    b.vieleck([(30, 66), (40, 66), (62, 96), (50, 96), (36, 78), (22, 96), (10, 96)], W)


@umriss
def schienengewehr(b):
    schaft(b, 54)
    b.kasten(42, 34, 56, 9, W, 1)
    b.kasten(42, 54, 56, 9, W, 1)
    for x in (48, 60, 72, 84):
        b.kasten(x, 44.5, 7, 8, W, 2)


# --- Böller ---
@umriss
def boellerwerfer(b):
    schaft(b, 48)
    b.weg("M 40 32 L 82 28 Q 90 27 98 22 L 98 74 Q 90 68 82 67 L 40 62 Z", W)
    b.kreis(66, 80, 11, W)


@umriss
def klebebombe(b):
    b.weg("M 14 44 Q 8 74 20 76 Q 28 76 30 68 Q 34 96 44 96 Q 54 96 54 74 Q 60 86 67 84 Q 74 80 72 66 Q 82 78 88 68 Q 92 56 86 44 Z", W)
    b.kreis(50, 40, 30, W)
    b.kasten(42, 2, 16, 10, W, 2)


@umriss
def raketenwerfer(b):
    b.kasten(4, 34, 70, 26, W, 5)
    b.weg("M 78 36 L 88 36 Q 98 44 98 47 Q 98 50 88 58 L 78 58 Z", W)
    b.weg("M 28 62 L 40 62 L 36 84 L 26 84 Z", W)
    b.kasten(44, 18, 14, 13, W, 2)
    b.vieleck([(2, 28), (12, 34), (12, 60), (2, 66)], W)


@umriss
def huepfmine(b):
    b.weg("M 12 84 Q 12 62 50 62 Q 88 62 88 84 Z", W)
    b.linie("M 50 58 L 36 50 L 64 42 L 36 34 L 50 27", W, 5)
    b.kreis(50, 16, 13, W)
    b.kasten(6, 87, 88, 8, W, 3)


@umriss
def sonnenwerfer(b):
    schaft(b, 58)
    b.kasten(40, 46, 26, 20, W, 4)
    b.kreis(80, 42, 13, W)
    for i in range(9):
        w = math.radians(i * 40)
        b.linie(f"M {80 + 18 * math.cos(w):.1f} {42 + 18 * math.sin(w):.1f} L {80 + 23 * math.cos(w):.1f} {42 + 23 * math.sin(w):.1f}", W, 4)


# --- Fänger ---
@umriss
def wurfnetz(b):
    for t in ["M 50 6 Q 14 30 10 80", "M 50 6 Q 38 44 36 88", "M 50 6 Q 62 44 64 88", "M 50 6 Q 86 30 90 80", "M 26 32 Q 50 42 74 32", "M 15 56 Q 50 70 85 56"]:
        b.linie(t, W, 4)
    for x, y in [(50, 7), (10, 82), (36, 90), (64, 90), (90, 82)]:
        b.kreis(x, y, 7, W)


@umriss
def klingenscheibe(b):
    for i in range(6):
        b.drehen(50, 50, i * 60)
        b.weg("M 40 24 Q 58 -4 74 14 Q 62 18 60 28 Z", W)
    b.drehen(0, 0, None)
    b.kreis(50, 50, 27, W)
    b.kreis(50, 50, 9, W)


@umriss
def harpune(b):
    b.linie("M 34 66 L 78 22", W, 6)
    b.vieleck([(98, 2), (90, 32), (80, 20), (68, 10)], W)
    b.linie("M 32 68 Q 8 60 10 80 Q 14 98 32 90 Q 48 80 34 74", W, 4)
    b.kreis(32, 68, 7, W)


@umriss
def schallhorn(b):
    b.weg("M 6 54 Q 40 52 60 24 L 70 80 Q 44 62 8 64 Z", W)
    b.kreis(66, 52, 7, W, ry=30)
    b.linie("M 80 34 Q 88 52 82 70", W, 4)
    b.linie("M 90 24 Q 102 52 92 80", W, 4)


@umriss
def schwerkraftwerfer(b):
    schaft(b, 58)
    b.kasten(40, 48, 20, 20, W, 4)
    b.weg("M 60 50 Q 66 26 92 22 L 94 30 Q 74 36 70 54 Z", W)
    b.weg("M 60 64 Q 66 88 92 90 L 94 82 Q 74 78 70 62 Z", W)
    b.kreis(88, 56, 10, W)


# --- Elemente ---
@umriss
def flammenwerfer(b):
    schaft(b, 60)
    b.kasten(40, 50, 28, 10, W, 3)
    b.kasten(38, 24, 24, 21, W, 9)
    b.weg("M 70 56 Q 74 38 84 42 Q 82 26 98 18 Q 94 34 99 46 Q 102 70 82 72 Q 72 70 70 56 Z", W)


@umriss
def frostspritze(b):
    schaft(b, 60)
    b.kasten(40, 50, 26, 11, W, 3)
    b.kasten(20, 20, 22, 26, W, 8)
    for g in (0, 60, 120):
        b.drehen(82, 40, g)
        b.linie("M 82 22 L 82 58", W, 4.5)
    b.drehen(0, 0, None)


@umriss
def saeurespritze(b):
    schaft(b, 60)
    b.kasten(40, 50, 28, 11, W, 3)
    b.weg("M 26 46 L 26 30 L 20 30 L 20 22 L 50 22 L 50 30 L 44 30 L 44 46 Z", W)
    b.weg("M 82 40 Q 94 58 94 66 Q 94 78 82 78 Q 70 78 70 66 Q 70 58 82 40 Z", W)
    b.kreis(92, 26, 5, W)
    b.kreis(74, 24, 7, W)


@umriss
def blitzwerfer(b):
    schaft(b, 58)
    b.kasten(40, 47, 22, 18, W, 3)
    for x in (43, 50, 57):
        b.kasten(x - 2, 36, 5, 9, W, 1)
    b.vieleck([(74, 28), (98, 34), (86, 48), (98, 52), (70, 84), (78, 60), (66, 56)], W)


@umriss
def strahlenwerfer(b):
    schaft(b, 58)
    b.kasten(40, 44, 22, 22, W, 5)
    b.vieleck([(64, 48), (76, 40), (76, 70), (64, 62)], W)
    b.linie("M 80 55 L 100 55", W, 7)
    b.linie("M 80 43 L 94 34", W, 3.5)
    b.linie("M 80 67 L 94 76", W, 3.5)


# --- Risse ---
@umriss
def spiegelwerfer(b):
    b.kreis(50, 38, 30, W, ry=36)
    b.linie("M 38 22 L 52 12", W, 0.1)
    b.kasten(44, 76, 12, 22, W, 4)
    b.linie("M 34 40 L 54 18", W, 0.1)
    b.linie("M 40 52 L 64 26", W, 0.1)


@umriss
def zeitblase(b):
    b.kreis(50, 50, 46, W)
    b.kreis(50, 50, 33, W)
    b.linie("M 50 50 L 50 28", W, 0.1)
    b.linie("M 50 50 L 66 58", W, 0.1)


@umriss
def risskanone(b):
    b.weg("M 4 44 L 46 34 L 46 78 L 4 68 Z", W)
    b.kreis(26, 84, 13, W)
    b.weg("M 78 4 L 86 28 L 96 48 L 86 68 L 80 96 L 70 72 L 58 52 L 70 30 Z", W)
    b.weg("M 78 28 L 82 48 L 78 70 L 72 50 Z", W)


@umriss
def dimensionsschere(b):
    b.weg("M 22 6 Q 34 6 58 60 L 50 66 Q 20 24 22 6 Z", W)
    b.weg("M 78 6 Q 66 6 42 60 L 50 66 Q 80 24 78 6 Z", W)
    b.linie("M 34 68 Q 20 66 18 80 Q 20 94 32 92 Q 46 88 42 72 Z", W, 6)
    b.linie("M 66 68 Q 80 66 82 80 Q 80 94 68 92 Q 54 88 58 72 Z", W, 6)
    b.kreis(50, 58, 4, W)


@umriss
def kometenschleuder(b):
    b.weg("M 36 96 L 40 60 Q 14 44 18 14 L 28 14 Q 28 38 50 46 Q 72 38 72 14 L 82 14 Q 86 44 60 60 L 64 96 Z", W)
    b.linie("M 23 16 Q 50 40 77 16", W, 3)
    b.kreis(50, 24, 12, W)
    b.stern(92, 58, 9, 4, 5, W)
    b.stern(10, 70, 7, 3, 5, W)


if __name__ == "__main__":
    os.makedirs(ZIEL, exist_ok=True)
    alle = []
    for name, f in umrisse.items():
        b = Bild()
        f(b)
        im = b.schattenriss(128)
        im.save(os.path.join(ZIEL, name + ".png"))
        alle.append(im)
    if len(sys.argv) > 1:
        spalten = 14
        tafel = Image.new("RGB", (spalten * 134, (len(alle) + spalten - 1) // spalten * 134), "#3a2619")
        for i, im in enumerate(alle):
            tafel.paste(Image.new("RGB", im.size, "#8d6a4c"), (i % spalten * 134 + 3, i // spalten * 134 + 3), im)
        tafel.save(sys.argv[1])
    print(len(alle), "Schattenrisse")
