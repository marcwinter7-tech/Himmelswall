"""Moosläufer. Körperteile: 1/2 Beine, 3/4 Arme, 6 Brauen, 7 Splitter, 8 Augen, 10 Maul, 11 Zähne. Bewegung: assets/shader/brocken/laeufer.gdshaderinc"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from brocken_teile import *

def laeufer():
    m = Modell('laeufer', 3)
    m.fels((.78, .74, .72), FELS, ort(0, 1.0, 0), punkte=22, fase=.1, verlauf=.12, saat=5)
    # Moosfell wie eine zu große Mütze: oben sitzt es fest, der Rand mit den Zipfeln schlackert
    m.kugel((.9, .56, .84), MOOS, ort(0, 1.5, -.16) @ dreh(x=-16), beule=.22, welle=2.2, zapfen=.5, farbe2=MOOS2, biege=lambda c: .75 * min(1., max(0., (1.72 - c.y) / .75)) ** 1.3)
    m.kugel((.5, .3, .45), MOOS2, ort(-.25, 1.78, .05), beule=.3, welle=2.5, fein=2, biege=lambda c: .3 * min(1., max(0., (c.y - 1.7) / .35)))
    for bau, o, h in ((lambda o: gras(m, o, .4, 6), ort(.35, 1.75, .1), .45), (lambda o: pilz(m, o, .34), ort(-.55, 1.72, -.15) @ dreh(z=22), .38), (lambda o: blume(m, o, .32, '#fff6ee'), ort(.5, 1.72, -.3) @ dreh(z=-20), .36)):
        ab = len(m.v); bau(o); locker(m, ab, o, h)
    augen(m, 1.1, .74, .27, .165, braue=6)
    m.kiste((.5, .1, .16), DUNKEL, ort(0, .72, .7), fase=.04, teil=10); 
    for x in (-.13, .1): m.kiste((.1, .13, .1), '#e9dfc9', ort(x, .74, .77) @ dreh(z=x * 60), fase=.03, teil=11)
    for s, t in ((-1, 1), (1, 2)):
        m.fels((.24, .3, .26), FELS_D, ort(s * .36, .36, 0), punkte=12, teil=t); m.fels((.3, .16, .38), FELS, ort(s * .38, .13, .1), punkte=12, teil=t)
    for s, t in ((-1, 3), (1, 4)):
        m.fels((.17, .28, .18), FELS2, ort(s * .9, .98, .08) @ dreh(z=s * 20), punkte=10, teil=t); m.fels((.25, .25, .26), FELS, ort(s * 1.02, .62, .16), punkte=12, teil=t)
        m.kugel((.2, .13, .2), MOOS, ort(s * .86, 1.24, .05), beule=.3, fein=2, teil=t, biege=lambda c: .35)
    m.kristall(.75, .2, ort(0, 1.72, -.15) @ dreh(x=-12)); m.kristall(.42, .12, ort(.2, 1.76, -.25) @ dreh(x=-20, z=-28)); m.kristall(.36, .1, ort(-.2, 1.74, -.3) @ dreh(x=-25, z=26))
    return m
