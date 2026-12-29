"""Alles, was zur Mauer gehört: Krone, Gesimse, Efeu, Hängehäuser, Treppen, Aufzug, Durchbruch.
Teile an der Wand stehen mit dem Rücken an z = 0 und schauen nach +z."""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from weltteile import *

def krone_boden():
    """12,8 m Laufweg, in x nahtlos wiederholbar, z 0.75 bis 11.2"""
    m = Modell('krone_boden', 4); K = pflaster(m, 12.8, .72, 11.25, 118, saat=6)
    brett(m, (12.8, .04, 10.6), '#574c43', ort(6.4, -.075, 6.0), ohne_boden=True, streu=0)
    r = m.r; r.shuffle(K)
    for i, (x, z) in enumerate(K[:80]):  # Moos und Halme sitzen in den Kreuzungen der Fugen
        if i % 4:
            for _ in range(5): m.kugel((r.uniform(.03, .085), .035, r.uniform(.03, .07)), MOOS_D, ort(x + r.gauss(0, .045), -.03, z + r.gauss(0, .045)) @ dreh(y=r.uniform(0, 180)), fein=1, beule=.4, farbe2='#5d9434', streu=.14)
        else:
            for j in range(6): m.halm(r.uniform(.09, .2), .03, MOOS_D, ort(x, -.05, z) @ dreh(y=j * 62 + r.uniform(0, 40)) @ dreh(x=r.uniform(8, 38)), farbe2='#8fbf4a')
    return m

def bruestung(name, saat):
    """3,2 m Brüstung, Zinne in der Mitte"""
    m = Modell(name, saat); r = m.r
    def reihe(y, h, teile, tief=.8, fase=.045):
        x = -1.6
        for b in teile:
            m.kiste((b - .022, h - .02, tief + r.uniform(-.035, .02)), r.choice(STEIN), ort(x + b / 2, y + h / 2, .4 + r.uniform(-.012, .012)) @ dreh(y=r.uniform(-.5, .5), z=r.uniform(-.4, .4)), fase=fase, wackel=.012, streu=.08); x += b
    for g, o in (((3.2, .78, .66), (0, .31, .4)), ((1.12, 1.1, .6), (0, 1.25, .4))): brett(m, g, '#4a4250', ort(*o), streu=0)  # Mörtelkern
    reihe(-.08, .4, [.95, 1.15, 1.1]); reihe(.32, .33, [.6, 1.0, .9, .7]); reihe(.65, .1, [1.05, 1.1, 1.05], .9, .03)
    for y, h, t in ((.75, .42, [.68, .52]), (1.17, .4, [.5, .7]), (1.57, .2, [1.2])):
        x = -.6
        for b in t:
            m.kiste((b - .018, h - .018, .74 + r.uniform(-.03, .02)), r.choice(STEIN), ort(x + b / 2, y + h / 2, .4) @ dreh(y=r.uniform(-1, 1), z=r.uniform(-.6, .6)), fase=.045, wackel=.014, streu=.08); x += b
    m.kiste((1.34, .18, .92), '#b0a48f', ort(0, 1.86, .4) @ dreh(z=r.uniform(-.8, .8)), fase=.06, wackel=.02, unten=1.)
    [m.kugel((r.uniform(.08, .2), .035, r.uniform(.07, .15)), MOOS_D, ort(r.uniform(-.55, .55), 1.95, r.uniform(.0, .8)), fein=2, beule=.6, farbe2='#5d9434') for _ in range(4)]
    if saat % 2: [m.kugel((r.uniform(.06, .14), .03, r.uniform(.05, .1)), MOOS_D, ort(-1.25 + r.uniform(-.25, .25), .75, r.uniform(.45, .85)), fein=2, beule=.6, farbe2='#5d9434') for _ in range(4)]
    return m

def gelaender():
    """3,2 m Holzgeländer, Pfosten links"""
    m = Modell('gelaender', 9)
    m.kiste((.2, 1.25, .2), HOLZ_D, ort(-1.6, .6, 0), fase=.03, wackel=.008); m.kiste((.28, .09, .28), HOLZ, ort(-1.6, 1.26, 0), fase=.03)
    for y, h in ((1.08, .13), (.62, .1), (.22, .1)): m.kiste((3.2, h, .09), HOLZ, ort(0, y, 0) @ dreh(z=m.r.uniform(-.4, .4)), fase=.02, wackel=.006, streu=.1)
    m.kiste((3.3, .07, .22), HOLZ_H, ort(0, 1.18, 0), fase=.02, wackel=.004)
    balken(m, (-1.5, .25, -.06), (-.1, 1.05, -.06), .08, HOLZ_D); balken(m, (1.5, .25, -.06), (.1, 1.05, -.06), .08, HOLZ_D)
    return m

def krone_fern():
    """12,8 m schlichtes Kronenstück für weit weg, Mitte bei x = 0"""
    m = Modell('krone_fern', 5)
    m.kiste((12.8, .5, 10.6), '#8f8778', ort(0, -.25, 6.0), fase=0)
    for i in range(4):
        x = (i - 1.5) * 3.2; m.kiste((3.16, .84, .8), STEIN[i % 5], ort(x, .33, .4), fase=.05, seg=1); m.kiste((1.2, 1.1, .76), STEIN[(i + 2) % 5], ort(x, 1.3, .4), fase=.06, seg=1); m.kiste((1.34, .18, .92), '#b0a48f', ort(x, 1.86, .4), fase=.05, seg=1)
        brett(m, (.2, 1.3, .2), HOLZ_D, ort(x, .6, 11.5))
    for y in (1.1, .6): brett(m, (12.8, .13, .1), HOLZ, ort(0, y, 11.5))
    return m

