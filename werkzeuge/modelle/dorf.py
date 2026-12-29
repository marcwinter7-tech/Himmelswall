"""Das Dorf hinter der Mauer: Fachwerkhäuser, Kirche, Windmühle, Brunnen, Brücke, Felder. Häuser schauen nach +z, Mitte bei x = z = 0."""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from weltteile import *

def fachwand(m, o, b, h, felder, oeffnungen, muster, kasten=False):
    """Eine Wandseite auf z = 0: Balken, Schrägen, Fenster und Türen. oeffnungen: Feld -> 'f', 't', 'F' (Fenster mit Läden)"""
    w = b / felder
    for y in (.09, h - .06): brett(m, (b + .1, .2, .16), HOLZ_D, o @ ort(0, y, .02))
    for i in range(felder + 1): brett(m, (.17, h, .15), HOLZ_D, o @ ort(-b / 2 + i * w, h / 2, .02))
    for i in range(felder):
        x = -b / 2 + (i + .5) * w; a = oeffnungen.get(i, '')
        if a == 't': tuer(m, o @ ort(x, 0, .0), min(1.05, w * .7), min(2.05, h * .8)); continue
        if a: fenster(m, o @ ort(x, h * .56, .02), min(.8, w * .5), h * .36, a == 'F' and w > 1.5, kasten and a == 'F'); 
        if a or muster == 1: brett(m, (w, .13, .13), HOLZ_D, o @ ort(x, h * .3, .02))
        if a: continue
        s = 1 if i < felder / 2 else -1
        if muster == 2: balken(m, o @ Vector((x - w * .42, .15, .02)), o @ Vector((x + w * .42, h - .12, .02)), (.13, .12)); balken(m, o @ Vector((x + w * .42, .15, .02)), o @ Vector((x - w * .42, h - .12, .02)), (.13, .11))
        else: balken(m, o @ Vector((x - s * w * .4, h * (.32 if muster == 1 else .05), .02)), o @ Vector((x + s * w * .4, h - .12, .02)), (.13, .12))

def rumpf(m, o, b, t, stoecke, h, vorn, hinten, muster=0, ueberstand=.28, sockel=.45, stein_unten=False):
    """Baut die Stockwerke, gibt die Oberkante und das Maß des obersten zurück"""
    m.kiste((b + .24, sockel + .6, t + .24), '#96908f', o @ ort(0, sockel / 2 - .3, 0), fase=.07, seg=1, wackel=.02); y = sockel
    for k in range(stoecke):
        B, T = b + 2 * ueberstand * k, t + 2 * ueberstand * k
        if k == 0 and stein_unten:
            brett(m, (B, h, T), '#a89c86', o @ ort(0, y + h / 2, 0), streu=.02, teil=4)
            for s in range(26):  # einzelne Mauersteine schauen heraus
                a = m.r.randrange(4); L = B if a % 2 == 0 else T; d = (T if a % 2 == 0 else B) / 2
                m.kiste((m.r.uniform(.4, .8), m.r.uniform(.22, .34), .16), m.r.choice(STEIN), o @ dreh(y=a * 90) @ ort(m.r.uniform(-.44, .44) * L, y + m.r.uniform(.1, .92) * h, d), fase=.04, seg=1, streu=.1)
            for i, a in vorn[k].items():
                x = -B / 2 + (i + .5) * B / 4; tuer(m, o @ ort(x, y, T / 2 + .03), 1.1, 2.1) if a == 't' else fenster(m, o @ ort(x, y + h * .55, T / 2 + .04), .8, .9)
        else:
            brett(m, (B, h, T), PUTZ, o @ ort(0, y + h / 2, 0), teil=2, streu=.02)
            n, q = max(3, round(B / 1.75)), max(3, round(T / 1.75))
            fachwand(m, o @ ort(0, y, T / 2), B, h, n, vorn[k], muster, True); fachwand(m, o @ ort(0, y, -T / 2) @ dreh(y=180), B, h, n, hinten[k], muster)
            for s in (-1, 1): fachwand(m, o @ ort(s * B / 2, y, 0) @ dreh(y=s * 90), T, h, q, {1: 'f'} if (k + s) % 2 else {0: 'f', q - 1: 'f'}, muster)
        if k:  # Balkenköpfe unter dem Überstand
            for i in range(6): 
                for s in (-1, 1): brett(m, (.17, .2, .4), HOLZ_D, o @ ort((i - 2.5) * B / 5.4, y - .08, s * (T / 2 - .12)))
        y += h
    return y, B, T

