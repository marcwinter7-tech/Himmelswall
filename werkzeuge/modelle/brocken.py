"""Baut assets/modelle/brocken.glb: alle Brocken aus Stockwerk 1 bis 3, Bruchstücke und Münze. Aufruf: python3 werkzeuge/modelle/brocken.py assets/modelle/brocken.glb
Jede Art steht in ihrer eigenen Datei (brocken_ART.py), Gemeinsames in brocken_teile.py. So können mehrere gleichzeitig an verschiedenen Arten bauen.
In UV2 steht je Punkt: zuerst die Nummer des Körperteils, dann wie locker er sitzt (0 fest, 1 schwingt frei nach): Moos, Gras, Pilze, Blüten.
Wie die Nummern sich bewegen, bestimmt der Shader der Art, siehe docs/BROCKEN_BEWEGUNG.md."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from bau import *
from brocken_laeufer import laeufer
from brocken_panzerling import panzerling
from brocken_werfer import werfer
from brocken_anfuehrer import moosbuckel, brummfels, huegelkoenig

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