def gesims(name, gross):
    """6,4 m Gesims mit Kragsteinen, ragt nach +z aus der Wand, Oberkante y = 0"""
    m = Modell(name, 12 + gross); r = m.r; aus, h = (.62, .55) if gross else (.42, .42); x = -3.2
    for b in (1.5, 1.8, 1.4, 1.7): m.kiste((b - .03, h, aus + .5), r.choice(STEIN), ort(x + b / 2, -h / 2, aus / 2 - .25 + r.uniform(-.02, .02)), fase=.06, wackel=.015, seg=1, streu=.08); x += b
    x = -3.2
    for b in (1.1, 1.3, 1.6, 1.2, 1.2): m.kiste((b - .02, h * .55, aus * .6 + .5), r.choice(STEIN), ort(x + b / 2, -h * 1.27, aus * .3 - .25), fase=.05, wackel=.012, seg=1, streu=.08); x += b
    for i in range(4):
        X = (i - 1.5) * 1.6; q = 1.25 if gross else .7
        m.kiste((.5, q * .55, aus * .95 + .4), r.choice(STEIN), ort(X, -h * 1.5 - q * .27, aus * .45 - .2), fase=.07, seg=1, wackel=.015); m.kiste((.42, q * .5, aus * .5 + .4), r.choice(STEIN), ort(X, -h * 1.5 - q * .75, aus * .22 - .2), fase=.07, seg=1, wackel=.015)
    return m

def mauerblock():
    m = Modell('mauerblock', 3); m.kiste((1, 1, 1), '#ffffff', fase=.09, seg=2, streu=0); return m

def pfeilerkappe():
    m = Modell('pfeilerkappe', 5)
    m.kiste((1.16, .5, 1.16), '#a39a8d', ort(0, .25, 0), fase=.09, seg=2); m.kiste((1.0, .8, 1.0), '#96908f', ort(0, .8, -.08), fase=.3, seg=2, unten=1.05)
    return m

def efeu(name, saat, b, h, n):
    """Blätterteppich an der Wand, wächst nach oben und wird dort dünner"""
    m = Modell(name, saat); r = m.r; ranken = [(r.uniform(-b / 2, b / 2), r.uniform(.45, 1)) for _ in range(9)]; bm = bmesh.new(); far = {}
    for i in range(n):
        x0, hoch = ranken[i % 9]; t = r.random() ** 1.35 * hoch; x = x0 + math.sin(t * 6 + x0 * 3) * .35 + r.gauss(0, .3 * (1.15 - t)); y = t * h + r.uniform(-.1, .1)
        s = r.uniform(.16, .3) * (1.15 - t * .5); a = r.uniform(-.7, .7); kipp = r.uniform(.25, .8); z = r.uniform(.05, .28) * (1.2 - t)
        ax, ay = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a) * math.cos(kipp), -math.cos(a) * math.cos(kipp), math.sin(kipp)))
        c = Vector((x, y, z)); p = [c - ay * s * .55, c + ax * s * .62 + ay * s * .1 - Vector((0, 0, .05)), c + ay * s, c - ax * s * .62 + ay * s * .1 - Vector((0, 0, .05))]
        v = [bm.verts.new(q) for q in p]
        for f in (bm.faces.new((v[0], v[1], v[2])), bm.faces.new((v[0], v[2], v[3]))):
            f.normal_update()
            if f.normal.z < 0: f.normal_flip()
    k = r.uniform(0, 9); m.dazu(bm, MOOS_D, farbe2=MOOS, misch=lambda c, n: .5 + .5 * math.sin(c.x * 23 + c.y * 17 + c.z * 31 + k), biege=lambda c: .3)
    for x0, hoch in ranken[:5]: m.rohr([(x0 + math.sin(t * 6 + x0 * 3) * .35, t * h, .03) for t in [j / 6 * hoch for j in range(7)]], [.05, .045, .04, .035, .03, .02, .01], '#5b4632', ecken=4)
    return m

def haengehaus(name, saat, b, t, h, stock2=False, erker=False):
    """Fachwerkhaus auf Streben, hängt an der Rückwand"""
    m = Modell(name, saat); r = m.r
    for x in (-b * .38, 0, b * .38):  # Streben
        balken(m, (x, -2.3, .1), (x, -.15, t * .9), .24, HOLZ_D); brett(m, (.26, .26, t + .3), HOLZ_D, ort(x, -.18, t / 2)); brett(m, (.3, 2.6, .16), HOLZ_D, ort(x, -1.3, .08))
    brett(m, (b + .5, .14, t + .55), HOLZ, ort(0, .0, t / 2 + .15)); H = h * (2 if stock2 else 1)
    brett(m, (b, H, t), PUTZ, ort(0, H / 2 + .06, t / 2), teil=2, streu=.02)
    for x in (-1, 1):
        for z in (.1, t): brett(m, (.2, H, .2), HOLZ_D, ort(x * b / 2, H / 2 + .06, z))
        balken(m, (x * (b / 2 + .02), .2, t * .15), (x * (b / 2 + .02), h * .95, t * .85), .12, HOLZ_D)
        fenster(m, ort(x * (b / 2 + .01), h * .55, t * .55) @ dreh(y=x * 90), .55, .7, laeden=False)
    for y in [.12, h] + ([H] if stock2 else []): brett(m, (b + .16, .18, .2), HOLZ_D, ort(0, y, t)); [brett(m, (.18, .18, t), HOLZ_D, ort(x * b / 2, y, t / 2)) for x in (-1, 1)]
    for k in range(2 if stock2 else 1):
        y = k * h + h * .55; n = 2 if b > 3 else 1
        for i in range(n):
            x = (i - (n - 1) / 2) * b * .5
            if k == 0 and i == 0 and n == 2: tuer(m, ort(x, .08, t + .02), .85, 1.75)
            else: fenster(m, ort(x, y, t + .02), .75, .85, kasten=True)
        for x in ((-.5, -.28), (.5, .28)): balken(m, (x[0] * b, k * h + .2, t + .03), (x[1] * b, k * h + h * .92, t + .03), .1, HOLZ_D)
    dh = t * .55; ziegeldach(m, b, t, dh, H, ort(0, 0, t / 2), ueber=.4, reihen=4, spalten=max(4, int(b * 1.3)))
    giebel(m, t, dh, H, b / 2, o=ort(0, 0, t / 2))
    # Balkon mit Geländer und Laterne
    for x in (-1, 1): brett(m, (.1, .95, .1), HOLZ_D, ort(x * (b / 2 + .2), .5, t + .36))
    brett(m, (b + .5, .09, .1), HOLZ, ort(0, .95, t + .36)); brett(m, (b + .5, .07, .08), HOLZ, ort(0, .55, t + .36))
    brett(m, (.5, .06, .06), HOLZ_D, ort(b / 2 + .4, H * .9, t)); brett(m, (.24, .32, .24), LICHT, ort(b / 2 + .6, H * .9 - .32, t), glut=1.); brett(m, (.32, .08, .32), EISEN, ort(b / 2 + .6, H * .9 - .14, t))
    m.kiste((.5, 1.2, .5), '#96908f', ort(-b * .28, H + dh * .85, t * .3), fase=.05, seg=1); 
    if erker:
        brett(m, (1.3, 1.5, .8), PUTZ, ort(b * .1, H - .75, t + .4), teil=2); fenster(m, ort(b * .1, H - .7, t + .81), .7, .8); ziegeldach(m, 1.4, .9, .5, H, ort(b * .1, 0, t + .35), ueber=.18, reihen=2, spalten=3)
    return m

