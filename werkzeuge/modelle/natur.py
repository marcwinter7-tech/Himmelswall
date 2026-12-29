"""Bäume, Felsen, Gras, Berge, Wolken, Riesenbäume und die Splitter am Riss"""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from weltteile import *

LAUB_D, LAUB, LAUB_H = '#3f7a34', '#5f9e3a', '#9cc64a'

def stamm(m, h, r, farbe='#7a5238', schief=.15, einfach=False):
    if einfach: m.rohr([(0, -.5, 0), (schief, h, .05)], [r * 1.5, r * .7], farbe, ecken=5); return
    m.rohr([(0, -.5, 0), (0, .05, 0), (schief * .5, h * .4, 0), (schief, h, .05)], [r * 1.7, r * 1.25, r * .85, r * .6], farbe, ecken=7)
    for i in range(4): a = i * 1.6 + .4; m.rohr([(math.cos(a) * r * .5, .5, math.sin(a) * r * .5), (math.cos(a) * r * 1.7, .08, math.sin(a) * r * 1.7), (math.cos(a) * r * 2.6, -.2, math.sin(a) * r * 2.6)], [r * .5, r * .42, r * .2], farbe, ecken=5)

def laubbaum(name, saat, h, k, fein=3, farben=(LAUB_D, LAUB_H)):
    m = Modell(name, saat); r = m.r; stamm(m, h * .5, h * .055, einfach=fein < 3)
    for x, y, z in ((.16, .5, .05), (-.14, .47, -.06)) if fein > 2 else (): m.rohr([(.05, h * .32, 0), (x * h, y * h, z * h)], [h * .028, h * .015], '#7a5238', ecken=5)
    for q in k:  # jeder Ballen ist ein eigener Laubbausch, zum Licht hin heller
        x, y, z, R = [a * h for a in q]; K = [(x, y, z, R * .8)]
        for i in range(9 if fein > 2 else 6):
            t = math.acos(1 - 1.7 * (i + .5) / 9); a = i * 2.4 + r.random(); d = R * .58; K.append((x + math.sin(t) * math.cos(a) * d, y + math.cos(t) * d * .85, z + math.sin(t) * math.sin(a) * d, R * r.uniform(.42, .58)))
        laub(m, K, farben[0], fein=fein, rauh=.05, farbe2=farben[1], misch=lambda c, n: min(1, max(0, .15 + (c.y / h - .45) * 1.25 + n.y * .3)), streu=.05)
    return m

def tanne(name, saat, h, stufen, ecken):
    m = Modell(name, saat); r = m.r; m.rohr([(0, -.4, 0), (0, h * .3, 0)], [h * .04, h * .03], '#6b4a35', ecken=6)
    for i in range(stufen):
        t = i / stufen; R = h * .24 * (1 - t) ** .85 + h * .025; y = h * (.14 + .72 * t); H = h * .3 * (1 - t * .45); bm = bmesh.new()
        sp = bm.verts.new((0, y + H, 0)); u = bm.verts.new((0, y + H * .22, 0)); rr = []; n = ecken * 2
        for j in range(n):
            a = j * math.tau / n + i * .4; q = R * (1 if j % 2 else .72) * r.uniform(.92, 1.08); rr.append(bm.verts.new((math.cos(a) * q, y - (.1 * h * (1 - t) if j % 2 else 0) * .55, math.sin(a) * q)))
        mm = [bm.verts.new(v.co.lerp(sp.co, .5) + Vector((0, -H * .09, 0))) for v in rr]
        for j in range(n): k = (j + 1) % n; bm.faces.new((rr[k], rr[j], mm[j], mm[k])); bm.faces.new((mm[k], mm[j], sp)); bm.faces.new((rr[j], rr[k], u))
        bm.normal_update(); m.dazu(bm, '#2f6b45', farbe2='#6fae5a', misch=lambda c, n: max(0, min(1, (c.x ** 2 + c.z ** 2) ** .5 / (h * .26))) if n.y > -.2 else 0)
    return m

def busch():
    m = Modell('busch', 7)
    for x, z, R in ((0, 0, .8), (.75, .2, .55), (-.6, .3, .6)): laub(m, [(x, R * .55, z, R * .8)] + [(x + math.cos(i * 1.26) * R * .5, R * (.6 + .25 * (i % 2)), z + math.sin(i * 1.26) * R * .5, R * .5) for i in range(5)], LAUB_D, fein=2, farbe2=LAUB_H, misch=lambda c, n: min(1, max(0, c.y * .7 + n.y * .3)))
    return m