def schornstein(m, o, h=1.6):
    m.kiste((.62, h, .62), '#96908f', o @ ort(0, h / 2, 0), fase=.05, seg=1); m.kiste((.8, .2, .8), '#a39a8d', o @ ort(0, h, 0), fase=.05, seg=1); m.kiste((.4, .16, .4), '#3a3540', o @ ort(0, h + .1, 0), fase=.03, seg=1)

def gaube(m, o, b=1.25):
    brett(m, (b, 1.1, 1.5), PUTZ, o @ ort(0, .55, -.5), teil=2); fenster(m, o @ ort(0, .55, .26), .62, .7, laeden=False); q = ort(0, 0, -.5) @ dreh(y=90)
    ziegeldach(m, 1.6, b, .5, 1.1, o @ q, ueber=.2, reihen=2, spalten=3); giebel(m, b, .5, 1.1, .8, o=o @ q, balken_farbe=None)

def haeuser():
    A = Modell('haus_a', 1); y, B, T = rumpf(A, Matrix(), 6.2, 5.0, 1, 2.5, [{0: 'F', 1: 't', 3: 'F'}], [{1: 'f'}], 1); ziegeldach(A, B, T, 2.9, y, reihen=7, spalten=9); giebel(A, T, 2.9, y, B / 2); schornstein(A, ort(1.8, y + 1.2, -.9), 2.2); gaube(A, ort(-.8, y + .5, 1.6))
    b = Modell('haus_b', 2); y, B, T = rumpf(b, Matrix(), 6.6, 5.6, 2, 2.5, [{0: 'F', 2: 't', 3: 'F'}, {0: 'F', 1: 'F', 3: 'F'}], [{0: 'f', 2: 'f'}, {1: 'f', 3: 'f'}], 0); ziegeldach(b, B, T, 3.5, y, reihen=8, spalten=10); giebel(b, T, 3.5, y, B / 2); schornstein(b, ort(-2.2, y + 1.6, -1.0), 2.5)
    for x in (-1.6, 1.6): gaube(b, ort(x, y + .65, 1.9))
    c = Modell('haus_c', 3); y, B, T = rumpf(c, Matrix(), 8.0, 5.2, 2, 2.4, [{0: 'f', 3: 't'}, {0: 'F', 2: 'F', 3: 'F'}], [{0: 'f', 2: 'f'}, {1: 'f', 3: 'f'}], 2, stein_unten=True); ziegeldach(c, B, T, 3.1, y, reihen=7, spalten=11); giebel(c, T, 3.1, y, B / 2)
    q = ort(-2.3, 0, 3.0) @ dreh(y=-90); y2, B2, T2 = rumpf(c, q, 4.4, 3.4, 2, 2.4, [{}, {1: 'F'}], [{1: 'f'}, {1: 'f'}], 1); ziegeldach(c, B2, T2, 2.5, y2, q, reihen=6, spalten=6); giebel(c, T2, 2.5, y2, B2 / 2, o=q); schornstein(c, ort(2.4, y + 1.3, -.8), 2.3)
    d = Modell('haus_d', 4); q = dreh(y=90); y, B, T = rumpf(d, Matrix(), 5.0, 6.0, 3, 2.35, [{0: 'F', 2: 't'}, {0: 'F', 2: 'F'}, {0: 'F', 2: 'F'}], [{1: 'f'}, {1: 'f'}, {1: 'f'}], 0, ueberstand=.24, stein_unten=False); ziegeldach(d, T, B, 3.9, y, q, reihen=8, spalten=9); giebel(d, B, 3.9, y, T / 2, o=q); fenster(d, ort(0, y + 1.0, T / 2 + .05), .7, .8, laeden=False); schornstein(d, ort(1.5, y + 1.0, -1.6), 2.9)
    e = Modell('haus_e', 5)  # Scheune
    e.kiste((9.2, 1.1, 6.6), '#96908f', ort(0, .05, 0), fase=.08, seg=1); brett(e, (8.8, 3.4, 6.2), HOLZ, ort(0, 2.2, 0), streu=0)
    for s in (-1, 1):
        for i in range(18): brett(e, (.47, 3.3, .08), HOLZ if i % 3 else HOLZ_H, ort(-4.17 + i * .49, 2.2, s * 3.12), streu=.1)
        for i in range(12): brett(e, (.08, 3.3, .49), HOLZ if i % 3 else HOLZ_H, ort(s * 4.42, 2.2, -2.8 + i * .51), streu=.1)
    for x in (-1, 1):
        brett(e, (1.45, 2.8, .14), '#8c4a38', ort(x * .75, 2.0, 3.2), teil=3); balken(e, (x * .12, .75, 3.3), (x * 1.36, 3.2, 3.3), (.14, .06), CREME)
        for y in (.72, 3.3): brett(e, (1.45, .14, .08), CREME, ort(x * .75, y, 3.3))
    ziegeldach(e, 8.8, 6.2, 3.3, 3.9, reihen=7, spalten=11); giebel(e, 6.2, 3.3, 3.9, 4.4, farbe=HOLZ, teil=0); fenster(e, ort(4.48, 5.0, 0) @ dreh(y=90), .9, .9, laeden=False); fenster(e, ort(-4.48, 5.0, 0) @ dreh(y=-90), .9, .9, laeden=False)
    f = Modell('haus_f', 6)  # Gasthaus
    y, B, T = rumpf(f, Matrix(), 9.4, 6.6, 2, 2.7, [{0: 'f', 1: 't', 2: 'f', 3: 'f'}, {0: 'F', 1: 'F', 3: 'F', 4: 'F'}], [{1: 'f', 3: 'f'}, {0: 'f', 2: 'f', 4: 'f'}], 2, stein_unten=True); ziegeldach(f, B, T, 4.0, y, reihen=8, spalten=13); giebel(f, T, 4.0, y, B / 2)
    for x in (-3, 0, 3): gaube(f, ort(x, y + .7, 2.3), 1.35)
    schornstein(f, ort(-3.6, y + 1.8, -1.3), 2.9); schornstein(f, ort(3.4, y + 1.8, -1.3), 2.9)
    brett(f, (.12, .12, 1.5), HOLZ_D, ort(4.4, 3.4, 4.2)); f.kiste((.1, .85, 1.0), HOLZ, ort(4.4, 2.8, 4.3), fase=.04, seg=1); f.rund(.22, .2, .4, CREME, ort(4.47, 2.6, 4.3) @ dreh(z=0), ecken=10, fase=.03, seg=1)
    brett(f, (3.6, .1, 1.5), HOLZ, ort(1.6, .75, 5.2)); [brett(f, (3.6, .08, .4), HOLZ, ort(1.6, .42, 5.2 + s * 1.05)) for s in (-1, 1)]; [brett(f, (.14, .75, 1.2), HOLZ_D, ort(1.6 + x * 1.4, .37, 5.2)) for x in (-1, 1)]
    return [A, b, c, d, e, f]