def steg():
    """4 m Holzsteg an der Rückwand, Oberkante y = 0"""
    m = Modell('steg', 22)
    for i in range(9): brett(m, (.42, .1, 1.75), HOLZ_H if i % 3 else HOLZ, ort((i - 4) * .444, -.05, 1.0), streu=.1)
    for z in (.4, 1.7): brett(m, (4, .2, .14), HOLZ_D, ort(0, -.2, z))
    for x in (-1, 1): balken(m, (x, -1.7, .05), (x, -.25, 1.65), .16, HOLZ_D); brett(m, (.16, .18, 1.8), HOLZ_D, ort(x, -.3, .95)); brett(m, (.1, 1.05, .1), HOLZ_D, ort(x, .5, 1.78))
    brett(m, (4, .1, .12), HOLZ, ort(0, 1.0, 1.78)); brett(m, (4, .07, .08), HOLZ, ort(0, .55, 1.78)); return m

def treppe():
    """Zickzacktreppe, 6 m hoch, 7 m breit"""
    m = Modell('treppe', 7)
    for k in (0, 1):
        r = 1 if k == 0 else -1
        for i in range(15):
            brett(m, (.42, .09, 1.35), HOLZ_H if i % 2 else HOLZ, ort(r * (-2.6 + 5.2 * i / 14), k * 3 + .2 + 2.8 * i / 14, 1.0), streu=.1)
        for z in (.35, 1.65):
            balken(m, (-r * 2.8, k * 3 + .0, z), (r * 2.8, k * 3 + 2.9, z), (.1, .26), HOLZ_D); 
        balken(m, (-r * 2.8, k * 3 + 1.1, 1.68), (r * 2.8, k * 3 + 4.0, 1.68), .1, HOLZ)
        for i in range(5): x = r * (-2.6 + 5.2 * i / 4); y = k * 3 + .15 + 2.8 * i / 4; brett(m, (.09, 1.05, .09), HOLZ_D, ort(x, y + .5, 1.68))
        brett(m, (1.3, .12, 1.6), HOLZ, ort(r * 3.2, k * 3 + 2.98, .95)); brett(m, (.1, 1.0, 1.6), HOLZ_D, ort(r * 3.82, k * 3 + 3.5, .95))
        balken(m, (r * 3.2, k * 3 + 1.4, .05), (r * 3.2, k * 3 + 2.9, 1.6), .18, HOLZ_D); balken(m, (0, k * 3 + .1, .05), (0, k * 3 + 1.4, 1.5), .16, HOLZ_D)
    return m

def aufzug():
    m = Modell('aufzug_geruest', 8)
    for x in (-1.3, 1.3):
        for z in (.25, 2.6): brett(m, (.22, 6, .22), HOLZ_D, ort(x, 3, z))
        balken(m, (x, .1, .3), (x, 3, 2.6), .12, HOLZ); balken(m, (x, 3, 2.6), (x, 5.9, .3), .12, HOLZ)
    for y in (0.05, 3): brett(m, (2.9, .2, .2), HOLZ, ort(0, y, 2.62)); brett(m, (2.9, .2, .2), HOLZ, ort(0, y, .25)); [brett(m, (.2, .2, 2.5), HOLZ, ort(x, y, 1.4)) for x in (-1.3, 1.3)]
    k = Modell('aufzug_korb', 9); brett(k, (2.2, .16, 1.9), HOLZ, ort(0, 0, 1.4))
    for x in (-1, 1):
        for z in (.5, 2.3): brett(k, (.1, 2.1, .1), HOLZ_D, ort(x, 1.05, z))
        brett(k, (.08, .5, 1.8), HOLZ_H, ort(x, .5, 1.4))
    brett(k, (2.1, .5, .08), HOLZ_H, ort(0, .5, .5)); ziegeldach(k, 2.2, 1.9, .6, 2.1, ort(0, 0, 1.4), ueber=.15, reihen=3, spalten=4); brett(k, (.05, 30, .05), EISEN, ort(0, 17.7, 1.4))
    k.kiste((.7, .7, .7), HOLZ, ort(-.4, .45, 1.2) @ dreh(y=14), fase=.03, seg=1); k.rund(.3, .3, .75, HOLZ_D, ort(.5, .1, 1.7), fase=.03, seg=1); brett(k, (.26, .32, .26), LICHT, ort(.7, 1.75, 2.1), glut=1.)
    w = Modell('aufzug_winde', 10)
    for x in (-1.3, 1.3): balken(w, (x, 0, .3), (x, 2.6, 1.4), .2, HOLZ_D); balken(w, (x, 0, 2.6), (x, 2.6, 1.4), .2, HOLZ_D)
    w.rund(.12, .12, 3.0, EISEN, ort(-1.5, 2.6, 1.4) @ dreh(z=-90), ecken=8, fase=0); w.rund(.75, .75, .3, HOLZ, ort(-.15, 2.6, 1.4) @ dreh(z=-90), ecken=14, fase=.05, seg=1); w.rund(.6, .6, .36, HOLZ_D, ort(-.18, 2.6, 1.4) @ dreh(z=-90), ecken=14, fase=.05, seg=1)
    return [m, k, w]