def felsen():
    a = Modell('fels_a', 8); a.fels((1.5, 1.1, 1.2), '#8f8a86', ort(0, .6, 0), punkte=20, fase=.07, verlauf=.12); a.fels((.7, .5, .6), '#a39a8d', ort(1.4, .25, .5), punkte=14); a.kugel((1.0, .28, .8), MOOS_D, ort(-.1, 1.5, -.1), beule=.35, zapfen=.4, farbe2=MOOS)
    b = Modell('fels_b', 9); b.fels((.9, 1.9, .8), '#9a918a', ort(0, 1.2, 0) @ dreh(z=8), punkte=18, fase=.07, verlauf=.12); b.fels((.8, .9, .7), '#857b7c', ort(.9, .5, .2) @ dreh(z=-12), punkte=14); b.kugel((.6, .22, .5), MOOS_D, ort(-.25, 2.95, 0), beule=.3, zapfen=.5, fein=2, farbe2=MOOS)
    c = Modell('fels_c', 10); c.fels((.6, .4, .5), '#a39a8d', ort(0, .15, 0), punkte=12, seg=1); c.fels((.3, .22, .28), '#8f8a86', ort(.65, .08, .2), punkte=10, seg=1)
    # Felswand: hohe, schräg geschichtete Blöcke, 18 m breit, bis 26 m hoch, schaut nach +z
    w = Modell('felswand', 11); r = w.r; F = ['#8f8a90', '#9c948f', '#7d7885', '#a89e92']
    for x, z, h, br in ((-7, 0, 13, 3.6), (-3.4, -1.5, 20, 4.2), (1.2, -2.2, 25, 4.6), (5.6, -1.2, 18, 4.0), (8.6, .4, 11, 3.2), (-5.2, 2.4, 8, 3.2), (-.8, 1.9, 13, 3.8), (3.4, 2.2, 10, 3.4), (6.8, 3.0, 6, 2.8), (-2.6, 4.2, 5, 2.6), (1.6, 4.4, 6.5, 2.8)):
        y = -7.; o = dreh(z=r.uniform(-5, 1), y=r.uniform(-20, 20))
        while y < h:
            H = r.uniform(5.5, 9); w.fels((br * r.uniform(.72, .95), H * .62, br * .7), r.choice(F), ort(x + r.uniform(-.4, .4), min(y + H / 2, h - H * .4), z + r.uniform(-.3, .3)) @ o, punkte=17, fase=.05, seg=1, verlauf=.12, streu=.07); y += H * .8; br *= .93
        [w.kugel((br * r.uniform(.2, .34), .5, br * r.uniform(.2, .3)), MOOS_D, ort(x + r.uniform(-.25, .25) * br, h + r.uniform(.0, .35), z + r.uniform(-.1, .3) * br) @ o, beule=.4, zapfen=.9, fein=2, farbe2='#5d9434') for _ in range(3)]
    return [a, b, c, w]

def gras():
    g = Modell('grasbueschel', 12)
    for i in range(7):
        a = i * 51 + g.r.uniform(-15, 15); h = g.r.uniform(.42, .75); bm = bmesh.new(); q = .075; v = [bm.verts.new(p) for p in ((-q, 0, 0), (q, 0, 0), (q * .8, h * .55, h * .16), (-q * .8, h * .55, h * .16), (0, h, h * .5))]
        bm.faces.new((v[0], v[1], v[2], v[3])); bm.faces.new((v[3], v[2], v[4])); g.dazu(bm, '#ffffff', dreh(y=a) @ ort(0, 0, .1) @ dreh(x=g.r.uniform(0, 14)), streu=0, biege=lambda c: max(0, c.y))
    b = Modell('blume', 13)
    for x, z, h in ((0, 0, .6), (.35, .2, .45), (-.25, .3, .5), (.1, -.35, .42)):  # flache Blütensterne, der Shader zeigt beide Seiten
        o = ort(x, h, z) @ dreh(x=22, z=b.r.uniform(-15, 15)); bm = bmesh.new(); c = bm.verts.new((0, 0, 0)); R = [bm.verts.new((math.cos(i * math.pi / 5) * q, .03, math.sin(i * math.pi / 5) * q)) for i, q in enumerate([.2, .1] * 5)]
        for i in range(10): bm.faces.new((c, R[(i + 1) % 10], R[i]))
        b.dazu(bm, '#ffffff', o, streu=0, tint=1., biege=lambda c: .5)
        b.rund(.06, .03, .05, '#ffc93d', o @ ort(0, .02, 0), ecken=4, fase=0, streu=0, tint=1., biege=lambda c: .5)
        for q in (0, 90): brett(b, (.035, h, .001), MOOS_D, ort(x, h / 2, z) @ dreh(y=q), biege=lambda c: max(0, c.y), streu=0)
    s = Modell('schilf', 14)
    for i in range(14): x, z = s.r.uniform(-.7, .7), s.r.uniform(-.4, .4); s.halm(s.r.uniform(1.0, 1.9), .12, '#4f8a3a', ort(x, 0, z) @ dreh(y=s.r.uniform(0, 360)) @ dreh(x=s.r.uniform(0, 12)), farbe2='#a8cf5a')
    for i in range(4): x, z = s.r.uniform(-.5, .5), s.r.uniform(-.3, .3); s.rohr([(x, 0, z), (x, 1.75, z)], .025, '#6b8a3a', ecken=4); s.rund(.07, .07, .38, '#7a4a30', ort(x, 1.7, z), ecken=6, fase=.03, seg=1)
    return [g, b, s]