def schatten():
    """Schlichte Körper, die nur Schatten werfen: gleiche Umrisse, ein Hundertstel der Dreiecke"""
    r = []
    def koerper(name, teile):
        m = Modell(name, 1)
        for o, b, t, h, d, u in teile:  # Breite, Tiefe, Wandhöhe, Dachhöhe, Überstand; First entlang x
            brett(m, (b, h, t), '#888888', o @ ort(0, h / 2, 0)); B, T = b / 2 + u, t / 2 + u; y0 = h - u * d / (t / 2) - .06; y1 = h + d - .12
            bm = bmesh.new(); v = [bm.verts.new(p) for p in ((-B, y0, -T), (B, y0, -T), (B, y0, T), (-B, y0, T), (-B, y1, 0), (B, y1, 0))]
            for f in ((3, 2, 5, 4), (1, 0, 4, 5), (0, 3, 4), (2, 1, 5), (0, 1, 2, 3)): bm.faces.new([v[i] for i in f])
            bm.normal_update(); m.dazu(bm, '#888888', o)
        r.append(m)
    I = Matrix()
    koerper('haus_a_schatten', [(I, 6.2, 5, 2.95, 2.9, .45)]); koerper('haus_b_schatten', [(I, 7.1, 6.1, 5.45, 3.5, .45)])
    koerper('haus_c_schatten', [(I, 8.5, 5.7, 5.25, 3.1, .45), (ort(-2.3, 0, 3) @ dreh(y=-90), 4.9, 3.9, 5.25, 2.5, .45)]); koerper('haus_d_schatten', [(dreh(y=90), 6.9, 5.9, 7.5, 3.9, .45)])
    koerper('haus_e_schatten', [(I, 8.8, 6.2, 3.9, 3.3, .45)]); koerper('haus_f_schatten', [(I, 9.9, 7.1, 5.85, 4.0, .45)])
    koerper('haengehaus_a_schatten', [(ort(0, 0, 1.4), 3.6, 2.8, 2.5, 1.54, .4)]); koerper('haengehaus_b_schatten', [(ort(0, 0, 1.6), 4.6, 3.2, 5.0, 1.76, .4)]); koerper('haengehaus_c_schatten', [(ort(0, 0, 1.3), 2.7, 2.6, 2.4, 1.43, .4)])
    return r