def fass():
    m = Modell('fass', 11); n = 14
    for i in range(n):
        a = i * math.tau / n; b = (i + .94) * math.tau / n; f = HOLZ if i % 3 else HOLZ_H; pr = [(.33, 0), (.4, .25), (.42, .5), (.4, .75), (.33, 1.0)]; bm = bmesh.new(); L = []
        for R, y in pr: L.append([bm.verts.new((math.cos(w) * R, y, math.sin(w) * R)) for w in (a, b)])
        for x, y in zip(L, L[1:]): bm.faces.new((x[0], y[0], y[1], x[1]))
        bm.normal_update(); m.dazu(bm, f, streu=.09)
    for y, R in ((.13, .385), (.33, .425), (.67, .425), (.87, .385)): m.rund(R, R, .075, EISEN, ort(0, y - .037, 0), ecken=16, fase=.015, seg=1)
    m.rund(.31, .31, .03, HOLZ_H, ort(0, .93, 0), ecken=14, fase=0); [brett(m, (.012, .035, .56), HOLZ_D, ort(x, .955, 0)) for x in (-.15, 0, .15)]
    return m

def kiste():
    m = Modell('kiste', 12)
    m.kiste((.84, .8, .84), HOLZ, ort(0, .42, 0), fase=.02, streu=.04)
    for x in (-1, 1):
        for z in (-1, 1): m.kiste((.13, .86, .13), HOLZ_D, ort(x * .4, .43, z * .4), fase=.02, seg=1)
    for y in (.07, .79):
        for a in range(4): m.kiste((.92, .12, .07), HOLZ_H, dreh(y=a * 90) @ ort(0, y, .43), fase=.018, seg=1)
    for a in range(4): balken(m, dreh(y=a * 90) @ Vector((-.34, .15, .44)), dreh(y=a * 90) @ Vector((.34, .72, .44)), (.1, .05), HOLZ_D)
    for i in range(5): m.kiste((.155, .05, .82), HOLZ if i % 2 else HOLZ_H, ort((i - 2) * .165, .84, 0), fase=.012, seg=1, streu=.09)
    return m

def koecher():
    """Hoher Korb voller Ersatzpfeile"""
    m = Modell('koecher', 14)
    m.rund(.2, .25, .72, '#8a5a38', ecken=14, fase=.03); [m.rund(R, R, .06, '#5e3a28', ort(0, y, 0), ecken=14, fase=.015, seg=1) for y, R in ((.08, .22), (.62, .262))]
    m.kiste((.12, .16, .04), MESSING, ort(0, .5, .245), fase=.01)
    for i in range(13):
        a = i * 2.4; q = .055 * math.sqrt(i); o = ort(math.cos(a) * q, .1, math.sin(a) * q) @ dreh(z=-math.cos(a) * 9 * q / .2, x=math.sin(a) * 9 * q / .2); L = m.r.uniform(1.0, 1.16)
        m.rohr([(0, 0, 0), (0, L, 0)], .011, HOLZ_H, ecken=5, m=o)
        for j in range(3): brett(m, (.004, .17, .05), ROT if i % 3 else CREME, o @ ort(0, L - .12, 0) @ dreh(y=j * 120) @ ort(0, 0, .03))
    return m

def sack():
    m = Modell('sack', 15); m.kugel((.36, .34, .3), '#c9ad7c', ort(0, .28, 0), beule=.22, welle=2); m.kugel((.13, .12, .12), '#c9ad7c', ort(.03, .62, 0), beule=.4, fein=2); m.rohr([(.13 * math.cos(a), .55, .12 * math.sin(a)) for a in [i * math.tau / 10 for i in range(11)]], .022, HOLZ_D, ecken=5); return m

def laterne():
    m = Modell('laterne', 16)
    m.kiste((.34, .22, .34), '#8f8a86', ort(0, .1, 0), fase=.04); m.kiste((.13, 2.5, .13), HOLZ_D, ort(0, 1.35, 0), fase=.025, wackel=.006)
    m.kiste((.72, .1, .1), HOLZ_D, ort(.26, 2.5, 0), fase=.02); balken(m, (0, 2.1, 0), (.42, 2.48, 0), .06, HOLZ_D)
    m.rohr([(.5, 2.46, 0), (.5, 2.34, 0)], .016, EISEN, ecken=5); return laternenkopf(m, ort(.5, 1.92, 0))

def laternenkopf(m, o):
    m.rund(.13, .15, .3, LICHT, o @ ort(0, .04, 0), ecken=6, fase=0, glut=1., streu=0); m.rund(.18, .17, .05, EISEN, o, ecken=6, fase=.012, seg=1); m.rund(.21, .05, .13, EISEN, o @ ort(0, .33, 0), ecken=6, fase=.012, seg=1)
    for i in range(6): a = i * math.tau / 6; m.rohr([(.15 * math.cos(a), .03, .15 * math.sin(a)), (.17 * math.cos(a), .34, .17 * math.sin(a))], .013, EISEN, ecken=4, m=o)
    return m

