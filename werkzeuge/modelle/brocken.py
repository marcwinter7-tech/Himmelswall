"""Alle Brocken aus Stockwerk 1 bis 3. Körperteile: 1/2 Beine, 3/4 Arme, 5 Kopf oder Kiefer, 6 Panzerplatte, 7 Splitter, 8 Augen, 9 Stein in der Hand.
Arten mit eigenem Bewegungssystem (docs/BROCKEN_BEWEGUNG.md) dürfen weitere Nummern vergeben, beim Moosläufer: 6 Brauen, 10 Maul, 11 Zähne.
Die zweite Zahl in UV2 sagt, wie locker ein Punkt sitzt (0 fest, 1 schwingt frei nach): Moos, Gras, Pilze, Blüten."""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from bau import *

FELS, FELS2, FELS_D = '#8f8a86', '#a39a8d', '#5d5a63'
MOOS, MOOS2, MOOS_D = '#6fae3a', '#a5cf4d', '#3f7a34'
LEHM, LEHM2 = '#b07150', '#8a4f3d'
AUGE, DUNKEL = '#fff3b0', '#2a2230'

def augen(m, y, z, ab, r, x0=0, teil=8, wut=18, braue=5):
    for s in (-1, 1):
        o = ort(x0 + s * ab, y, z)
        m.kugel((r * 1.35, r * 1.3, r * .5), DUNKEL, o, fein=2, teil=5, streu=0)
        m.kugel((r, r * .9, r * .55), AUGE, o @ ort(0, -r * .05, r * .3), fein=2, glut=.9, teil=teil, streu=0)
        # Augenbraue aus Stein gibt den grimmigen Blick
        m.kiste((r * 3., r * .95, r * 1.1), FELS_D, o @ ort(0, r * 1.05, r * .35) @ dreh(z=s * wut), fase=r * .25, wackel=r * .12, teil=braue)

def locker(m, ab, fuss, laenge, staerke=1., hoch=1.):
    """Alles, was seit Punkt Nummer ab gebaut wurde, schwingt nach: am Fußpunkt fest, mit dem Abstand immer lockerer."""
    f = fuss.translation if hasattr(fuss, 'translation') else Vector(fuss)
    for i in range(ab, len(m.v)):
        t = min(1., (Vector(m.v[i]) - f).length / laenge)
        m.uv2[i] = (m.uv2[i][0], staerke * t ** hoch)

def pilz(m, o, h, farbe='#d9472f'):
    m.rund(h * .16, h * .12, h * .7, '#f3e6cf', o, ecken=8, fase=0); m.drehteil([(0, h * .55), (h * .5, h * .6), (h * .42, h * .85), (h * .2, h * 1.05), (0, h * 1.1)], farbe, o, ecken=10)

def blume(m, o, h, farbe):
    m.rohr([(0, 0, 0), (h * .1, h * .9, 0)], h * .05, MOOS_D, ecken=5, m=o)
    for i in range(5): m.kugel((h * .2, h * .07, h * .12), farbe, o @ ort(h * .1, h, 0) @ dreh(y=i * 72) @ ort(h * .2, 0, 0), fein=1)
    m.kugel((h * .11, h * .1, h * .11), '#ffd34d', o @ ort(h * .1, h * 1.04, 0), fein=1)

def gras(m, o, h, n=7, farbe=MOOS, farbe2=MOOS2):
    for i in range(n): m.halm(h * m.r.uniform(.6, 1.1), h * .2, farbe, o @ dreh(y=i * 360 / n + m.r.uniform(-20, 20)) @ dreh(x=m.r.uniform(5, 35)), farbe2=farbe2)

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

def baeumchen(m, o, h, teil=0):
    m.rohr([(0, 0, 0), (.08 * h, .3 * h, 0), (0, .55 * h, .03 * h)], [.09 * h, .06 * h, .04 * h], '#7a5238', m=o, teil=teil)
    for x, y, z, r in ((0, .72, 0, .3), (.2, .58, .08, .2), (-.2, .6, -.06, .22), (.02, .92, .04, .2)): m.kugel((r * h, r * h * .85, r * h), MOOS_D, o @ ort(x * h, y * h, z * h), beule=.25, welle=2, fein=2, farbe2=MOOS, teil=teil)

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

def truemmer():
    """Bruchstücke für Besiegte"""
    r = []
    for i in range(4): r.append(Modell('stueck%d' % i, i + 90).fels((.5, .42, .46), '#ffffff', punkte=12 + i, saat=i + 40, streu=0))
    return r

def muenze():
    m = Modell('muenze', 4)
    m.rund(.30, .30, .07, '#f2b632', ort(0, 0, -.035) @ dreh(x=90), ecken=20, fase=.02, glut=.25); m.rund(.23, .23, .1, '#d9941e', ort(0, 0, -.05) @ dreh(x=90), ecken=20, fase=.01, glut=.2)
    m.kiste((.17, .17, .13), '#ffe08a', dreh(z=45), fase=.02, glut=.35)  # kleiner Splitter als Prägung
    return m

if __name__ == '__main__':
    leeren()
    for f, w in ((laeufer, .9), (panzerling, 1.4), (werfer, 1.8), (moosbuckel, 3), (brummfels, 3.5), (huegelkoenig, 4.5)): f().netz(weite=w, boden=0)
    for t in truemmer() + [muenze()]: t.netz(ao=0)
    speichern(sys.argv[-1])
