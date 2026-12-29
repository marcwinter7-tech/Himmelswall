"""Was mehrere Brocken gemeinsam haben: Farben, Augen, Bewuchs. Wer nur für eine Art etwas braucht, baut es in deren Datei."""
import sys, os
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

def baeumchen(m, o, h, teil=0):
    m.rohr([(0, 0, 0), (.08 * h, .3 * h, 0), (0, .55 * h, .03 * h)], [.09 * h, .06 * h, .04 * h], '#7a5238', m=o, teil=teil)
    for x, y, z, r in ((0, .72, 0, .3), (.2, .58, .08, .2), (-.2, .6, -.06, .22), (.02, .92, .04, .2)): m.kugel((r * h, r * h * .85, r * h), MOOS_D, o @ ort(x * h, y * h, z * h), beule=.25, welle=2, fein=2, farbe2=MOOS, teil=teil)