def wandlaterne():
    m = Modell('wandlaterne', 17); m.kiste((.2, .5, .08), HOLZ_D, ort(0, .2, .02), fase=.02); m.rohr([(0, .35, 0), (0, .45, .3), (0, .3, .45)], .03, EISEN, ecken=6); return laternenkopf(m, ort(0, -.1, .45))

def fahnenmast():
    m = Modell('fahnenmast', 18); m.kiste((.5, .3, .5), '#96908f', ort(0, .12, 0), fase=.06); m.rund(.09, .055, 6.2, HOLZ, ort(0, .2, 0), ecken=10, fase=.02); m.kugel((.13, .16, .13), MESSING, ort(0, 6.5, 0), fein=2, streu=0); [m.rund(.1, .1, .06, EISEN, ort(0, y, 0), ecken=10, fase=.01, seg=1) for y in (.5, 3.3, 6.1)]; return m

def bannerstange():
    m = Modell('bannerstange', 19); m.rund(.07, .07, 2.9, HOLZ_D, ort(-1.45, 0, .32) @ dreh(z=-90), ecken=8, fase=.02)
    for x in (-1, 1): m.kugel((.1, .1, .1), MESSING, ort(x * 1.48, 0, .32), fein=2, streu=0); brett(m, (.1, .1, .4), EISEN, ort(x * 1.1, .06, .15))
    return m

def absperrung():
    """3,2 m breite Barriere quer über den Laufweg"""
    m = Modell('absperrung', 20)
    for x in (-1.4, 1.4):
        for s in (-1, 1): balken(m, (x, 0, s * .5), (x, 1.25, -s * .08), .13, HOLZ_D)
    for y, h in ((1.05, .24), (.6, .2)):
        n = 7
        for i in range(n): m.kiste((3.2 / n + .004, h, .09), ROT if i % 2 else CREME, ort(-1.6 + 3.2 * (i + .5) / n, y, .0), fase=.012, seg=1, streu=.04)
    m.rund(.05, .05, 3.0, HOLZ, ort(-1.5, .3, 0) @ dreh(z=-90), ecken=8, fase=0); return m

def fundament():
    """Leerer Turmplatz: Sockel mit Pflöcken und Seil"""
    m = Modell('fundament', 21); r = m.r
    for i in range(4):
        for j in range(4): m.kiste((.72, .16, .72), r.choice(STEIN[:3]), ort((i - 1.5) * .74, .05, (j - 1.5) * .74), fase=.045, wackel=.015, streu=.09)
    P = [(-1.38, -1.38), (1.38, -1.38), (1.38, 1.38), (-1.38, 1.38)]
    for k, (x, z) in enumerate(P):
        m.kiste((.13, .95, .13), HOLZ_D, ort(x, .5, z) @ dreh(z=r.uniform(-3, 3)), fase=.025); m.kiste((.17, .1, .17), ROT, ort(x, .98, z), fase=.02)
        x2, z2 = P[(k + 1) % 4]; m.rohr([(x + (x2 - x) * t, .82 - .22 * math.sin(t * math.pi), z + (z2 - z) * t) for t in [i / 8 for i in range(9)]], .022, '#c9ad7c', ecken=5)
    for i in range(3): m.kiste((1.5, .1, .24), HOLZ if i % 2 else HOLZ_H, ort(-.35, .2 + i * .1, .3 + .02 * i) @ dreh(y=8 + i * 5), fase=.02, streu=.09)
    for x, z in ((.7, -.5), (.95, -.1), (.55, -.15)): m.kiste((.42, .26, .3), r.choice(STEIN), ort(x, .26, z) @ dreh(y=r.uniform(0, 90)), fase=.045, wackel=.01)
    m.kiste((.4, .26, .3), STEIN[2], ort(.75, .52, -.28) @ dreh(y=20), fase=.045); return m