def berg(name, saat, zack):
    """Bergmassiv aus Graten, rund 200 m breit, 110 m hoch, mit Schneehauben"""
    m = Modell(name, saat); r = m.r; bm = bmesh.new(); N, M = 44, 22; G = [(r.uniform(-60, 60), r.uniform(-14, 14), r.uniform(.55, 1)) for _ in range(5)] + [(r.uniform(-15, 15), 0, 1.15)]; o = Vector([r.uniform(-90, 90) for _ in range(3)])
    def hoch(x, z):
        h = 0
        for gx, gz, s in G:
            d = math.hypot((x - gx) * .82, (z - gz) * 1.25); a = math.atan2(z - gz, x - gx); h = max(h, s * 100 * max(0, 1 - d / (86 * s)) ** 1.12 * (1 + .16 * math.sin(a * zack + gx)))
        return h + 9 * noise.noise(Vector((x * .045, z * .045, 0)) + o) * min(1, h / 25) + 4 * noise.noise(Vector((x * .13, z * .13, 5)) + o) * min(1, h / 25)
    V = [[None] * (M + 1) for _ in range(N + 1)]
    for i in range(N + 1):
        for j in range(M + 1): x, z = (i / N - .5) * 230 + r.uniform(-1.6, 1.6), (j / M - .5) * 130 + r.uniform(-1.6, 1.6); V[i][j] = bm.verts.new((x, hoch(x, z) - 3, z))
    for i in range(N):
        for j in range(M):
            a, b, c, d = V[i][j], V[i][j + 1], V[i + 1][j + 1], V[i + 1][j]
            for f in (((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d))): bm.faces.new(f)
    bm.normal_update()
    if sum(f.normal.y for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:]); bm.normal_update()
    bmesh.ops.split_edges(bm, edges=bm.edges[:]); bm.normal_update()  # klare Flächen statt weicher Buckel
    def misch(c, n):
        g = 72 + 9 * math.sin(c.x * .21) + 7 * math.sin(c.z * .33 + c.x * .1); return min(1, max(0, (c.y - g) / 3)) * (1 if n.y > .42 else .25)
    m.dazu(bm, '#6f7a9c', farbe2='#f4f6ff', misch=misch, streu=0); return m

def wolke(name, saat, l, n):
    m = Modell(name, saat); r = m.r
    for i in range(n):  # mehrere bauschige Ballen nebeneinander, in der Mitte am höchsten
        t = (i + .5) / n * 2 - 1; R = l * .2 * (1.25 - abs(t) ** 1.5 * .85) * r.uniform(.85, 1.15); x, z = t * l * .42, r.uniform(-.06, .06) * l; K = [(x, R * .5, z, R)]
        for j in range(11): a = j * 2.4 + r.random(); e = r.uniform(-.1, 1.1); K.append((x + math.cos(a) * math.cos(e) * R * .8, R * .5 + math.sin(e) * R * .85, z + math.sin(a) * math.cos(e) * R * .8, R * r.uniform(.32, .58)))
        laub(m, K, '#ffffff', fein=4 if R > l * .17 else 3, rauh=.02, flach=0, streu=0)
    return m