def kirche():
    m = Modell('kirche', 7); q = dreh(y=90)
    # Schiff läuft entlang z, Turm vorn bei +z
    m.kiste((8.4, 1.4, 13.4), '#8f8a86', ort(0, .1, -2), fase=.1, seg=1); brett(m, (8, 5.2, 13), PUTZ, ort(0, 3.4, -2), streu=.01, teil=5); ziegeldach(m, 13, 8, 5.4, 6, ort(0, 0, -2) @ q, ueber=.5, reihen=10, spalten=15, teil=0, farbe='#7a5560')
    giebel(m, 8, 5.4, 6, 6.5, o=ort(0, 0, -2) @ q, teil=5)
    for s in (-1, 1):
        for i in range(4):
            z = -7 + i * 3.1; m.kiste((1.0, 4.6, .8), '#a39a8d', ort(s * 4.2, 2.2, z + 1.5), fase=.08, seg=1, unten=1.25)
            m.platte([(-.45, 0), (.45, 0), (.45, 1.9), (.28, 2.35), (0, 2.6), (-.28, 2.35), (-.45, 1.9)], .1, LICHT, ort(s * 4.03, 2.0, z) @ q, fase=0, glut=.85); m.platte([(-.62, -.15), (.62, -.15), (.62, 2.0), (.38, 2.55), (0, 2.85), (-.38, 2.55), (-.62, 2.0)], .06, '#a39a8d', ort(s * 4.0, 2.0, z) @ q, fase=0)
            brett(m, (.06, 2.5, .07), HOLZ_D, ort(s * 4.1, 3.2, z)); brett(m, (.06, .07, .9), HOLZ_D, ort(s * 4.1, 3.4, z))
    T = 6.2; m.kiste((5.4, 1.8, 5.4), '#8f8a86', ort(0, .3, T), fase=.12, seg=1, unten=1.06); brett(m, (4.8, 13, 4.8), '#d8cdb4', ort(0, 7.4, T), streu=0, teil=5)
    for x in (-1, 1):
        for z in (-1, 1):
            for i in range(14): m.kiste((.85 if i % 2 else .6, .86, .6 if i % 2 else .85), m.r.choice(STEIN), ort(x * 2.25, 1.4 + i * .88, T + z * 2.25), fase=.06, seg=1, streu=.08)
    m.kiste((5.5, .4, 5.5), '#a39a8d', ort(0, 13.8, T), fase=.08, seg=1); m.kiste((5.2, .3, 5.2), '#a39a8d', ort(0, 8.4, T), fase=.06, seg=1)
    # Offene Glockenstube: vier Pfeiler
    for x in (-1, 1):
        for z in (-1, 1): m.kiste((1.0, 3.6, 1.0), '#b0a48f', ort(x * 1.95, 15.8, T + z * 1.95), fase=.08, seg=1)
    for a in range(4): m.platte([(-1.5, 1.7), (-1.5, .7), (-1.0, 1.15), (0, 1.4), (1.0, 1.15), (1.5, .7), (1.5, 1.7)], .5, '#b0a48f', ort(0, 15.9, T) @ dreh(y=a * 90) @ ort(0, 0, 1.95), fase=0)
    m.kiste((5.4, .35, 5.4), '#a39a8d', ort(0, 17.7, T), fase=.08, seg=1); brett(m, (4.4, .25, .3), HOLZ_D, ort(0, 17.3, T))
    # Spitzhelm aus Schindeln
    for i in range(9):
        a, b = 3.3 * (1 - i / 9) ** 1.12, 3.3 * (1 - (i + 1.15) / 9.2) ** 1.12 if i < 8 else .04
        m.rund(a + .06, max(b, .04), .98, '#7a5560' if i % 2 else '#875f68', ort(0, 17.9 + i * .92, T) @ dreh(y=45), ecken=8, fase=0, streu=.04)
    m.rohr([(0, 26.0, T), (0, 28.1, T)], .05, EISEN, ecken=6); m.kugel((.22, .22, .22), MESSING, ort(0, 26.5, T), fein=2)
    m.platte([(-.75, 0), (-.35, .1), (.1, 0), (.5, .15), (.55, .55), (.85, .62), (.6, .78), (.45, .95), (.3, .75), (.2, .45), (-.2, .4), (-.45, .85), (-.85, .95), (-.95, .5)], .08, MESSING, ort(0, 27.3, T) @ dreh(y=35), fase=.02)
    # Uhr und Tor
    for a in (0, 90, -90): o = ort(0, 11.4, T) @ dreh(y=a) @ ort(0, 0, 2.42); m.rund(1.15, 1.15, .14, HOLZ_D, o @ dreh(x=90), ecken=18, fase=.03, seg=1); m.rund(.98, .98, .1, CREME, o @ ort(0, 0, .08) @ dreh(x=90), ecken=18, fase=0); balken(m, o @ Vector((0, 0, .2)), o @ Vector((.18, .75, .2)), .08, EISEN); balken(m, o @ Vector((0, 0, .2)), o @ Vector((.5, -.2, .2)), .1, EISEN)
    m.platte([(-1.1, 0), (1.1, 0), (1.1, 2.4), (.7, 3.2), (0, 3.6), (-.7, 3.2), (-1.1, 2.4)], .14, '#7d4a34', ort(0, .4, T + 2.5), fase=.02); m.platte([(-1.45, 0), (1.45, 0), (1.45, 2.5), (.95, 3.55), (0, 4.05), (-.95, 3.55), (-1.45, 2.5)], .1, '#a39a8d', ort(0, .4, T + 2.42), fase=.02)
    for i in range(3): brett(m, (3.4 + i * .5, .2, .5), STEIN[i], ort(0, .5 - i * .2, T + 2.9 + i * .42))
    g = Modell('kirchenglocke', 8); g.drehteil([(.0, 0), (.3, -.02), (.42, -.2), (.5, -.75), (.72, -1.15), (.86, -1.35), (.78, -1.35), (.0, -1.0)][::-1], MESSING, ecken=18); g.kugel((.16, .2, .16), EISEN, ort(0, -1.4, 0), fein=2); brett(g, (.9, .2, .25), HOLZ_D, ort(0, .1, 0))
    return [m, g]