def loch():
    """Aufgebrochener Rand und Gang durch die 12 m dicke Mauer; Rand der Öffnung wie im Mauerstein-Shader"""
    m = Modell('loch', 30); r = m.r; n = 26; bm = bmesh.new(); ringe = []
    rad = lambda a: 1 + .09 * math.sin(a * 5 + 1) + .06 * math.sin(a * 9)
    for i in range(7):
        z = -.05 + 12.1 * i / 6; q = 1.0 if i in (0, 6) else r.uniform(.84, .95)
        ringe.append([bm.verts.new((math.cos(a) * 5.1 * q * rad(a) * r.uniform(.97, 1.03), max(-.05, 3.6 + math.sin(a) * 4.9 * q * rad(a) * r.uniform(.97, 1.03)), z)) for a in [j * math.tau / n for j in range(n)]])
    for a, b in zip(ringe, ringe[1:]):
        for j in range(n): bm.faces.new((a[j], b[j], b[(j + 1) % n], a[(j + 1) % n]))
    bmesh.ops.split_edges(bm, edges=bm.edges[:]); bm.normal_update()
    bm.faces.ensure_lookup_table()
    if bm.faces[n // 4].normal.y > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:]); bm.normal_update()
    m.dazu(bm, '#5a5358', streu=0, farbe2='#7a7070', misch=lambda c, _: r.random())
    for z, s in ((-.1, -1), (12.1, 1)):
        for j in range(24):
            a = j * math.tau / 24 + r.uniform(-.08, .08); y = 3.6 + math.sin(a) * 5.1 * rad(a)
            if y < .1: continue
            m.kiste((r.uniform(.9, 1.7), r.uniform(.6, 1.0), r.uniform(.7, 1.3)), r.choice(STEIN), ort(math.cos(a) * 5.3 * rad(a), y, z - s * r.uniform(.1, .4)) @ dreh(z=math.degrees(a) + 90 + r.uniform(-25, 25), y=r.uniform(-14, 14), x=r.uniform(-12, 12)), fase=.09, wackel=.05, streu=.09)
    return m

def truemmer(name, saat, n, weit):
    m = Modell(name, saat); r = m.r
    for i in range(n):
        q = r.random() ** .7; a = r.uniform(0, math.tau); s = r.uniform(.35, 1.0) * (1.25 - q * .7); x, z = math.cos(a) * q * weit, math.sin(a) * q * weit * .6; y = (1 - q) * weit * .3
        o = ort(x, y * r.uniform(.2, 1) + s * .2, z) @ dreh(x=r.uniform(-40, 40), y=r.uniform(0, 180), z=r.uniform(-40, 40))
        if i % 3: m.kiste((s * 1.4, s * .8, s), r.choice(STEIN), o, fase=.08, wackel=.05, seg=1, streu=.1)
        else: m.fels((s * .7, s * .55, s * .6), r.choice(STEIN), o, punkte=11, seg=1, streu=.1)
    for i in range(4): balken(m, (r.uniform(-weit, weit) * .6, .1, r.uniform(-1.5, 1.5)), (r.uniform(-weit, weit) * .6, r.uniform(1.2, 2.6), r.uniform(-1, 1)), .22, HOLZ_D)
    return m

# --- Schlussstein: der letzte Stein eines Stockwerks. Körper in drei Fassungen, dazu die Prunkfassung; die Zahl setzt schlussstein.gd aus den Ziffern ---
S_FLAECHE, S_KANTE, S_FELD, S_RUECK = '#d8c7a2', '#fff1d0', '#bba888', '#8c7f70'
GOLD, GOLD_H, GOLD_D, BAND, BAND_H = '#dda63a', '#ffdb7a', '#9a6420', '#48424f', '#736c7c'

def schichten(m, umriss, lagen, deckel, o=Matrix(), rauh=0., rueck=None, glut=0., kerben=(), hart=False):
    """Körper aus Ringen: umriss(e) gibt die Punkte (x, y) gegen den Uhrzeiger, e = nach innen gerückt; lagen = (e, z, Farbe) von hinten nach vorn.
    kerben = Punkte mit abgeschlagener Vorderkante, hart = jede Fläche eben wie mit dem Meißel gehauen"""
    bm = bmesh.new(); n = len(umriss(0)); W = [(m.r.uniform(-rauh, rauh), m.r.uniform(-rauh, rauh), m.r.uniform(-rauh, rauh)) for _ in range(n)]; R, F = [], []
    for e, z, f in lagen:
        vorn = 1. if z > 0 else 0.
        P = umriss(e); Q = umriss(e + .13)
        if kerben and z > .5 and e < .2: P = [q if i in kerben else p for i, (p, q) in enumerate(zip(P, Q))]
        R.append([bm.verts.new((x + w[0], y + w[1], z + w[2] * vorn)) for (x, y), w in zip(P, W)]); F += [f] * n
    for a, b in zip(R, R[1:]):
        for i in range(n): j = (i + 1) % n; bm.faces.new((a[i], a[j], b[j], b[i]))
    mitte = [bm.verts.new(v.co) for v in R[-1]]; F += [deckel] * n; bm.faces.new(mitte)  # eigene Punkte: das Feld bleibt eben
    if rueck: bm.faces.new([bm.verts.new(v.co) for v in R[0]][::-1]); F += [rueck] * n
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); k = len(m.c); fa = bm.verts.layers.int.new('farbe')
    for v, i in zip(bm.verts, range(len(F))): v[fa] = i
    if hart: bmesh.ops.split_edges(bm, edges=bm.edges[:])
    bm.normal_update(); L = [v[fa] for v in bm.verts]; m.dazu(bm, S_FLAECHE, o, streu=0, glut=glut); T = [1 + m.r.uniform(-1, 1) * min(rauh * 2, .07) for _ in F]
    for i, j in enumerate(L): m.c[k + i] = hexf(F[j]) * T[j]
    return m

def vieleck(P, bogen=0.):
    """Umriss aus Eckpunkten, der sich gleichmäßig nach innen rücken lässt"""
    P = [Vector(p) for p in P]; n = len(P)
    def u(e):
        r = []
        for i in range(n):
            a, b = (P[i] - P[i - 1]).normalized(), (P[(i + 1) % n] - P[i]).normalized(); na, nb = Vector((-a.y, a.x)), Vector((-b.y, b.x)); q = na + nb
            r.append(P[i] + q * (e / max(.2, 1 + na.dot(nb))))
        for i in range(n):  # zu kurz gewordene Kanten fallen zu einem Punkt zusammen, statt umzuklappen
            j = (i + 1) % n
            if (r[j] - r[i]).dot(P[j] - P[i]) < 0: r[i] = r[j] = (r[i] + r[j]) / 2
        return r
    return u

def kreis(R, n=24, flach=1.): return lambda e: [((R - e) * math.cos(i * math.tau / n), (R - e) * flach * math.sin(i * math.tau / n)) for i in range(n)]

def niete(m, x, y, z, r=.1, farbe=BAND, hell=BAND_H, ecken=8, hoch=.09):
    return schichten(m, kreis(r, ecken), [(0, 0, farbe), (0, hoch * .4, farbe), (r * .45, hoch, hell)], hell, ort(x, y, z))

def raute(m, x, y, z, b, h, farbe=GOLD, hell=GOLD_H, dunkel=GOLD_D, hoch=.12, glut=0.):
    """Geschliffene Raute: vier Flächen, oben hell, unten dunkel"""
    P = [(b, 0), (0, h), (-b, 0), (0, -h)]
    for i in range(4):
        A, B = P[i], P[(i + 1) % 4]; bm = bmesh.new(); [bm.verts.new(p) for p in ((A[0], A[1], 0), (B[0], B[1], 0), (0, 0, hoch))]; bm.verts.ensure_lookup_table(); bm.faces.new(bm.verts[:]); bm.normal_update()
        m.dazu(bm, (hell, farbe, dunkel, farbe)[(i + 1) % 4] if i != 1 else hell, ort(x, y, z), streu=.02, glut=glut)