def ballen(name, fein, n):
    """Rauch- und Staubballen, Halbmesser 1"""
    m = Modell(name, 61); laub(m, [(0, 0, 0, .72)] + [(math.cos(j * 2.4) * math.sin(t) * .55, math.cos(t) * .55, math.sin(j * 2.4) * math.sin(t) * .55, m.r.uniform(.34, .5)) for j, t in ((j, math.acos(1 - 2 * (j + .5) / n)) for j in range(n))], '#ffffff', fein=fein, rauh=.02, streu=0); return m

def riesenbaum():
    """Baumkrone des Wipfelmeers, rund 130 m breit"""
    m = Modell('riesenbaum', 31); r = m.r; m.rohr([(0, -90, 0), (2, -20, 0), (0, 20, 0)], [16, 10, 7], '#6b4a3a', ecken=10)
    for i in range(7):
        a = i * math.tau / 6; q = 0 if i == 6 else 34; y = 30 if i == 6 else r.uniform(2, 14); R = r.uniform(24, 31); x, z = math.cos(a) * q, math.sin(a) * q
        m.rohr([(0, -25, 0), (x * .7, y - 12, z * .7)], [5, 2.5], '#6b4a3a', ecken=6)
        K = [(x, y, z, R * .8)] + [(x + math.cos(j * 2.4) * math.sin(j * .28 + .15) * R * .6, y + math.cos(j * .28 + .15) * R * .5, z + math.sin(j * 2.4) * math.sin(j * .28 + .15) * R * .6, R * r.uniform(.36, .52)) for j in range(11)] + [(x + math.cos(j * 2.4) * math.sin(j * .055 + .1) * R * .86, y + math.cos(j * .055 + .1) * R * .8, z + math.sin(j * 2.4) * math.sin(j * .055 + .1) * R * .86, R * r.uniform(.13, .24)) for j in range(34)]
        laub(m, K, '#23583f', fein=4, rauh=.05, farbe2='#a9b84a', misch=lambda c, n, y=y, R=R: min(1, max(0, .25 + (c.y - y) / R * .55 + n.y * .2)))
    return m

def splitter():
    r = []
    for i, (h, b) in enumerate(((1.0, .3), (.8, .42), (1.0, .2))):
        m = Modell('himmelssplitter%d' % i, 50 + i); m.fels((b, h, b * .8), '#ffffff', punkte=9 + i, fase=.04, seg=1, streu=0, farbe2='#7a4ae0', saat=i + 4); r.append(m)
    return r

if __name__ == '__main__':
    leeren()
    K = [(0, .72, 0, .24), (.2, .58, .06, .19), (-.2, .56, .04, .2), (.02, .56, -.2, .18), (.03, .54, .2, .17)]
    laubbaum('baum_a', 1, 8.5, K).netz(weite=2.5); laubbaum('baum_b', 2, 11, [(0, .78, 0, .19), (.13, .62, .08, .17), (-.15, .6, -.05, .18), (.06, .5, -.14, .15), (-.05, .48, .15, .14)], farben=('#4a7d30', '#b9cf4f')).netz(weite=2.5)
    laubbaum('baum_c', 3, 7, [(.05, .68, 0, .27), (-.22, .52, .05, .19), (.25, .5, -.04, .2)], farben=('#356b3c', '#7fb648')).netz(weite=2.2)
    laubbaum('baum_fern', 4, 10, [(0, .66, 0, .3), (.16, .5, .1, .2), (-.18, .48, -.06, .21)], fein=2).netz(weite=2.5, ao=24)
    tanne('tanne', 5, 11, 6, 9).netz(weite=2); tanne('tanne_fern', 6, 11, 4, 6).netz(weite=2, ao=24); busch().netz(weite=1.2, boden=0)
    for f, w in zip(felsen(), (1.2, 1.2, .5, 4)): f.netz(weite=w, boden=0 if w < 2 else None)
    for g in gras(): g.netz(ao=0)
    berg('berg_a', 21, 5).netz(weite=30, staerke=.5); berg('berg_b', 22, 7).netz(weite=30, staerke=.5)
    for a in (('wolke_a', 41, 60, 5), ('wolke_b', 42, 38, 3), ('wolke_c', 43, 84, 7)): wolke(*a).netz(weite=9, staerke=.4)
    ballen('ballen', 4, 12).netz(ao=0); ballen('ballen_klein', 3, 8).netz(ao=0)
    riesenbaum().netz(weite=22, staerke=.6)
    for s in splitter(): s.netz(ao=0)
    speichern(sys.argv[-1])
