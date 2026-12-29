"""Panzerling. Körperteile: 1/2 Beine, 5 Kopf, 6 Panzerplatte, 7 Splitter, 8 Augen"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from brocken_teile import *

def panzerling():
    m = Modell('panzerling', 8)
    m.fels((1.25, .95, 1.55), FELS2, ort(0, 1.35, -.5), punkte=26, fase=.08, saat=2)
    m.kugel((1.15, .7, 1.25), MOOS_D, ort(0, 1.75, -.9), beule=.25, welle=2, zapfen=.35, farbe2=MOOS)
    # Panzer: drei Reihen überlappender Schieferplatten mit Messingadern
    for r, (z, y, n, w, h) in enumerate(((1.38, 1.72, 5, 60, 1.05), (1.02, 2.2, 5, 66, 1.1), (.42, 2.55, 4, 60, 1.1))):
        for i in range(n):
            a = (i - (n - 1) / 2) * w * 2 / n
            o = ort(0, y, z - .9) @ dreh(y=a) @ ort(0, 0, 1.15) @ dreh(x=-14 - r * 26)
            m.kiste((1.02, h, .3), '#4e5468' if (i + r) % 2 else '#5f667c', o, fase=.09, wackel=.05, unten=.86, teil=6, verlauf=.15)
            m.kiste((.5, .09, .07), '#c98f3c', o @ ort(0, h * .28, .17), fase=.02, teil=6)
    m.fels((.26, .24, .5), '#d9cfb8', ort(0, 1.75, 1.85) @ dreh(x=-40), punkte=10, teil=6)
    for s in (-1, 1): m.fels((.16, .16, .42), '#d9cfb8', ort(s * .8, 1.55, 1.6) @ dreh(x=-30, y=s * 25), punkte=10, teil=6)
    m.fels((.85, .5, .6), FELS, ort(0, .85, .95), punkte=18, teil=5); augen(m, .92, 1.5, .36, .19, wut=22); m.kiste((.7, .1, .12), DUNKEL, ort(0, .62, 1.5), fase=.03, teil=5)
    for s in (-1, 1):
        for z, t in ((.5, 1 if s < 0 else 2), (-1.2, 2 if s < 0 else 1)):
            m.fels((.36, .5, .38), FELS_D, ort(s * 1.02, .58, z), punkte=12, teil=t); m.fels((.44, .2, .5), FELS, ort(s * 1.1, .17, z + .1), punkte=12, teil=t)
    m.kristall(1.15, .34, ort(0, 2.25, -1.7) @ dreh(x=-16)); m.kristall(.75, .22, ort(.42, 2.1, -1.65) @ dreh(x=-14, z=-32)); m.kristall(.7, .2, ort(-.42, 2.1, -1.75) @ dreh(x=-20, z=30)); m.kristall(.5, .16, ort(.1, 2.0, -2.1) @ dreh(x=-50))
    pilz(m, ort(-.85, 2.1, -1.1) @ dreh(z=30), .4, '#e0a030'); gras(m, ort(.8, 2.15, -.9), .5, 7)
    return m