def schlussstein(name, saat, fassung):
    """Keilstein 4,6 m hoch, oben breiter, Rücken steckt in der Wand (-z), Ursprung unten Mitte. Ragt rund 1 m vor."""
    m = Modell(name, saat); r = m.r; gross = fassung == 'gross'; B0, B1, H = 2.86, 3.62, 4.2; breit = lambda y: B0 + (B1 - B0) * y / H; c = .2
    P = [(x, 0) for x in (-B0 + c, -1.6, -.4, .9, 1.9, B0 - c)] + [(breit(y), y) for y in (c, 1.1, 1.9, 3.0, H - c)] + [(x, H) for x in (B1 - c, 1.7, .5, -.8, -2.0, -B1 + c)] + [(-breit(y), y) for y in (H - c, 3.1, 2.2, 1.2, c)]
    K = {'a': (3, 8, 14), 'b': (1, 12, 19), 'c': (4, 10, 17), 'gross': (2, 18)}[fassung]
    schichten(m, vieleck(P), [(.22, -2.4, S_RUECK), (.0, -2.1, S_RUECK), (.03, -1.1, '#bfae8d'), (0, -.1, S_FLAECHE), (0, .66, S_FLAECHE), (.07, .84, S_KANTE), (.19, .93, S_KANTE), (.62, .95, S_FLAECHE), (.70, .88, S_KANTE), (.75, .72, S_FELD)], S_FLAECHE, rauh=.035, rueck=S_RUECK, glut=.07, kerben=K, hart=True)
    hell = dict(glut=.07, farbe2=S_KANTE, misch=lambda q, n: .85 * max(0, 1 - max(abs(n.x), abs(n.y), abs(n.z)) ** 6) + .15 * max(0, n.y))
    m.kiste((7.34, .26, 1.4), S_FLAECHE, ort(0, 4.1, .33), fase=.07, seg=1, wackel=.02, streu=.02, **hell); m.kiste((7.6, .4, 1.6), '#e2d2ae', ort(0, 4.38, .34), fase=.1, wackel=.02, streu=.02, **hell)
    y0 = 2.1; rand = lambda z: [(0, z - .5, GOLD_D), (0, z - .08, GOLD_D), (.045, z, GOLD_H), (.09, z + .01, GOLD_H), (.2, z, GOLD), (.24, z - .03, GOLD_D), (.27, z - .1, GOLD_D)]
    if gross:
        for i in range(28):  # Strahlenkranz
            a = (i + .5) * math.tau / 28; q = abs(math.cos(a)); L = (1.78 if i % 2 else 1.92) + q ** 3 * (.42 if i % 2 else .72); w = .115 if i % 2 else .15
            for s, f in ((-1, GOLD_H), (1, GOLD)):
                bm = bmesh.new(); V = [bm.verts.new(p) for p in ((1.4, s * w * 1.1, .985), (1.4, 0, 1.10), (L, 0, 1.0), (1.7, s * w, .985))]; bm.faces.new(V if s > 0 else V[::-1]); bm.normal_update()
                if bm.faces[:][0].normal.z < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:]); bm.normal_update()
                m.dazu(bm, f if math.cos(a) * s < 0 or q < .2 else (GOLD if f == GOLD_H else GOLD_D), ort(0, y0, 0) @ dreh(z=math.degrees(a)), streu=.02, glut=.15)
        schichten(m, kreis(1.62, 24), rand(1.12), '#8f2233', ort(0, y0, 0), glut=.12)
        schichten(m, kreis(1.32, 24), [(0, .98, GOLD_D), (0, 1.05, GOLD), (.03, 1.065, GOLD_H), (.06, 1.05, GOLD), (.06, 1.01, GOLD_D)], '#8f2233', ort(0, y0, 0), glut=.1)
        m.kiste((7.68, .1, 1.6), GOLD, ort(0, 4.33, .38), fase=.03, seg=1, streu=0, glut=.12)
        for x, b in ((0, .34), (-1.5, .2), (1.5, .2), (-2.9, .2), (2.9, .2)):
            schichten(m, vieleck([(b + .1, 0), (0, b + .1), (-b - .1, 0), (0, -b - .1)]), [(0, 0, GOLD_D), (0, .06, GOLD), (.05, .1, GOLD_H)], GOLD, ort(x, 4.33, 1.12), glut=.12); raute(m, x, 4.33, 1.21, b * .8, b * .8, '#ff9a2e', '#ffd27a', '#e2601a', hoch=.16, glut=.8)
    else:
        w, h = 1.92, 1.16; k = {'a': [(w, -h + .4), (w, h - .4), (w - .4, h), (-w + .4, h), (-w, h - .4), (-w, -h + .4), (-w + .4, -h), (w - .4, -h)], 'b': [(w + .22, 0), (w - .3, h), (-w + .3, h), (-w - .22, 0), (-w + .3, -h), (w - .3, -h)],
            'c': [(math.copysign(abs(math.cos(t)) ** .5, math.cos(t)) * w, math.copysign(abs(math.sin(t)) ** .5, math.sin(t)) * h) for t in [(i + .5) * math.tau / 16 for i in range(16)]]}[fassung]
        schichten(m, vieleck(k), rand(1.04), '#e3b04a', ort(0, y0, 0), rauh=.004, glut=.1)
        for x in (-1, 1): niete(m, x * (w - .42), y0 + h - .36, .93, .07, GOLD_D, GOLD_H, 6, .05); niete(m, x * (w - .42), y0 - h + .36, .93, .07, GOLD_D, GOLD_H, 6, .05)
        # Zier auf der Deckplatte
        if fassung == 'a': [raute(m, x, 4.38, 1.13, b, b * .8) for x, b in ((0, .24), (-2.2, .15), (2.2, .15))]
        elif fassung == 'b': [niete(m, x, 4.38, 1.12, b, GOLD, GOLD_H, 10, .12) for x, b in ((0, .17), (-.6, .1), (.6, .1), (-2.6, .13), (2.6, .13))]
        else: [raute(m, x, 4.38, 1.13, .3, .13) for x in (-1.6, 0, 1.6)]
    for x in (-1, 1):  # Eisenbänder fassen den Stein, daran hängen die Hebeösen
        X = breit(y0); i0 = 2.3 if gross else 1.95
        m.kiste((X + .1 - i0, .44, .56), BAND, ort(x * (X + .1 + i0) / 2, y0, .76), fase=.05, seg=1, farbe2=BAND_H, misch=lambda q, n: 1 - max(abs(n.x), abs(n.y), abs(n.z)) ** 6); m.kiste((.16, .5, 3.2), BAND, ort(x * (X + .06), y0, -.6), fase=.05, seg=1, farbe2=BAND_H, misch=lambda q, n: 1 - max(abs(n.x), abs(n.y), abs(n.z)) ** 6)
        niete(m, x * (X - .2), y0 + .0, 1.03, .11, BAND_H, '#a39cab'); X -= .62
        m.rohr([(x * X + .33 * math.sin(a), y0 - .24 - .33 * math.cos(a), 1.16 + .05 * math.cos(a)) for a in [j * math.tau / 12 for j in range(13)]], .07, BAND_H, ecken=5, streu=0); niete(m, x * X, y0 + .06, 1.02, .14, BAND, BAND_H, 8, .22)
        for y in ((.62, 3.58) if gross else (.55, 3.68)):
            q = breit(y) - .36
            if fassung == 'a': niete(m, x * q, y, .91, .12)
            elif fassung == 'b': raute(m, x * q, y, .93, .15, .15, S_FLAECHE, S_KANTE, S_FELD)
            else: raute(m, x * q, y, .93, .15, .15)
    return m

