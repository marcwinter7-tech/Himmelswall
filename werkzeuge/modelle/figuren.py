"""Die Menschen von der Mauer, 1,75 m groß, Blick nach +z. "mensch" mit Kapuze und Umhang, "mensch_b" Schützin mit Federhut, "mensch_c" Dorfbewohner mit Bart.
Körperteile (UV2.x): 1/2 Beine, 3/4 Arme, 5 Kopf, 8 Augen. UV2.y: 1 unterhalb von Knie und Ellbogen, beim Umhang nach unten zunehmend.
Gelenke stehen in brocken_bau.gd (GELENKE) und mensch.gdshaderinc und müssen dazu passen."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from weich import *

LEDER, LEDER_H, LEDER_D = '#8b5632', '#b98350', '#5b3521'
MESSING, LEINEN, HOSE, DUNKEL = '#d9a441', '#cdb68a', '#5a4a66', '#2a1f2c'
STOFF = '#8f8f8f' # einfärbbar
ROT, CREME = '#c8433a', '#f3e6cf'
GROB, FEIN = .030, .0185
ELLBOGEN, KNIE = 1.02, .43

def streifen(P, N, C): # feine Webstruktur
    return C * (1 + .035 * np.sin(P[:, 1] * 160))[:, None]

def beine(m, hose, stiefel, kniehose=False):
    knick = lambda P: np.clip((KNIE - P[:, 1]) / .07 + .5, 0, 1)
    for s, t in ((-1, 1), (1, 2)):
        w = Weich(.02); w.kette([(s * .095, .76, 0), (s * .110, KNIE, .012), (s * .115, .20, -.006)], [.092, .074, .064], farbe=hose); w.in_modell(m, GROB, teil=t, biege=knick)
        w = Weich(.03); w.kette([(s * .115, .33, .0), (s * .117, .13, -.008)], [.084, .070], farbe=stiefel); w.kapsel((s * .118, .078, -.022), (s * .128, .070, .115), .064, .056, farbe=stiefel, platt=(1, .95, 1)); w.kapsel((s * .117, .16, -.006), (s * .120, .088, .03), .066, .062, farbe=stiefel)
        w.in_modell(m, GROB * .82, teil=t, biege=lambda P: np.ones(len(P)))
        m.kiste((.112, .030, .225), DUNKEL, ort(s * .122, .015, .040), fase=.013, teil=t, biege=lambda c: 1., streu=0)
        ring(m, .083, .016, LEDER_H, ort(s * .115, .335, .001), teil=t, biege=lambda c: 1.); ring(m, .072, .008, LEDER_D, ort(s * .117, .135, .004), teil=t, biege=lambda c: 1.)

def ring(m, r, dick, farbe, o=Matrix(), sx=1., sz=1., ecken=16, rund=6, **k):
    bm = bmesh.new(); R = [[bm.verts.new(((r + dick * math.cos(b)) * math.cos(a) * sx, dick * 1.2 * math.sin(b), (r + dick * math.cos(b)) * math.sin(a) * sz)) for b in [j * math.tau / rund for j in range(rund)]] for a in [i * math.tau / ecken for i in range(ecken)]]
    for i in range(ecken):
        for j in range(rund): bm.faces.new((R[i][j], R[i][(j + 1) % rund], R[(i + 1) % ecken][(j + 1) % rund], R[(i + 1) % ecken][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); return m.dazu(bm, farbe, o, **k)

def arme(m, aermel, handschuh, tint=0., kurz=False, haut='#e8b088', offen=False):
    knick = lambda P: np.clip((ELLBOGEN - P[:, 1]) / .06 + .5, 0, 1); eins = lambda c: 1.
    for s, t in ((-1, 3), (1, 4)):
        x = .285 * s; e = (s * .318, ELLBOGEN, -.012); h = (s * .322, .815, .020)
        w = Weich(.02); w.kette([(x, 1.232, 0), e, (h[0], .93, .002)] if not kurz else [(x, 1.235, 0), (e[0], 1.05, -.010)], [.068, .056, .059] if not kurz else [.070, .068], farbe=aermel); w.in_modell(m, GROB * .82, teil=t, tint=tint, biege=knick, male=streifen)
        if kurz: w = Weich(.02); w.kette([(e[0], 1.09, -.010), e, h], [.052, .050, .042], farbe=haut); w.in_modell(m, GROB * .82, teil=t, biege=knick)
        else:
            w = Weich(.01); w.kette([(e[0], .950, .000), h], [.063, .052], farbe=LEDER); w.kasten((e[0], 1.052, 0), (.3, .2, .3), rund=.005, weg=True, k=.004); w.in_modell(m, GROB * .82, teil=t, biege=lambda P: np.ones(len(P)))
            for y, r in ((.945, .064), (.840, .054)): ring(m, r, .0085, LEDER_H, ort(s * .3205, y, .006), ecken=14, rund=5, teil=t, biege=eins)
            m.kiste((.022, .034, .034), MESSING, ort(s * .381, .895, .008), fase=.006, teil=t, biege=eins, streu=0)
        if offen and s < 0: # offene Hand zum Winken
            o = Vector((s * .322, .755, .030)); w = Weich(.010); w.kugel(o, (.026, .050, .046), farbe=handschuh); w.kapsel((h[0], .81, .018), o, .038, .034, farbe=handschuh, k=.03)
            for i in range(4): z = -.032 + i * .0215; w.kette([o + Vector((0, -.030, z)), o + Vector((-s * .004, -.098 + .008 * abs(i - 1.5), z * 1.45))], [.0160, .0140], farbe=handschuh, k=.004)
            w.kette([o + Vector((0, .020, .036)), o + Vector((0, -.012, .082))], [.0185, .0150], farbe=handschuh, k=.008); w.in_modell(m, .0150, teil=t, biege=lambda P: np.ones(len(P))); continue
        # Faust: hält Bogen und Pistole, der Griff läuft von hinten nach vorn hindurch
        w = Weich(.010); o = Vector((s * .322, .735, .032)); w.kugel(o + Vector((s * .012, .022, 0)), (.040, .054, .050), farbe=handschuh); w.kapsel((h[0], .81, .018), o + Vector((s * .008, .03, 0)), .040, .042, farbe=handschuh, k=.03)
        for i in range(4):
            z = -.034 + i * .0235; w.kette([o + Vector((s * .020, -.026, z)), o + Vector((-s * .012, -.042, z)), o + Vector((-s * .034, -.012, z))], [.0165, .0165, .0145], farbe=handschuh, k=.004)
        w.kette([o + Vector((-s * .010, .034, .038)), o + Vector((-s * .036, .012, .052)), o + Vector((-s * .040, -.010, .040))], [.019, .0165, .0145], farbe=handschuh, k=.006)
        w.in_modell(m, .0175, teil=t, biege=lambda P: np.ones(len(P)))

def kopf(m, haut, haare, augen, braue, y=1.525, ohren=False, laecheln=1.):
    w = Weich(.03); w.kugel((0, y, 0), (.172, .182, .166), farbe=haut); w.kugel((0, y - .095, .040), (.104, .092, .112), farbe=haut, k=.06)
    for s in (-1, 1):
        w.kugel((s * .080, y - .055, .092), (.060, .052, .055), farbe=haut)
        if ohren: w.kugel((s * .172, y - .012, -.006), (.024, .042, .034), farbe=haut, k=.012)
    w.kapsel((0, y - .16, .005), (0, 1.27, -.01), .070, .078, farbe=haut)
    w.kugel((0, y - .028, .168), (.027, .024, .030), farbe=haut, k=.014)
    rot = hexf('#e0705a')
    def wangen(P, N, C):
        q = np.exp(-(((np.abs(P[:, 0]) - .098) / .034) ** 2 + ((P[:, 1] - (y - .058)) / .026) ** 2)) * np.clip(N[:, 2] * 2, 0, 1); q = np.maximum(q, .55 * np.exp(-((P[:, 0] / .024) ** 2 + ((P[:, 1] - y + .03) / .024) ** 2)) * (P[:, 2] > .17)); return C * (1 - .5 * q)[:, None] + rot * (.5 * q)[:, None]
    w.in_modell(m, FEIN, teil=5, male=wangen)
    for s in (-1, 1): # große, freundliche Augen
        o = ort(s * .066, y + .022, .146) @ dreh(y=s * 17)
        m.kugel((.0375, .0465, .020), '#fffaf0', o, fein=3, teil=8, streu=0, glut=.12); m.kugel((.0235, .0330, .012), augen, o @ ort(-s * .005, -.002, .0125), fein=2, teil=8, streu=0); m.kugel((.0145, .0215, .009), '#1c1420', o @ ort(-s * .005, -.002, .0175), fein=2, teil=8, streu=0); m.kugel((.0080, .0090, .005), '#ffffff', o @ ort(s * .004, .012, .0240), fein=1, teil=8, streu=0, glut=.5)
        m.rohr([(s * .030, y + .083, .158), (s * .066, y + .096, .152), (s * .108, y + .080, .128)], [.0085, .0115, .0060], braue, ecken=6, teil=5, streu=0)
    if laecheln: m.rohr([(-.048, y - .083, .152), (-.026, y - .100, .160), (0, y - .106, .163), (.026, y - .100, .160), (.048, y - .083, .152)], [.0035, .0065, .0072, .0065, .0035], '#7a2f35', ecken=6, teil=5, streu=0)

def umhang(m, laenge=.62, oben=1.30, farbe=STOFF):
    """Tuch um den Rücken, mit Falten und Dicke. UV2.y wächst nach unten"""
    nu, nv = 20, 10; bm = bmesh.new(); L = []
    for seite in (0, 1):
        F = []
        for j in range(nv + 1):
            v = j / nv; Z = []
            for i in range(nu + 1):
                u = i / nu * 2 - 1; a = u * (1.45 + .25 * v); falte = math.cos(u * 11.5) * .024 * v ** 1.2; rx = .225 + .125 * v ** .8 + falte - seite * .016; rz = .165 + .125 * v + falte - seite * .016
                Z.append(bm.verts.new((math.sin(a) * rx * (1.04 if j else 1), oben - laenge * v - .10 * (1 - v) * abs(u) ** 2 - .022 * v * math.cos(u * 11.5 + 1.2), -math.cos(a) * rz + .01)))
            F.append(Z)
        L.append(F)
    q = lambda *x: bm.faces.new(x)
    for j in range(nv):
        for i in range(nu): q(L[0][j][i], L[0][j][i + 1], L[0][j + 1][i + 1], L[0][j + 1][i]); q(L[1][j][i], L[1][j + 1][i], L[1][j + 1][i + 1], L[1][j][i + 1])
        for i in (0, nu): q(L[0][j][i], L[0][j + 1][i], L[1][j + 1][i], L[1][j][i])
    for j in (0, nv):
        for i in range(nu): q(L[0][j][i], L[0][j][i + 1], L[1][j][i + 1], L[1][j][i])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update()
    m.dazu(bm, farbe, tint=1., streu=0, biege=lambda c: min(1., max(0., (oben - c.y) / laenge)), farbe2='#6f6f6f', misch=lambda c, n: .9 if (c.x * n.x + (c.z) * n.z) < 0 else 0.)

def guertel(m, y, rx, rz, tasche=1):
    ring(m, 1., .022, LEDER_D, ort(0, y, 0) @ Matrix.Diagonal((rx, 1, rz, 1)), ecken=24, rund=8, streu=0)
    m.kiste((.078, .068, .020), MESSING, ort(0, y, rz + .020), fase=.010, streu=0); m.kiste((.044, .036, .014), LEDER_D, ort(0, y, rz + .027), fase=.006, streu=0)
    if tasche: w = Weich(.015); o = Vector((tasche * (rx * .72), y - .055, rz * .72)); w.kasten(o, (.095, .100, .060), dreh(y=tasche * 38), rund=.024, farbe=LEDER); w.in_modell(m, .021); m.kiste((.094, .046, .064), LEDER_H, ort(o.x, o.y + .032, o.z) @ dreh(y=tasche * 38), fase=.014, streu=0); m.kugel((.010, .010, .008), MESSING, ort(o.x, o.y + .012, o.z) @ dreh(y=tasche * 38) @ ort(0, 0, .034), fein=1, streu=0)

def koecher(m, o):
    m.drehteil([(0, -.17), (.040, -.168), (.050, -.155), (.056, .10), (.066, .13), (.060, .145), (.048, .143), (.046, .05)], LEDER, o, ecken=14); ring(m, .057, .008, LEDER_H, o @ ort(0, .07, 0), ecken=14, rund=5); ring(m, .051, .008, MESSING, o @ ort(0, -.12, 0), ecken=14, rund=5)
    for i, (x, z) in enumerate(((-.02, .014), (.02, .010), (0, -.020), (-.004, .022))):
        q = o @ ort(x, .13, z) @ dreh(x=m.r.uniform(-7, 7), z=m.r.uniform(-7, 7)); m.rohr([(0, -.05, 0), (0, .15, 0)], .0055, '#d8b27c', ecken=5, m=q)
        for w in range(3): m.platte([(.004, .050), (.024, .058), (.024, .125), (.004, .145)], .004, ROT if (w + i) % 3 == 0 else CREME, q @ dreh(y=w * 120), fase=0, streu=0)

def _hoodrand(a):
    """Punkt auf dem Rand der Kapuzenöffnung: dort schneiden sich Haube und Ausschnitt"""
    for i in range(400):
        r = .26 - i * .0005; x = r * math.sin(a); y = 1.505 + r * math.cos(a); q = 1 - (x / .216) ** 2 - ((y - 1.545) / .222) ** 2
        if q > 0 and (x / .138) ** 2 + ((y - 1.505) / .172) ** 2 + ((-.022 + .206 * q ** .5 - .180) / .190) ** 2 < 1: return x * 1.02, y + .004 * math.cos(a), -.022 + .206 * q ** .5 + .002
    return 0, 1.5, .1

def mensch():
    m = Modell('mensch', 3); beine(m, HOSE, LEDER); arme(m, '#e2d2ae', LEDER)
    w = Weich(.04); w.kette([(0, 1.18, 0), (0, 1.0, .0), (0, .84, 0)], [.158, .138, .150], farbe=LEINEN, platt=(1.18, 1, .88)); w.kapsel((-.200, 1.235, -.005), (.200, 1.235, -.005), .078, farbe=LEINEN); w.kapsel((0, .84, 0), (0, .705, 0), .158, .192, farbe=LEINEN, platt=(1.12, 1, .92)); w.kasten((0, .55, 0), (.6, .22, .6), weg=True, rund=.01, k=.02)
    w.in_modell(m, GROB, male=streifen); ring(m, 1., .014, ROT, ort(0, .665, 0) @ Matrix.Diagonal((.210, 1, .172, 1)), ecken=22, rund=5)
    guertel(m, .87, .190, .150, 1); m.rohr([(.17, 1.26, .08), (.08, 1.12, .150), (-.06, .98, .146), (-.15, .90, .115)], [.016, .018, .018, .016], LEDER_D, ecken=6)
    koecher(m, ort(-.235, .775, -.035) @ dreh(x=12, z=-7))
    kopf(m, '#e8b088', '#6b3f24', '#3f7fae', '#6b3f24')
    # Strähnen unter der Kapuze
    w = Weich(.012)
    for x, y, r in ((-.095, 1.640, .046), (-.045, 1.660, .046), (.010, 1.664, .045), (.064, 1.655, .044), (.108, 1.630, .040)): w.kapsel((x * .92, y - .015, .100), (x * .92 + .020, y - .062, .150), r * .82, .014, farbe='#7a4526')
    w.in_modell(m, FEIN, teil=5)
    # Kapuze mit Zipfel, vorn offen, geht in den Kragen über
    w = Weich(.05); w.kugel((0, 1.545, -.022), (.216, .222, .206), farbe=STOFF); w.kapsel((0, 1.62, -.13), (0, 1.55, -.285), .105, .040, farbe=STOFF); w.kapsel((0, 1.42, -.03), (0, 1.33, -.01), .165, .150, farbe=STOFF, platt=(1.1, 1, 1))
    w.kugel((0, 1.505, .180), (.138, .172, .190), weg=True, k=.030)
    w.in_modell(m, FEIN * 1.1, teil=5, tint=1., verlauf=.12)
    m.rohr([_hoodrand(math.radians(-128 + i * 256 / 20)) for i in range(21)], .0125, CREME, ecken=7, teil=5, streu=0)
    # Kragen und Brosche
    w = Weich(.03); w.kugel((0, 1.285, -.005), (.262, .078, .178), farbe=STOFF); w.kugel((0, 1.255, .02), (.205, .070, .165), farbe=STOFF); w.in_modell(m, GROB, tint=1.)
    m.kugel((.030, .030, .014), MESSING, ort(0, 1.262, .176), fein=2, streu=0); m.kugel((.016, .016, .010), '#3f8fd9', ort(0, 1.262, .187), fein=2, streu=0)
    umhang(m); return m

def mensch_b():
    m = Modell('mensch_b', 5); beine(m, '#6e5a48', '#7a4630'); arme(m, CREME, LEDER, offen=True)
    w = Weich(.04); w.kette([(0, 1.18, 0), (0, 1.01, .0), (0, .85, 0)], [.148, .122, .142], farbe=STOFF, platt=(1.18, 1, .88)); w.kapsel((-.190, 1.235, -.005), (.190, 1.235, -.005), .074, farbe=STOFF); w.kapsel((0, .84, 0), (0, .66, 0), .150, .205, farbe=STOFF, platt=(1.10, 1, .92)); w.kasten((0, .50, 0), (.6, .22, .6), weg=True, rund=.01, k=.02)
    w.in_modell(m, GROB, tint=1., male=streifen, welle=lambda P: .010 * np.cos(np.arctan2(P[:, 2], P[:, 0]) * 9) * np.clip((.82 - P[:, 1]) * 6, 0, 1)); ring(m, 1., .013, CREME, ort(0, .615, 0) @ Matrix.Diagonal((.224, 1, .188, 1)), ecken=22, rund=5)
    guertel(m, .885, .178, .140, -1); m.rohr([(-.16, 1.27, .07), (-.06, 1.12, .136), (.07, .98, .132), (.14, .91, .10)], [.016, .018, .018, .016], LEDER_D, ecken=6); koecher(m, ort(-.06, 1.16, -.205) @ dreh(x=-8, z=24))
    kopf(m, '#c98a5e', '#8c3f22', '#4d7a3a', '#7a3318', ohren=True)
    w = Weich(.03); H = '#a34a24' # Haare mit dickem Zopf nach vorn
    w.kugel((0, 1.565, -.036), (.186, .180, .172), farbe=H); w.kugel((0, 1.500, .180), (.130, .150, .160), weg=True, k=.02); w.kapsel((-.115, 1.64, .075), (-.158, 1.50, .070), .050, .026, farbe=H, k=.012); w.kapsel((.10, 1.655, .08), (.162, 1.52, .062), .052, .026, farbe=H, k=.012); w.kapsel((.02, 1.675, .10), (-.075, 1.632, .128), .045, .024, farbe=H, k=.010)
    for i in range(6):
        t = i / 5; w.kugel((.150 + .035 * math.sin(t * 2.6), 1.43 - .055 * i, -.075 + .165 * t), (.044 - .012 * t,) * 3, farbe=H, k=.006)
    w.in_modell(m, FEIN, teil=5); ring(m, .026, .009, ROT, ort(.172, 1.152, .098) @ dreh(x=-20), ecken=10, rund=5, teil=5); m.kugel((.022, .042, .022), H, ort(.170, 1.105, .108), fein=1, teil=5)
    # Filzhut mit Feder
    o = ort(0, 1.655, -.015) @ dreh(x=-9, z=-5); m.drehteil([(0, .0), (.150, -.004), (.232, -.022), (.246, -.010), (.232, .004), (.168, .020), (.158, .080), (.120, .122), (.055, .128), (0, .118)], '#5d7a3c', o, ecken=22, teil=5, streu=0); ring(m, .166, .013, LEDER_D, o @ ort(0, .032, 0), ecken=22, rund=5, teil=5)
    q = o @ ort(-.160, .040, -.02) @ dreh(x=-38, z=16); m.platte([(0, 0), (.028, .05), (.036, .13), (.024, .22), (0, .27), (-.022, .20), (-.030, .12), (-.012, .10), (-.022, .05)], .006, ROT, q @ dreh(y=70), fase=.002, teil=5, streu=0); m.rohr([(0, -.02, 0), (0, .24, 0)], .0045, CREME, ecken=5, m=q, teil=5)
    # Halstuch
    w = Weich(.02); w.kugel((0, 1.300, .004), (.165, .050, .140), farbe=ROT); w.kapsel((.03, 1.28, .125), (.06, 1.19, .155), .032, .020, farbe=ROT); w.kapsel((.02, 1.28, .125), (-.03, 1.20, .158), .030, .017, farbe=ROT); w.in_modell(m, .021); return m

def mensch_c():
    m = Modell('mensch_c', 8); beine(m, '#4f5a6e', '#6b4226'); arme(m, CREME, '#e8b48e', kurz=True, haut='#e8b48e')
    w = Weich(.05); w.kette([(0, 1.18, -.005), (0, 1.0, .010)], [.166, .178], farbe=CREME, platt=(1.18, 1, .90)); w.kapsel((-.200, 1.235, -.005), (.200, 1.235, -.005), .078, farbe=CREME); w.kugel((0, .94, .035), (.212, .185, .190), farbe=CREME); w.kapsel((0, .84, 0), (0, .73, 0), .178, .180, farbe=CREME, platt=(1.1, 1, .92)); w.kasten((0, .58, 0), (.6, .22, .6), weg=True, rund=.01, k=.02); w.in_modell(m, GROB, male=streifen)
    # Weste, einfärbbar, vorn offen, und Lederschürze
    w = Weich(.05); w.kette([(0, 1.18, -.008), (0, 1.0, .0)], [.180, .190], farbe=STOFF, platt=(1.18, 1, .90)); w.kapsel((-.195, 1.235, -.008), (.195, 1.235, -.008), .090, farbe=STOFF); w.kugel((0, .94, .022), (.224, .185, .192), farbe=STOFF); w.kasten((0, 1.0, .25), (.17, .80, .30), rund=.02, weg=True, k=.02); w.kasten((0, .70, 0), (.7, .22, .6), rund=.01, weg=True, k=.02); w.in_modell(m, GROB, tint=1.)
    for y in (1.12, 1.02): m.kugel((.013, .013, .009), MESSING, ort(.098, y, .205 - (y - 1.02) * .30), fein=1, streu=0)
    bm = bmesh.new(); V = [[bm.verts.new((x * b, y, z + .012 - abs(x) ** 2 * .050 + d)) for x in [i / 4 - 1 for i in range(9)]] for d in (0, -.014) for y, b, z in ((1.08, .080, .205), (.98, .105, .232), (.88, .150, .222), (.76, .165, .212), (.62, .160, .218), (.50, .150, .222))]
    for i in range(8):
        for j in range(5): bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i])); bm.faces.new((V[j + 6][i], V[j + 7][i], V[j + 7][i + 1], V[j + 6][i + 1]))
    for j in range(5): bm.faces.new((V[j][0], V[j + 1][0], V[j + 7][0], V[j + 6][0])); bm.faces.new((V[j][8], V[j + 6][8], V[j + 7][8], V[j + 1][8]))
    for i in range(8): bm.faces.new((V[0][i], V[6][i], V[6][i + 1], V[0][i + 1])); bm.faces.new((V[5][i], V[5][i + 1], V[11][i + 1], V[11][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); m.dazu(bm, LEDER, streu=0, verlauf=.1); m.kiste((.17, .085, .016), LEDER_H, ort(0, .70, .235), fase=.007, streu=0)
    ring(m, 1., .017, LEDER_D, ort(0, .875, .010) @ Matrix.Diagonal((.216, 1, .198, 1)), ecken=24, rund=6, streu=0)
    kopf(m, '#e8b48e', '#8d8478', '#5a4630', '#9a9086', ohren=True, laecheln=0.)
    w = Weich(.03); B = '#a89d90' # Voller Bart und Haarkranz
    w.kugel((0, 1.405, .075), (.148, .105, .108), farbe=B); w.kapsel((0, 1.37, .10), (0, 1.27, .13), .085, .040, farbe=B); w.kapsel((-.145, 1.52, .030), (-.120, 1.43, .070), .032, .050, farbe=B); w.kapsel((.145, 1.52, .030), (.120, 1.43, .070), .032, .050, farbe=B); w.kugel((0, 1.458, .20), (.060, .026, .060), weg=True, k=.012)
    w.kapsel((-.070, 1.452, .160), (-.006, 1.474, .186), .015, .023, farbe=CREME, k=.008); w.kapsel((.070, 1.452, .160), (.006, 1.474, .186), .015, .023, farbe=CREME, k=.008); w.kugel((0, 1.545, -.062), (.182, .130, .140), farbe=B)
    w.in_modell(m, .0145, teil=5, welle=lambda P: .004 * np.sin(P[:, 0] * 130 + np.sin(P[:, 1] * 40)) * (P[:, 1] < 1.46)); m.rohr([(-.030, 1.437, .180), (0, 1.430, .186), (.030, 1.437, .180)], [.004, .008, .004], '#7a2f35', ecken=6, teil=5, streu=0)
    # Wollmütze mit Bommel
    o = ort(0, 1.625, -.020) @ dreh(x=-12); m.drehteil([(0, -.01), (.176, -.012), (.198, .004), (.200, .030), (.186, .052), (.176, .056), (.160, .100), (.115, .145), (.055, .166), (0, .170)], '#3f7a86', o, ecken=24, teil=5, streu=0, farbe2='#e6c46a', misch=lambda c, n: 1. if c.y < 1.665 + (c.z + .02) * .21 else 0.); m.kugel((.050, .046, .050), CREME, o @ ort(0, .185, 0), beule=.25, welle=4, fein=2, teil=5); return m

def stern():
    """Kreist um den Kopf, wenn jemand benommen ist"""
    m = Modell('stern', 1); p = []
    for i in range(10): a = i * math.tau / 10 + math.pi / 2; r = .075 if i % 2 == 0 else .036; p.append((math.cos(a) * r, math.sin(a) * r))
    return m.platte(p, .030, '#ffd23f', fase=.009, glut=.55, streu=0)

if __name__ == '__main__':
    leeren()
    for f in (mensch, mensch_b, mensch_c):
        m = f(); H = 1.36 # Comicfigur: Kopf samt Hut etwas größer
        m.v = [(x * 1.12, H + (y - H) * 1.12, z * 1.12) if t[0] in (5, 8) else (x, y, z) for (x, y, z), t in zip(m.v, m.uv2)]
        m.netz(ao=36, weite=.35, staerke=.62, boden=0)
    stern().netz(ao=0); speichern(sys.argv[-1])