def windmuehle():
    m = Modell('windmuehle', 9)
    m.rund(4.0, 3.7, 1.4, '#8f8a86', ort(0, -.4, 0), ecken=14, fase=.12, seg=1); m.rund(3.4, 2.2, 9.5, PUTZ, ort(0, 1, 0), ecken=14, fase=0)
    for i in range(7): a = i * math.tau / 7; balken(m, (3.42 * math.cos(a), 1, 3.42 * math.sin(a)), (2.24 * math.cos(a), 10.4, 2.24 * math.sin(a)), .24, HOLZ_D)
    for y, r in ((4.1, 3.06), (7.2, 2.65), (10.4, 2.3)): m.rund(r, r - .03, .26, HOLZ_D, ort(0, y, 0), ecken=14, fase=.03, seg=1)
    for a, y in ((0, 5.5), (120, 5.5), (240, 5.5), (60, 8.6), (200, 8.6)): fenster(m, dreh(y=a) @ ort(0, y, 3.42 - (y - 1) * .126 - .02), .7, .9, laeden=False)
    tuer(m, ort(0, 1, 3.35), 1.2, 2.2)
    for i in range(6): m.rund(2.75 * (1 - i / 6.6) + .1, 2.75 * (1 - (i + 1) / 6.6), .62, DACH, ort(0, 10.6 + i * .58, 0), ecken=14, fase=0, streu=.08)
    m.kugel((.2, .25, .2), MESSING, ort(0, 14.3, 0), fein=2); m.rund(.28, .24, 1.7, HOLZ_D, ort(0, 10.9, 1.8) @ dreh(x=90), ecken=8, fase=.03, seg=1)
    f = Modell('fluegel', 10); f.rund(.42, .3, .5, HOLZ_D, dreh(x=90), ecken=10, fase=.06, seg=1)
    for i in range(4):
        o = dreh(z=i * 90 + 20); brett(f, (.2, 7.4, .16), HOLZ_D, o @ ort(0, 3.8, .1))
        for j in range(8): brett(f, (1.5, .08, .08), HOLZ, o @ ort(.62, 1.6 + j * .78, .12))
        brett(f, (.08, 5.7, .08), HOLZ, o @ ort(1.34, 4.35, .12)); brett(f, (1.25, 5.5, .05), CREME, o @ ort(.66, 4.35, .04) @ dreh(y=8)); brett(f, (1.25, .5, .06), ROT, o @ ort(.66, 6.3, .055) @ dreh(y=8))
    return [m, f]