def ziffer(name, breite, balken):
    """Römische Ziffer, 1 m hoch, Mitte bei x = 0, y = 0, Fuß bei z = 0. Weiß, die Farbe gibt schlussstein.gd. balken = vier Ecken und Höhe"""
    m = Modell(name, 5)
    for P, z in balken: schichten(m, vieleck([(x - breite / 2, y - .5) for x, y in P]), [(0, 0, '#a8a8a8'), (0, z - .035, '#a8a8a8'), (.03, z, '#ffffff')], '#e4e4e4')
    return m

def ziffern():
    q = lambda x0, x1, y0, y1: [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]; s = lambda a, b, d: [(a, 0), (a + d, 0), (b + d, 1), (b, 1)]
    return [ziffer('ziffer_i', .40, [(q(.1, .3, 0, 1), .15), (q(0, .4, 0, .11), .14), (q(0, .4, .89, 1), .14)]),
        ziffer('ziffer_v', .84, [(s(.33, .05, .22), .15), (s(.36, .64, .15), .14), (q(0, .34, .89, 1), .13), (q(.52, .84, .89, 1), .13)]),
        ziffer('ziffer_x', .84, [(s(.58, .04, .22), .15), (s(.05, .63, .15), .14), (q(0, .3, .89, 1), .13), (q(.54, .84, .89, 1), .13), (q(0, .3, 0, .11), .13), (q(.54, .84, 0, .11), .13)]),
        ziffer('ziffer_l', .66, [(q(.08, .28, 0, 1), .15), (q(0, .62, 0, .13), .14), (q(.5, .66, 0, .3), .13), (q(0, .4, .89, 1), .13)])]

if __name__ == '__main__':
    leeren()
    M = [(krone_boden(), .5), (bruestung('bruestung_a', 21), .9), (bruestung('bruestung_b', 32), .9), (bruestung('bruestung_c', 43), .9), (gelaender(), .5), (krone_fern(), 1.2), (gesims('gesims', 0), 1.2), (gesims('krone_gesims', 1), 1.6),
        (mauerblock(), 0), (pfeilerkappe(), 1.0), (efeu('efeu_a', 1, 3.4, 5.5, 230), .5), (efeu('efeu_b', 2, 5.0, 3.6, 260), .5),
        (haengehaus('haengehaus_a', 1, 3.6, 2.8, 2.5), 1.4), (haengehaus('haengehaus_b', 2, 4.6, 3.2, 2.5, True, True), 1.6), (haengehaus('haengehaus_c', 3, 2.7, 2.6, 2.4), 1.4), (treppe(), 1.0), (steg(), .8),
        (fass(), .6), (kiste(), .5), (koecher(), .4), (sack(), .4), (laterne(), .5), (wandlaterne(), .4), (fahnenmast(), .5), (bannerstange(), 0), (absperrung(), .5), (fundament(), .6), (loch(), 3.0), (truemmer('truemmer_a', 5, 34, 4.5), 1.5), (truemmer('truemmer_b', 6, 16, 2.6), 1.2)]
    M += [(a, .9) for a in aufzug()]
    M += [(schlussstein('schlussstein_' + f, 50 + i, f), 1.3) for i, f in enumerate(('a', 'b', 'c', 'gross'))] + [(z, 0) for z in ziffern()]
    for m, w in M:
        if w: m.netz(weite=w, boden=0 if m.name in ('fass', 'kiste', 'koecher', 'sack', 'laterne', 'absperrung', 'fundament', 'fahnenmast') else None)
        else: m.netz(ao=0)
    speichern(sys.argv[-1])
