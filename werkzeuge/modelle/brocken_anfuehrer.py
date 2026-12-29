"""Die drei Anführer: Moosbuckel, Brummfels, Hügelkönig. Körperteile: 1/2 Beine, 3/4 Arme, 5 Kopf oder Kiefer, 6 Panzerplatte, 7 Splitter, 8 Augen"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from brocken_teile import *

def moosbuckel():
    m = Modell('anfuehrer1', 21)
    m.fels((2.5, 2.1, 2.3), FELS, ort(0, 3.1, -.2), punkte=34, fase=.07, saat=6, verlauf=.12)
    m.kugel((2.9, 2.0, 2.7), MOOS, ort(0, 4.2, -.7), beule=.2, welle=2.2, zapfen=.4, fein=4, farbe2=MOOS2)
    m.fels((1.5, 1.15, 1.3), FELS2, ort(0, 4.15, 1.5), punkte=22, saat=11, teil=5); m.kugel((1.6, .7, 1.3), MOOS, ort(0, 5.0, 1.25), beule=.3, zapfen=.55, fein=4, farbe2=MOOS2, teil=5)
    augen(m, 4.4, 2.62, .55, .27, wut=20)
    m.fels((1.35, .5, 1.05), FELS_D, ort(0, 3.1, 1.9), punkte=16, teil=5); m.kiste((1.7, .22, .3), DUNKEL, ort(0, 3.58, 2.55), fase=.06, teil=5)
    for x in (-.6, -.2, .25, .65): m.kiste((.2, .32, .2), '#e9dfc9', ort(x, 3.62, 2.72) @ dreh(z=x * 14), fase=.05, wackel=.02, teil=5)
    for s, t in ((-1, 1), (1, 2)): m.fels((.85, 1.0, .85), FELS_D, ort(s * 1.25, 1.2, -.2), punkte=14, teil=t); m.fels((1.0, .42, 1.2), FELS, ort(s * 1.3, .4, .1), punkte=14, teil=t)
    for s, t in ((-1, 3), (1, 4)):
        m.fels((.75, .75, .75), FELS2, ort(s * 2.6, 4.0, .4), punkte=14, teil=t); m.fels((.6, 1.1, .62), FELS, ort(s * 3.05, 2.6, .7) @ dreh(z=s * 8), punkte=14, teil=t); m.fels((.9, .8, .92), FELS_D, ort(s * 3.15, 1.35, 1.0), punkte=18, teil=t)
        m.kugel((.85, .5, .85), MOOS, ort(s * 2.6, 4.5, .3), beule=.3, zapfen=.5, farbe2=MOOS2, teil=t)
    baeumchen(m, ort(-1.5, 5.4, -1.2) @ dreh(z=14), 2.6); baeumchen(m, ort(1.7, 5.2, -1.4) @ dreh(z=-16), 2.0)
    for x, z, h, f in ((.9, .1, .5, '#fff6ee'), (-.8, .2, .45, '#f7a6c4'), (1.6, -.2, .5, '#f7a6c4'), (-1.9, -.1, .5, '#fff6ee')): blume(m, ort(x, 5.95 - abs(x) * .32, z), h, f)
    pilz(m, ort(-1.0, 5.9, -.4) @ dreh(z=8), .8); pilz(m, ort(1.15, 5.8, -.7) @ dreh(z=-14), .6)
    m.kristall(1.9, .5, ort(0, 5.9, -.5)); m.kristall(1.2, .34, ort(.55, 5.85, -.4) @ dreh(z=-28)); m.kristall(1.1, .3, ort(-.55, 5.85, -.6) @ dreh(z=26)); m.kristall(.9, .26, ort(.1, 5.8, -1.1) @ dreh(x=-34))
    return m

def brummfels():
    m = Modell('anfuehrer2', 34)
    m.fels((2.3, 1.7, 1.7), FELS_D, ort(0, 2.7, 0), punkte=26, saat=3); m.fels((3.1, 2.1, 2.0), '#9a8f88', ort(0, 5.0, 0), punkte=34, fase=.07, saat=12, verlauf=.12)
    for x, y, r in ((-1.9, 5.7, 14), (1.9, 5.7, -14), (0, 6.4, 0)): m.fels((1.5, .5, 1.6), '#b0a596', ort(x, y, .1) @ dreh(z=r), punkte=16)
    m.kugel((3.0, .8, 1.9), MOOS_D, ort(0, 6.5, -.5), beule=.3, zapfen=.5, fein=4, farbe2=MOOS)
    m.fels((1.15, 1.0, 1.05), '#a89c90', ort(0, 6.95, 1.2), punkte=20, saat=8, teil=5); m.kugel((1.2, .5, 1.05), MOOS_D, ort(0, 7.75, 1.0), beule=.3, zapfen=.5, farbe2=MOOS, teil=5)
    augen(m, 7.05, 2.15, .42, .21, wut=24); m.kiste((1.1, .2, .25), DUNKEL, ort(0, 6.4, 2.1), fase=.05, teil=5)
    for x in (-.35, .02, .38): m.kiste((.17, .26, .16), '#e9dfc9', ort(x, 6.44, 2.22), fase=.04, wackel=.02, teil=5)
    for s in (-1, 1): m.fels((.32, .9, .32), '#6d6470', ort(s * .85, 8.1, .8) @ dreh(z=-s * 24), punkte=12, teil=5)
    for s, t in ((-1, 1), (1, 2)): m.fels((1.0, 1.15, 1.0), '#857b7c', ort(s * 1.35, 1.35, 0), punkte=16, teil=t); m.fels((1.2, .5, 1.45), FELS_D, ort(s * 1.4, .48, .2), punkte=16, teil=t)
    for s, t in ((-1, 3), (1, 4)):
        m.fels((1.2, 1.15, 1.15), '#b0a596', ort(s * 3.3, 5.6, .1), punkte=18, teil=t); m.fels((.85, 1.3, .85), '#857b7c', ort(s * 3.75, 4.0, .4) @ dreh(z=s * 6), punkte=16, teil=t)
        m.fels((1.45, 1.35, 1.45), '#9a8f88', ort(s * 3.8, 2.35, .8), punkte=26, teil=t); m.kugel((1.2, .6, 1.15), MOOS_D, ort(s * 3.3, 6.4, 0), beule=.3, zapfen=.5, farbe2=MOOS, teil=t)
        for i in range(3): m.fels((.42, .38, .4), '#b0a596', ort(s * 3.8 + (i - 1) * .75, 2.0, 2.05), punkte=10, teil=t)
    m.fels((1.35, 1.35, .5), '#4a4552', ort(0, 5.0, 1.75), punkte=16)
    m.kristall(1.5, .55, ort(0, 4.75, 1.9) @ dreh(x=72)); m.kristall(1.0, .36, ort(.6, 5.3, 1.9) @ dreh(x=62, z=-34)); m.kristall(1.0, .34, ort(-.6, 5.35, 1.9) @ dreh(x=62, z=34)); m.kristall(.8, .28, ort(.45, 4.35, 1.9) @ dreh(x=95, z=-20))
    baeumchen(m, ort(-2.0, 6.9, -.8) @ dreh(z=10), 1.9); gras(m, ort(1.6, 7.1, -.3), 1.0, 9)
    return m

def huegelkoenig():
    m = Modell('anfuehrer3', 55)
    m.fels((3.2, 2.3, 2.6), FELS_D, ort(0, 3.3, -.1), punkte=30, saat=3); m.fels((4.0, 3.1, 3.0), FELS, ort(0, 6.0, -.4), punkte=40, fase=.06, saat=17, verlauf=.12)
    m.kugel((4.5, 2.2, 3.5), MOOS, ort(0, 7.7, -1.0), beule=.2, welle=2.4, zapfen=.35, fein=4, farbe2=MOOS2)
    # Brustplatte: große Felstafel mit goldener Hügellinie, bricht bei halbem Leben weg
    m.kiste((5.2, 4.4, .9), '#525a70', ort(0, 5.3, 2.75) @ dreh(x=-6), fase=.25, wackel=.18, unten=.72, teil=6, verlauf=.15)
    for s in (-1, 1): m.kiste((2.2, 3.2, .8), '#666f88', ort(s * 2.65, 5.7, 2.2) @ dreh(x=-6, y=s * 38), fase=.2, wackel=.14, unten=.8, teil=6)
    # Goldene Hügellinie mit Sonne. Bewusst keine Runen: die haben hierzulande üble Nebenbedeutungen.
    auf = lambda x, y: (x, y, 3.36 - (y - 5.3) * .1)
    m.rohr([auf(x, y) for x, y in ((-1.7, 4.2), (-1.1, 4.9), (-.5, 5.0), (.1, 4.5), (.7, 5.2), (1.2, 5.3), (1.75, 4.5))], .1, '#e0a545', ecken=6, teil=6)
    m.rohr([auf(.1 + .55 * math.cos(i * math.tau / 12), 6.2 + .55 * math.sin(i * math.tau / 12)) for i in range(13)], .09, '#e0a545', ecken=6, teil=6)
    m.fels((2.0, 1.6, 1.7), FELS2, ort(0, 9.2, 1.0), punkte=26, saat=20, teil=5); m.kugel((2.1, .8, 1.75), MOOS, ort(0, 10.45, .6), beule=.28, zapfen=.5, fein=4, farbe2=MOOS2, teil=5)
    augen(m, 9.5, 2.55, .75, .36, wut=22); m.fels((1.75, .6, 1.2), FELS_D, ort(0, 7.95, 1.6), punkte=16, teil=5); m.kiste((2.2, .28, .35), DUNKEL, ort(0, 8.55, 2.45), fase=.07, teil=5)
    for x in (-.85, -.4, .1, .55, .95): m.kiste((.26, .44, .26), '#e9dfc9', ort(x, 8.6, 2.6) @ dreh(z=x * 12), fase=.06, wackel=.03, teil=5)
    m.kugel((1.3, 1.5, .6), MOOS_D, ort(0, 7.2, 2.6), beule=.3, zapfen=.9, farbe2=MOOS, teil=5) # Moosbart
    # Krone aus Hinkelsteinen
    for i in range(9):
        a = i * 40 + 20; h = 1.7 + .5 * math.sin(i * 2.3)
        m.kiste((.62, h, .42), '#b9b2a6' if i % 2 else '#a39a92', ort(0, 10.9, .25) @ dreh(y=a) @ ort(0, h * .3, 1.65) @ dreh(x=9, z=m.r.uniform(-6, 6)), fase=.12, wackel=.07, unten=1.15, teil=5)
    for s, t in ((-1, 1), (1, 2)): m.fels((1.5, 1.6, 1.4), FELS2, ort(s * 1.9, 1.8, -.1), punkte=18, teil=t); m.fels((1.75, .65, 2.0), FELS_D, ort(s * 2.0, .6, .3), punkte=18, teil=t)
    for s, t in ((-1, 3), (1, 4)):
        m.fels((1.6, 1.5, 1.5), FELS2, ort(s * 4.4, 7.2, 0), punkte=20, teil=t); m.fels((1.1, 1.8, 1.1), FELS_D, ort(s * 5.0, 5.0, .5) @ dreh(z=s * 6), punkte=18, teil=t); m.fels((1.8, 1.6, 1.8), FELS, ort(s * 5.0, 2.8, 1.0), punkte=26, teil=t)
        m.kugel((1.75, .9, 1.65), MOOS, ort(s * 4.4, 8.2, -.1), beule=.28, zapfen=.45, fein=4, farbe2=MOOS2, teil=t)
        for i in range(3): m.fels((.5, .48, .5), FELS2, ort(s * 5.0 + (i - 1) * .95, 2.3, 2.55), punkte=10, teil=t)
    baeumchen(m, ort(-2.6, 9.0, -1.4) @ dreh(z=12), 3.4); baeumchen(m, ort(2.9, 8.9, -1.6) @ dreh(z=-12), 2.8); baeumchen(m, ort(4.6, 8.9, -.4), 1.8, 4)
    # Ein altes Hüttchen, das mit aufgewacht ist
    h = ort(-4.5, 9.0, -.2) @ dreh(z=10, y=30); m.kiste((1.1, .9, 1.0), '#e8d3a8', h @ ort(0, .4, 0), fase=.05, teil=3)
    for s in (-1, 1): m.kiste((.95, .12, 1.3), '#b5482f', h @ ort(s * .36, 1.12, 0) @ dreh(z=-s * 42), fase=.03, teil=3)
    m.kiste((.3, .34, .06), '#ffcf6b', h @ ort(0, .45, .5), fase=.02, glut=.6, teil=3)
    m.kristall(2.6, .68, ort(0, 10.9, -.3)); m.kristall(1.7, .45, ort(.7, 10.8, -.2) @ dreh(z=-26)); m.kristall(1.6, .42, ort(-.7, 10.8, -.4) @ dreh(z=26)); m.kristall(1.3, .36, ort(0, 10.8, .5) @ dreh(x=28))
    return m
