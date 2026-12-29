"""Werfer. Körperteile: 1/2 Beine, 3/4 Arme, 5 Kopf, 7 Splitter, 8 Augen, 9 Stein in der Hand"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from brocken_teile import *

def werfer():
    m = Modell('werfer', 13)
    m.fels((1.05, .8, .85), LEHM2, ort(0, 1.55, 0), punkte=20, saat=4); m.fels((1.35, 1.1, .95), LEHM, ort(0, 2.75, 0), punkte=24, fase=.08, saat=9, verlauf=.1)
    m.kugel((1.42, .55, 1.0), '#c9a03a', ort(0, 3.45, -.12), beule=.25, welle=2, zapfen=.5, farbe2='#e6c858')  # Herbstmoos
    m.fels((.62, .55, .6), LEHM, ort(0, 4.0, .25), punkte=18, saat=3, teil=5); m.kugel((.7, .32, .66), '#c9a03a', ort(0, 4.42, .15), beule=.3, zapfen=.5, farbe2='#e6c858', teil=5)
    augen(m, 4.05, .78, .24, .12, wut=20); m.kiste((.5, .1, .14), DUNKEL, ort(0, 3.7, .78), fase=.03, teil=5)
    for s in (-1, 1): m.rohr([(s * .35, 4.5, .1), (s * .7, 4.95, 0), (s * .62, 5.35, .1)], [.11, .08, .02], '#6b4a35', teil=5); m.rohr([(s * .62, 4.85, .02), (s * .98, 5.1, .1)], [.06, .015], '#6b4a35', teil=5)
    for s, t in ((-1, 1), (1, 2)): m.fels((.4, .62, .42), LEHM2, ort(s * .58, .75, 0), punkte=12, teil=t); m.fels((.5, .24, .62), LEHM, ort(s * .62, .22, .12), punkte=12, teil=t)
    # Linker Arm normal, rechter Arm riesig mit Wurfstein
    m.fels((.32, .6, .34), LEHM2, ort(-1.5, 2.55, .1) @ dreh(z=-18), punkte=12, teil=3); m.fels((.4, .45, .42), LEHM, ort(-1.72, 1.75, .25), punkte=12, teil=3)
    m.fels((.6, .6, .6), LEHM, ort(1.5, 3.2, 0), punkte=14, teil=4); m.fels((.48, .85, .5), LEHM2, ort(1.85, 2.3, .15) @ dreh(z=14), punkte=14, teil=4); m.fels((.68, .62, .7), LEHM, ort(2.0, 1.35, .35), punkte=16, teil=4)
    m.fels((.72, .66, .7), FELS, ort(2.1, .75, .6), punkte=16, teil=9); m.kugel((.5, .3, .5), MOOS, ort(2.1, 1.1, .5), beule=.3, fein=2, teil=9)
    m.kristall(.75, .3, ort(0, 2.45, .95) @ dreh(x=68)); m.kristall(.5, .2, ort(.32, 2.7, .9) @ dreh(x=60, z=-30)); m.kristall(.45, .18, ort(-.3, 2.3, .9) @ dreh(x=80, z=30))
    pilz(m, ort(-1.0, 3.75, -.2) @ dreh(z=25), .5, '#8c4fb0'); pilz(m, ort(-.75, 3.85, -.45) @ dreh(z=10), .34, '#8c4fb0')
    return m