def kleinkram():
    b = Modell('brunnen', 11); n = 12
    for k in range(3):
        for i in range(n): a = (i + k * .5) * 360 / n; b.kiste((.86, .34, .42), b.r.choice(STEIN), dreh(y=a) @ ort(0, .17 + k * .33, 1.5), fase=.06, seg=1, wackel=.02, streu=.09)
    b.rund(1.4, 1.4, .06, '#3f8fb8', ort(0, .72, 0), ecken=14, fase=0)
    for x in (-1, 1): brett(b, (.2, 2.9, .2), HOLZ_D, ort(x * 1.5, 1.45, 0)); balken(b, (x * 1.5, 2.1, 0), (x * .9, 2.8, 0), .12)
    ziegeldach(b, 3.2, 1.9, .95, 2.75, ueber=.25, reihen=3, spalten=5, teil=0); b.rund(.1, .1, 3, HOLZ, ort(-1.5, 2.2, 0) @ dreh(z=-90), ecken=8, fase=0); brett(b, (.03, .9, .03), EISEN, ort(0, 1.75, 0)); b.rund(.2, .25, .36, HOLZ_H, ort(0, 1.1, 0), ecken=10, fase=.02, seg=1)
    s = Modell('marktstand', 12)
    for x in (-1.5, 1.5): [brett(s, (.12, h, .12), HOLZ_D, ort(x, h / 2, z)) for z, h in ((.9, 2.2), (-.9, 2.7))]
    for i in range(7): brett(s, (.47, .07, 2.5), '#4f7f8a' if i % 2 else CREME, ort(-1.41 + i * .47, 2.5, .05) @ dreh(x=15), teil=3 if i % 2 else 0, streu=.03); brett(s, (.47, .32, .05), '#4f7f8a' if i % 2 else CREME, ort(-1.41 + i * .47, 2.02, 1.26), teil=3 if i % 2 else 0)
    brett(s, (3.2, .12, 1.0), HOLZ, ort(0, .95, .6)); brett(s, (3.1, .85, .1), HOLZ_H, ort(0, .47, 1.0))
    for i, f in enumerate(('#e5533f', '#f0a53a', '#7fb648', '#c85a8e')):
        brett(s, (.66, .14, .74), HOLZ_D, ort(-1.14 + i * .76, 1.08, .6)); [s.kugel((.11, .11, .11), f, ort(-1.36 + i * .76 + (j % 3) * .2, 1.2 + (j == 4) * .09, .38 + (j // 3) * .2), fein=1) for j in range(9)]
    br = Modell('bruecke', 13)  # läuft entlang z, 9 m Spannweite
    N = 9
    for i in range(N):
        t = (i + .5) / N; z = -5.4 + 10.8 * t; y = 1.35 * math.sin(math.pi * t) + .1; w = math.degrees(math.atan2(1.35 * math.pi / 10.8 * math.cos(math.pi * t), 1)); o = ort(0, y, z) @ dreh(x=-w); br.kiste((3.6, .5, 1.24), br.r.choice(STEIN), o, fase=.06, seg=1, streu=.07)
        for x in (-1, 1): br.kiste((.42, .78, 1.2), br.r.choice(STEIN), o @ ort(x * 1.75, .5, 0), fase=.07, seg=1, wackel=.02, streu=.09)
    for x in (-1.7, 1.7):
        for i in range(9): a = math.pi * (i + .5) / 9; br.kiste((.5, .7, 1.35), br.r.choice(STEIN), ort(x, -1.7 + 2.75 * math.sin(a), 3.6 * math.cos(a)) @ dreh(x=-math.degrees(a) + 90), fase=.07, seg=1, streu=.09)
    for z in (-5.3, 5.3): [br.kiste((.7, 1.5, .7), STEIN[2], ort(x * 1.8, .5, z), fase=.09, seg=1) for x in (-1, 1)]
    z = Modell('zaun', 14)  # 3 m
    for x in (-1.5, 0): z.kiste((.13, 1.15, .13), HOLZ_D, ort(x, .5, 0) @ dreh(z=z.r.uniform(-4, 4)), fase=.02, seg=1)
    for y in (.45, .85): brett(z, (3.05, .12, .07), HOLZ, ort(0, y, .06) @ dreh(z=z.r.uniform(-1.5, 1.5)))
    h = Modell('heuballen', 15); h.rund(.75, .75, 1.3, '#e3bd55', ort(-.65, .72, 0) @ dreh(z=-90), ecken=16, fase=.12); [h.rund(R, R, .03, '#c9983c', ort(.64, .72, 0) @ dreh(z=-90), ecken=14, fase=0) for R in (.55, .3)]
    k = Modell('karren', 16); brett(k, (1.4, .1, 2.4), HOLZ, ort(0, .85, 0)); [brett(k, (.08, .4, 2.4), HOLZ_H, ort(x * .7, 1.05, 0)) for x in (-1, 1)]; [balken(k, (x * .5, .85, 1.2), (x * .4, .35, 2.9), .1) for x in (-1, 1)]
    for x in (-1, 1):
        o = ort(x * .85, .6, -.2) @ dreh(z=90); k.rund(.6, .6, .1, HOLZ_D, o @ ort(0, -.05, 0), ecken=16, fase=.02, seg=1); k.rund(.47, .47, .12, HOLZ_H, o @ ort(0, -.06, 0), ecken=16, fase=0); k.rund(.14, .14, .24, HOLZ_D, o @ ort(0, -.12, 0), ecken=8, fase=0)
    laub(k, [(0, 1.1, 0, .55), (-.2, 1.2, -.6, .5), (.2, 1.15, .5, .5)], '#e3bd55', fein=2, rauh=.12)
    l = Modell('strassenlaterne', 17); l.kiste((.3, .3, .3), '#8f8a86', ort(0, .1, 0), fase=.04, seg=1); brett(l, (.13, 3.0, .13), HOLZ_D, ort(0, 1.6, 0)); l.rund(.16, .22, .42, LICHT, ort(0, 3.1, 0), ecken=6, fase=0, glut=1.); l.rund(.32, .05, .22, EISEN, ort(0, 3.52, 0), ecken=6, fase=0); l.rund(.2, .2, .06, EISEN, ort(0, 3.05, 0), ecken=6, fase=0)
    d = Modell('dachschaden', 18)  # liegt auf einer Dachfläche: y zeigt vom Dach weg
    d.platte([(math.cos(a) * r, math.sin(a) * r * .8) for a, r in zip([i * math.tau / 9 for i in range(9)], (1.1, .8, 1.15, .85, 1.0, .75, 1.1, .9, .8))], .05, '#2a2230', ort(0, .06, 0) @ dreh(x=-90), fase=0, streu=0)
    for x, w in ((-.55, 6), (.05, -9), (.6, 4)): brett(d, (.3, .07, 2.4), HOLZ_H, ort(x, .16, 0) @ dreh(y=w, z=d.r.uniform(-4, 4)), streu=.12)
    brett(d, (2.2, .07, .26), HOLZ, ort(0, .23, .3) @ dreh(y=14)); [brett(d, (.34, .08, .4), DACH, ort(d.r.uniform(-1.6, 1.6), .1, d.r.uniform(.7, 1.6)) @ dreh(y=d.r.uniform(0, 90), x=8), streu=.15) for _ in range(5)]
    w = Modell('acker_korn', 19)  # 12 x 9 m
    for i in range(11):
        for j in range(8): laub(w, [(0, .25, 0, .62), (.4, .3, .1, .5), (-.4, .25, -.1, .5)], '#d9a83c', ort((j - 3.5) * 1.5, 0, (i - 5) * .82) @ dreh(y=w.r.uniform(-15, 15)), fein=1, rauh=.2, farbe2='#f2d36b', streu=.06)
    g = Modell('acker_kohl', 20)
    for i in range(7):
        brett(g, (12, .3, .75), '#7a5238', ort(0, .0, (i - 3) * 1.3) @ dreh(z=0), streu=.06, unten=1.05)
        for j in range(13): g.kugel((.3, .24, .3), '#5f9e4a' if i % 2 else '#8fbf4a', ort((j - 6) * .92 + g.r.uniform(-.1, .1), .27, (i - 3) * 1.3), fein=1, beule=.35, streu=.1)
    return [b, s, br, z, h, k, l, d, w, g]

if __name__ == '__main__':
    leeren()
    for m in haeuser(): m.netz(weite=2.2, boden=0)
    for m in kirche() + windmuehle(): m.netz(weite=3, staerke=.5, boden=0 if m.name in ('kirche', 'windmuehle') else None)
    for m in kleinkram(): m.netz(weite=1.2, boden=0 if m.name not in ('dachschaden', 'bruecke') else None)
    for m in schatten(): m.netz(ao=0)
    speichern(sys.argv[-1])
