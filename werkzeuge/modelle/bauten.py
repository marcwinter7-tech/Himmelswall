"""Bauten auf der Mauer: Kiosk, Glocke, Schützenturm. Alles schaut nach -z (zum Schlachtfeld), Maße passen zu src/daten/orte.gd."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from weich import *

HOLZ, HOLZ2, HOLZ_D, HOLZ_H = '#9a6a42', '#8a5c38', '#6f4a30', '#c08a58'
MESSING, MESSING_H, MESSING_D = '#d9a441', '#ffd97a', '#a87428'
STAHL, STAHL_H, STAHL_D = '#59657f', '#8f9cb5', '#3b4258'
ROT, CREME, STEIN, STEIN_D = '#c8433a', '#f3e6cf', '#a39a8d', '#6d6872'
LEDER, SEIL = '#8b5632', '#cbb184'

def reif(m, r, dick, farbe, o=Matrix(), ecken=18, rund=6, **k):
    bm = bmesh.new(); R = [[bm.verts.new(((r + dick * math.cos(b)) * math.cos(a), dick * math.sin(b), (r + dick * math.cos(b)) * math.sin(a))) for b in [j * math.tau / rund for j in range(rund)]] for a in [i * math.tau / ecken for i in range(ecken)]]
    for i in range(ecken):
        for j in range(rund): bm.faces.new((R[i][j], R[i][(j + 1) % rund], R[(i + 1) % ecken][(j + 1) % rund], R[(i + 1) % ecken][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); return m.dazu(bm, farbe, o, **k)

def balken(m, a, b, d, farbe=HOLZ_D, t=None, **k):
    """Kantholz von a nach b"""
    a, b = Vector(a), Vector(b); v = b - a; q = Vector((0, 1, 0)).rotation_difference(v).to_matrix().to_4x4()
    return m.kiste((d, v.length, t or d), farbe, Matrix.Translation((a + b) / 2) @ q, fase=min(d, t or d) * .16, wackel=d * .03, **k)

def bretter(m, b, h, n, d, farbe, o, quer=False, luft=.012, **k):
    """Bretterwand b breit (x), h hoch (y), Mitte bei o"""
    for i in range(n):
        if quer: w = h / n; m.kiste((b, w - luft, d), farbe if i % 2 else HOLZ2, o @ ort(0, -h / 2 + (i + .5) * w, m.r.uniform(-.006, .006)) @ dreh(z=m.r.uniform(-.35, .35)), fase=.012, wackel=.004, streu=.07, **k)
        else: w = b / n; m.kiste((w - luft, h, d), farbe if i % 2 else HOLZ2, o @ ort(-b / 2 + (i + .5) * w, 0, m.r.uniform(-.006, .006)) @ dreh(z=m.r.uniform(-.3, .3)), fase=.012, wackel=.004, streu=.07, **k)

def stoffbahn(m, x0, x1, linie, farbe, zacke=.13):
    """Eine Bahn des Sonnendachs: folgt der Linie (y, z), hängt zwischen den Latten durch, vorn mit runder Zunge"""
    bm = bmesh.new(); nx = 6; V = []; n = len(linie)
    for lage in (0, 1):
        F = []
        for j, (y, z) in enumerate(linie):
            Z = []
            for i in range(nx + 1):
                u = i / nx; bauch = -.018 * math.sin(math.pi * u) * math.sin(math.pi * min(1, j / (n - 1))); yy = y + bauch
                if j == n - 1: yy -= zacke * math.sin(math.pi * u) ** .7
                Z.append(bm.verts.new((x0 + (x1 - x0) * u, yy - lage * (.016 if j < n - 2 else .004), z + (lage * .016 if j >= n - 2 else 0))))
            F.append(Z)
        V.append(F)
    for j in range(n - 1):
        for i in range(nx): bm.faces.new((V[0][j][i], V[0][j][i + 1], V[0][j + 1][i + 1], V[0][j + 1][i])); bm.faces.new((V[1][j][i], V[1][j + 1][i], V[1][j + 1][i + 1], V[1][j][i + 1]))
        for i in (0, nx): bm.faces.new((V[0][j][i], V[0][j + 1][i], V[1][j + 1][i], V[1][j][i]))
    for j in (0, n - 1):
        for i in range(nx): bm.faces.new((V[0][j][i], V[0][j][i + 1], V[1][j][i + 1], V[1][j][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); return m.dazu(bm, farbe, streu=.015)

def laterne(m, o, g=1.):
    """Nur das Gehäuse, das Licht steckt in stand_licht"""
    q = o @ Matrix.Scale(g, 4); m.drehteil([(.0, -.02), (.085, -.02), (.095, .0), (.080, .020), (0, .022)], MESSING, q, ecken=12, streu=0); m.drehteil([(.100, .215), (.105, .228), (.060, .275), (.028, .300), (.022, .330), (0, .335)], MESSING, q, ecken=12, streu=0)
    for i in range(4): a = math.radians(45 + i * 90); m.rohr([(.076 * math.cos(a), .01, .076 * math.sin(a)), (.084 * math.cos(a), .225, .084 * math.sin(a))], .0085, MESSING_D, ecken=6, m=q, streu=0)
    reif(m, .030, .007, MESSING_D, q @ ort(0, .362, 0) @ dreh(x=90), ecken=12, rund=5, streu=0)

LATERNEN = ((-1.98, 1.62, -1.36), (1.98, 1.62, -1.36))
KETTE = [(-2.1 + i * .42, 2.10 - .13 * math.sin(math.pi * ((i * .42) % 1.05) / 1.05), -1.60) for i in range(11)]

def stand():
    m = Modell('stand', 12); vorn, hinten = -1.02, 1.05
    # Boden und Gestell
    bretter(m, 4.5, 2.3, 9, .07, HOLZ, ort(0, .04, .02) @ dreh(x=90), quer=False)
    for x in (-2.12, 2.12):
        balken(m, (x, 0, vorn), (x, 2.30, vorn), .15); balken(m, (x, 0, hinten), (x, 2.72, hinten), .15); balken(m, (x, 2.24, vorn - .06), (x, 2.68, hinten + .06), .11)
        balken(m, (x, 1.90, vorn), (x * .82, 2.26, vorn), .085, HOLZ); m.kiste((.24, .12, .24), STEIN_D, ort(x, .05, vorn), fase=.03, wackel=.01); m.kiste((.24, .12, .24), STEIN_D, ort(x, .05, hinten), fase=.03, wackel=.01)
    balken(m, (-2.28, 2.29, vorn), (2.28, 2.29, vorn), .13); balken(m, (-2.28, 2.70, hinten), (2.28, 2.70, hinten), .13)
    # Rückwand und Seitenwände
    bretter(m, 4.15, 2.55, 13, .06, HOLZ, ort(0, 1.36, hinten)); balken(m, (-2.1, 1.05, hinten - .06), (2.1, 1.05, hinten - .06), .09); balken(m, (-2.1, 2.2, hinten - .06), (2.1, 2.2, hinten - .06), .09)
    for x in (-2.12, 2.12): bretter(m, 1.95, 1.05, 4, .055, HOLZ, ort(x, .60, .02) @ dreh(y=90), quer=True); balken(m, (x, 1.16, vorn), (x, 1.16, hinten), .10, HOLZ_D, .13)
    # Theke mit dicker Platte und Messingkante
    bretter(m, 4.1, .92, 15, .06, HOLZ, ort(0, .50, vorn + .02)); m.kiste((4.52, .10, .74), HOLZ_H, ort(0, 1.02, vorn + .22), fase=.025, wackel=.006, streu=.02); m.kiste((4.54, .035, .03), MESSING, ort(0, 1.015, vorn - .155), fase=.008, streu=0)
    for i in range(9): m.kugel((.022, .022, .014), MESSING_H, ort(-2.0 + i * .5, 1.015, vorn - .172), fein=1, streu=0)
    # Rundes Schild am Tresen: Hammer und Pfeil gekreuzt
    m.rund(.33, .33, .06, HOLZ_D, ort(0, .52, vorn - .02) @ dreh(x=-90), ecken=28, fase=.015, streu=0); reif(m, .33, .028, MESSING, ort(0, .52, vorn - .075) @ dreh(x=90), ecken=30, streu=0)
    q = ort(0, .52, vorn - .10); h = q @ dreh(z=42); m.rohr([(0, -.23, 0), (0, .15, 0)], .020, HOLZ_H, m=h); m.kiste((.20, .095, .06), STAHL_H, h @ ort(0, .17, 0), fase=.014, streu=0)
    h = q @ dreh(z=-42); m.rohr([(0, -.20, -.02), (0, .20, -.02)], .012, CREME, m=h); m.platte([(-.05, .17), (.05, .17), (0, .28)], .03, STAHL_H, h @ ort(0, 0, -.02), fase=.008, streu=0)
    for i in range(3): m.platte([(0, 0), (.05, -.045), (.05, -.005), (0, .04), (-.05, -.005), (-.05, -.045)], .02, ROT, h @ ort(0, -.20 + i * .055, -.02), fase=.004, streu=0)
    # Gestreiftes Stoffdach, vorn weit überstehend
    L = [(2.80, 1.28), (2.74, .75), (2.64, .15), (2.52, -.50), (2.38, -1.10), (2.27, -1.52), (2.21, -1.66), (2.02, -1.70)]; n = 12
    for i in range(n): stoffbahn(m, -2.42 + i * 4.84 / n, -2.42 + (i + 1) * 4.84 / n, L, ROT if i % 2 == 0 else CREME)
    balken(m, (-2.44, 2.225, -1.62), (2.44, 2.225, -1.62), .055, HOLZ_D)
    for x in (-2.12, 2.12): balken(m, (x, 1.86, vorn), (x, 2.20, -1.60), .055, HOLZ_D)
    # Hängende Waffen an der Rückwand: Bogen, Schwert, Axt
    def haken(x, y): m.rohr([(x, y, hinten - .05), (x, y - .01, hinten - .16), (x, y + .035, hinten - .18)], .012, STAHL_D, ecken=6)
    haken(-1.35, 1.95); haken(-1.05, 1.95)
    o = ort(-1.20, 1.78, hinten - .13) @ dreh(z=90); m.rohr([(.20, -.62, 0), (.10, -.56, 0), (-.02, -.36, 0), (-.08, -.12, 0), (-.06, 0, 0), (-.08, .12, 0), (-.02, .36, 0), (.10, .56, 0), (.20, .62, 0)], [.012, .020, .024, .027, .031, .027, .024, .020, .012], HOLZ_H, ecken=7, m=o); m.rohr([(.17, -.61, 0), (.17, .61, 0)], .005, CREME, ecken=5, m=o); m.rohr([(-.063, -.07, 0), (-.063, .07, 0)], .036, LEDER, ecken=8, m=o)
    for x, f in ((.05, 0), (.42, 1)):
        haken(x, 2.02); o = ort(x, 1.98, hinten - .15)
        if f: m.rohr([(0, .06, 0), (0, -.66, 0)], .020, HOLZ_H, m=o); m.platte([(.0, -.02), (.10, .04), (.20, .03), (.235, -.10), (.20, -.235), (.10, -.21), (0, -.16)], .035, STAHL_H, o, fase=.012, streu=0)
        else: m.platte([(-.035, -.16), (.035, -.16), (.040, -.62), (0, -.74), (-.040, -.62)], .022, STAHL_H, o, fase=.009, streu=0); m.kiste((.22, .045, .05), MESSING, o @ ort(0, -.14, 0), fase=.012, streu=0); m.rohr([(0, -.12, 0), (0, .03, 0)], .022, LEDER, m=o); m.kugel((.034, .034, .034), MESSING, o @ ort(0, .05, 0), fein=2, streu=0)
    # Regalbrett mit Töpfen und Pfeilbündel
    m.kiste((1.25, .05, .26), HOLZ_H, ort(1.35, 1.52, hinten - .17), fase=.012, wackel=.004)
    for x in (.85, 1.85): balken(m, (x, 1.32, hinten - .05), (x, 1.50, hinten - .26), .04, HOLZ_D)
    for x, r, h, f in ((.90, .085, .20, '#4f8a86'), (1.12, .07, .15, '#b5653f'), (1.80, .08, .22, '#7d6aa0')): m.drehteil([(0, 0), (r * .7, 0), (r, h * .35), (r * .9, h * .7), (r * .55, h * .85), (r * .66, h), (r * .45, h), (0, h * .8)], f, ort(x, 1.545, hinten - .17), ecken=14, streu=0)
    for i in range(6): o = ort(1.45 + (i % 3) * .055, 1.55, hinten - .15 - (i // 3) * .06) @ dreh(z=m.r.uniform(-6, 6), x=-8); m.rohr([(0, 0, 0), (0, .50, 0)], .009, '#d8b27c', ecken=5, m=o); m.platte([(-.03, .38), (.03, .38), (.03, .49), (0, .46), (-.03, .49)], .008, ROT if i % 2 else CREME, o, fase=0, streu=0)
    # Auf der Theke: Kasse mit Münzen, Laternen, Amboss
    m.kiste((.34, .20, .24), HOLZ_D, ort(1.55, 1.17, vorn + .28) @ dreh(y=-10), fase=.02); m.kiste((.36, .035, .26), MESSING, ort(1.55, 1.255, vorn + .28) @ dreh(y=-10), fase=.01, streu=0)
    for i in range(9): m.rund(.042, .042, .014, '#ffc93c', ort(1.18 + m.r.uniform(-.09, .09), 1.075 + .013 * (i // 3), vorn + .16 + m.r.uniform(-.07, .07)) @ dreh(x=m.r.uniform(-8, 8)), ecken=12, fase=.004, streu=.03)
    for x, y, z in LATERNEN: laterne(m, ort(x, y, z)); m.rohr([(x, y + .39, z), (x, 2.20, z)], .006, SEIL, ecken=5)
    m.rohr(KETTE, .008, HOLZ_D, ecken=5)
    amboss(m, ort(-1.45, 1.07, vorn + .24) @ dreh(y=-14))
    return m

def amboss(m, o):
    """Kleiner Amboss auf einem Holzklotz, der Hammer liegt darauf"""
    m.kiste((.46, .09, .32), HOLZ_D, o @ ort(0, .045, 0), fase=.015); o = o @ ort(0, -.27, 0) @ Matrix.Scale(.80, 4)
    w = Weich(.03); w.kasten((0, .50, 0), (.42, .09, .26), rund=.02, farbe=STAHL); w.kasten((0, .59, 0), (.18, .16, .15), rund=.03, farbe=STAHL); w.kasten((.02, .715, 0), (.46, .125, .20), rund=.018, farbe=STAHL); w.kapsel((-.18, .725, 0), (-.47, .755, 0), .070, .012, farbe=STAHL); w.kasten((.27, .745, 0), (.12, .06, .17), rund=.012, farbe=STAHL)
    hell = hexf(STAHL_H); w.in_modell(m, .021, o, male=lambda P, N, C: C + (hell - C) * (np.clip(N[:, 1], 0, 1) ** 4 * (P[:, 1] > .74))[:, None])
    h = o @ ort(.10, .800, -.02) @ dreh(y=58); m.rohr([(0, 0, -.20), (0, .006, .20)], [.017, .021], HOLZ_H, m=h); m.kiste((.17, .080, .080), STAHL_D, h @ ort(0, .012, -.19), fase=.012, streu=0)

def stand_licht():
    """Alles, was am Kiosk leuchtet: Laternen und Lichterkette. Eigenes Netz, damit es heller werden kann"""
    m = Modell('stand_licht', 2)
    for x, y, z in LATERNEN: m.rund(.062, .068, .185, '#ffcf6b', ort(x, y + .022, z), ecken=12, fase=.01, glut=1., streu=0)
    for x, y, z in KETTE[1:-1]: m.kugel((.036, .046, .036), '#ffcf6b', ort(x, y - .052, z), fein=2, glut=1., streu=0)
    return m

def stand_karte():
    """Die Sternenkarte: aufgerollt auf der Theke, ein Stück liegt offen. Ursprung in der Mitte der Karte"""
    m = Modell('stand_karte', 7); bm = bmesh.new(); L = [(-.30, .075), (-.28, .030), (-.22, .008), (0, .006), (.18, .008), (.255, .026)]
    V = [[[bm.verts.new((x, y - s * .006, z)) for x in (-.40, -.2, 0, .2, .40)] for z, y in L] for s in (0, 1)]
    for j in range(len(L) - 1):
        for i in range(4): bm.faces.new((V[0][j][i], V[0][j + 1][i], V[0][j + 1][i + 1], V[0][j][i + 1])); bm.faces.new((V[1][j][i], V[1][j][i + 1], V[1][j + 1][i + 1], V[1][j + 1][i]))
        for i in (0, 4): bm.faces.new((V[0][j][i], V[1][j][i], V[1][j + 1][i], V[0][j + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); m.dazu(bm, '#2c3566', streu=0)
    for z, y, r in ((-.315, .055, .050), (.275, .042, .038)):
        m.rohr([(-.41, y, z), (.41, y, z)], r, '#e6d3a4', ecken=12, streu=0); m.rohr([(-.47, y, z), (.47, y, z)], .018, HOLZ_D, ecken=8)
        for s in (-1, 1): m.kugel((.032, .032, .032), MESSING, ort(s * .475, y, z), fein=2, streu=0)
    for x in (-.392, .392): m.kiste((.014, .006, .44), MESSING, ort(x, .012, -.02), fase=.002, streu=0)
    S = [(-.28, .10), (-.17, -.05), (-.05, .04), (.05, -.13), (.15, .02), (.27, -.07), (.20, .13), (-.12, .15), (-.25, -.16)]
    for i, (x, z) in enumerate(S): m.kugel((.016 if i % 3 else .024, .006, .016 if i % 3 else .024), '#9fe8ff', ort(x, .014, z), fein=1, glut=1., streu=0)
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (4, 6), (2, 7), (1, 8)): m.rohr([(S[a][0], .012, S[a][1]), (S[b][0], .012, S[b][1])], .0032, '#9fe8ff', ecken=4, glut=.8, streu=0)
    return m

# --- Glocke ---

def glocke_rahmen():
    """Aufhängung der Glocke bei y = 1,86"""
    m = Modell('glocke_rahmen', 6)
    for x in (-.72, .72):
        balken(m, (x, 0, 0), (x, 2.18, 0), .15); balken(m, (x, .10, -.42), (x, .95, -.02), .085, HOLZ); balken(m, (x, .10, .42), (x, .95, .02), .085, HOLZ); balken(m, (x, .07, -.52), (x, .07, .52), .14, HOLZ_D); balken(m, (x, 1.62, 0), (x * .52, 2.06, 0), .08, HOLZ)
        reif(m, .102, .018, MESSING, ort(x, 1.45, 0) @ dreh(y=45), ecken=4, rund=4, streu=0)
    balken(m, (-.95, 2.12, 0), (.95, 2.12, 0), .16)
    for s in (-1, 1): # kleines Schindeldach
        for r in range(3):
            for i in range(8): m.kiste((.255, .035, .24), '#c4553a' if (i + r) % 3 else '#a8452f', ort(-.93 + i * .266 - (r % 2) * .05, 2.60 - r * .115, s * (.11 + r * .165)) @ dreh(x=s * 34) @ dreh(z=m.r.uniform(-2, 2)), fase=.012, wackel=.006)
    balken(m, (-1.06, 2.66, 0), (1.06, 2.66, 0), .085, HOLZ_D)
    for x in (-.72, .72): balken(m, (x, 2.12, 0), (x, 2.62, 0), .10)
    m.rohr([(-.30, 1.86, 0), (.30, 1.86, 0)], .032, STAHL_D, ecken=8)
    for s in (-1, 1): balken(m, (s * .26, 1.84, 0), (s * .26, 2.06, 0), .06, STAHL_D)
    return m

def glocke():
    """Hängt am Ursprung und schwingt um x"""
    m = Modell('glocke', 3); P = [(.355, -.720), (.375, -.700), (.355, -.660), (.300, -.590), (.262, -.480), (.240, -.360), (.215, -.255), (.160, -.180), (.075, -.150), (0, -.145)]
    m.drehteil([(.285, -.640), (.335, -.712)] + P, MESSING, ecken=30, streu=0, farbe2=MESSING_D, misch=lambda c, n: min(1, max(0, (-c.y - .60) * 6)) * .5)
    innen = [(0, -.200), (.150, -.225), (.205, -.330), (.240, -.500), (.285, -.640)]; bm = bmesh.new(); R = [[bm.verts.new((math.cos(a) * max(r, .001), y, math.sin(a) * max(r, .001))) for a in [i * math.tau / 24 for i in range(24)]] for r, y in innen]
    for a, b in zip(R, R[1:]):
        for i in range(24): bm.faces.new((a[i], a[(i + 1) % 24], b[(i + 1) % 24], b[i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.0005); bm.normal_update(); m.dazu(bm, '#7a5220', streu=0)
    for y, r in ((-.565, .296), (-.300, .230)): reif(m, r, .011, MESSING_H, ort(0, y, 0), ecken=30, streu=0)
    balken(m, (-.13, -.05, 0), (.13, -.05, 0), .11, HOLZ_D); m.rohr([(-.06, -.03, 0), (-.06, -.13, 0), (0, -.165, 0), (.06, -.13, 0), (.06, -.03, 0)], .022, STAHL_D, ecken=7)
    return m

def glocke_kloeppel():
    """Klöppel mit Zugseil, hängt am Ursprung wie die Glocke"""
    m = Modell('glocke_kloeppel', 3); m.rohr([(0, -.20, 0), (0, -.66, 0)], .016, STAHL_D, ecken=7); m.kugel((.062, .070, .062), STAHL_D, ort(0, -.70, 0), fein=2, streu=0)
    m.rohr([(0, -.76, 0), (.006, -.90, 0), (-.004, -1.06, .004)], .013, SEIL, ecken=6); m.kugel((.034, .042, .034), SEIL, ort(-.004, -1.07, .004), fein=2); m.rohr([(-.004, -1.09, .004), (-.004, -1.20, .004)], [.018, .034], ROT, ecken=8); return m

# --- Schützenturm: Grundfläche 3 x 3, Plattform auf 5,6 ---

BODEN = 5.60

def turm_unten():
    m = Modell('turm_schuetze_unten', 14); u, o = 1.30, 1.02
    for x in (-1, 1):
        for z in (-1, 1):
            balken(m, (x * u, 0, z * u), (x * o, BODEN - .22, z * o), .22); m.kiste((.42, .26, .42), STEIN, ort(x * u, .10, z * u), fase=.05, wackel=.02)
            for y in (1.72, 3.60): t = y / BODEN; w = u + (o - u) * t; m.kiste((.27, .15, .27), MESSING_D, ort(x * w, y, z * w), fase=.03, streu=0)
    for j, (a, b) in enumerate(((.35, 1.72), (1.72, 3.60), (3.60, BODEN - .30))):
        wa, wb = u + (o - u) * a / BODEN, u + (o - u) * b / BODEN
        for q in range(4):
            if q == 2 and j == 0: r = dreh(y=q * 90); balken(m, r @ Vector((-wb, b, -wb)), r @ Vector((wb, b, -wb)), .13, HOLZ); continue
            r = dreh(y=q * 90); balken(m, r @ Vector((-wb, b, -wb)), r @ Vector((wb, b, -wb)), .13, HOLZ); s = 1 if (q + j) % 2 else -1; balken(m, r @ Vector((-s * wa, a, -wa - .03)), r @ Vector((s * wb, b - .06, -wb - .03)), .11, HOLZ); balken(m, r @ Vector((s * wa, a, -wa + .05)), r @ Vector((-s * wb, b - .06, -wb + .05)), .11, HOLZ2)
    # Leiter hinten
    for x in (-.27, .27): balken(m, (x, 0, 1.52), (x, BODEN + .75, 1.24), .075, HOLZ_H)
    for i in range(18): y = .30 + i * .33; balken(m, (-.27, y, 1.52 - .28 * y / 6.35), (.27, y, 1.52 - .28 * y / 6.35), .052, HOLZ_D)
    # Vorratskiste und Fass am Fuß
    m.kiste((.62, .50, .50), HOLZ, ort(-.35, .25, -.30) @ dreh(y=12), fase=.03); m.kiste((.66, .06, .54), HOLZ_D, ort(-.35, .52, -.30) @ dreh(y=12), fase=.015); m.kiste((.10, .12, .03), MESSING, ort(-.41, .45, -.57) @ dreh(y=12), fase=.01, streu=0)
    m.drehteil([(0, 0), (.21, 0), (.26, .16), (.27, .32), (.26, .48), (.21, .64), (.19, .64), (0, .61)], HOLZ2, ort(.50, 0, .05), ecken=16)
    for y in (.12, .50): reif(m, .252, .016, STAHL_D, ort(.50, y, .05))
    return m

def turm_oben():
    m = Modell('turm_schuetze_oben', 15); r = 1.36
    for x in (-1, 1): balken(m, (x * .85, BODEN - .22, -1.42), (x * .85, BODEN - .22, 1.42), .18)
    for z in (-1, 1): balken(m, (-1.42, BODEN - .22, z * .95), (1.42, BODEN - .22, z * .95), .15)
    n = 12
    for i in range(n): # Dielen, hinten mit Luke für die Leiter
        x = -r + (i + .5) * 2 * r / n; k = abs(x) < .40; m.kiste((2 * r / n - .012, .075, 2 * r - (.55 if k else 0)), HOLZ if i % 2 else HOLZ2, ort(x, BODEN - .045, -.275 if k else 0), fase=.012, wackel=.004, streu=.07)
    # Brüstung: Pfosten, Handlauf, Bretter; vorn niedriger, damit man die Schützin sieht
    for x in (-1, 1):
        for z in (-1, 1): balken(m, (x * 1.28, BODEN - .30, z * 1.28), (x * 1.28, BODEN + 2.36, z * 1.28), .16)
    d = ort(0, BODEN, -1.29); bretter(m, 2.42, .54, 9, .05, HOLZ, d @ ort(0, .31, 0)); m.kiste((2.62, .09, .17), HOLZ_H, d @ ort(0, .66, 0), fase=.02, wackel=.005)
    for q in (90, 270): # Seiten offen mit Sprossen, damit man sie von der Mauer aus winken sieht
        d = dreh(y=q) @ ort(0, BODEN, -1.29); m.kiste((2.62, .09, .15), HOLZ_H, d @ ort(0, .72, 0), fase=.02, wackel=.005); m.kiste((2.42, .07, .08), HOLZ, d @ ort(0, .12, 0), fase=.015)
        for i in range(9): m.kiste((.055, .56, .055), HOLZ2, d @ ort(-1.0 + i * .25, .42, 0), fase=.012)
    for x in (-1, 1): balken(m, (x * .42, BODEN, 1.29), (x * .42, BODEN + .80, 1.29), .09); balken(m, (x * .42, BODEN + .76, 1.29), (x * 1.28, BODEN + .76, 1.29), .09, HOLZ_H); balken(m, (x * .42, BODEN + .40, 1.29), (x * 1.28, BODEN + .40, 1.29), .07, HOLZ)
    # Tuch vorn in den Farben des Kiosks
    for i, f in enumerate((ROT, CREME, ROT, CREME, ROT)): x = -.60 + i * .24; m.platte([(x, .02), (x + .24, .02), (x + .24, -.42), (x + .12, -.56), (x, -.42)], .022, f, ort(0, BODEN + .62, -1.385), fase=.005, streu=.01)
    m.rohr([(-.70, BODEN + .645, -1.385), (.70, BODEN + .645, -1.385)], .024, MESSING, ecken=7, streu=0)
    # Pfeilvorrat
    m.drehteil([(0, 0), (.13, 0), (.155, .38), (.165, .40), (.14, .40), (.12, .06)], LEDER, ort(.88, BODEN, .85), ecken=14)
    for i in range(9): a = i * 2.4; o = ort(.88 + .07 * math.cos(a), BODEN + .05, .85 + .07 * math.sin(a)) @ dreh(x=6 * math.sin(a), z=-6 * math.cos(a)); m.rohr([(0, 0, 0), (0, .66, 0)], .008, '#d8b27c', ecken=5, m=o); m.platte([(-.028, .52), (.028, .52), (.028, .64), (0, .61), (-.028, .64)], .008, ROT if i % 3 == 0 else CREME, o @ dreh(y=i * 50), fase=0, streu=0)
    return m

def turm_dach():
    m = Modell('turm_schuetze_dach', 16); y0 = BODEN + 2.36
    for q in range(4): d = dreh(y=q * 90); balken(m, d @ Vector((-1.40, y0, -1.28)), d @ Vector((1.40, y0, -1.28)), .14); balken(m, d @ Vector((-1.28, y0 - .42, -1.28)), d @ Vector((-.86, y0 - .04, -1.28)), .08, HOLZ); balken(m, d @ Vector((1.28, y0 - .42, -1.28)), d @ Vector((.86, y0 - .04, -1.28)), .08, HOLZ)
    # Zeltdach aus Schindelreihen
    n = 7
    for q in range(4):
        for r in range(n):
            t = r / n; w = 1.78 * (1 - t) + .02; y = y0 + .02 + t * 1.50; z = -1.72 * (1 - t) - .02; k = max(1, round(w * 2 / .36))
            for i in range(k): b = 2 * w / k; m.kiste((b - .012, .05, .40), ('#c4553a', '#b34a32', '#cf6446')[(i * 2 + r + q) % 3], dreh(y=q * 90) @ ort(-w + (i + .5) * b, y + .06, z + .13) @ dreh(x=-41) @ dreh(z=m.r.uniform(-1.5, 1.5)), fase=.014, wackel=.006, streu=.04)
        a = dreh(y=q * 90); balken(m, a @ Vector((-1.80, y0 + .02, -1.80)), a @ Vector((-.04, y0 + 1.66, -.04)), .11, HOLZ_D)
    m.kiste((3.3, .05, 3.3), HOLZ_D, ort(0, y0 + .10, 0), fase=.01); m.drehteil([(0, 0), (.13, 0), (.10, .08), (.045, .12), (.035, .20), (.075, .27), (.07, .34), (0, .39)], MESSING, ort(0, y0 + 1.62, 0), ecken=14, streu=0)
    m.rohr([(0, y0 + 1.95, 0), (0, y0 + 2.75, 0)], .022, HOLZ_D, ecken=7); m.kugel((.04, .04, .04), MESSING, ort(0, y0 + 2.77, 0), fein=2, streu=0)
    return m

def turm_wimpel():
    """Weht im Wind, Ursprung am Mast"""
    m = Modell('turm_wimpel', 4); nx = 9; bm = bmesh.new(); V = [[[bm.verts.new((.02 + i * .10, (.19 * (1 - i / nx * .92)) * e + .03 * math.sin(i * .9), .055 * math.sin(i * 1.05) * i / nx + s * .010)) for e in (-1, 0, 1)] for i in range(nx + 1)] for s in (0, 1)]
    for i in range(nx):
        for j in range(2): bm.faces.new((V[0][i][j], V[0][i + 1][j], V[0][i + 1][j + 1], V[0][i][j + 1])); bm.faces.new((V[1][i][j], V[1][i][j + 1], V[1][i + 1][j + 1], V[1][i + 1][j]))
        for j in (0, 2): bm.faces.new((V[0][i][j], V[0][i + 1][j], V[1][i + 1][j], V[1][i][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); return m.dazu(bm, ROT, streu=0, farbe2=CREME, misch=lambda c, n: 1. if .30 < c.x < .50 else 0.)

if __name__ == '__main__':
    leeren()
    for f, w in ((stand, .9), (stand_karte, .2), (glocke_rahmen, .6), (glocke, .4), (turm_unten, 1.2), (turm_oben, 1.0), (turm_dach, .9)): f().netz(ao=40, weite=w, staerke=.72, boden=0 if f in (stand, glocke_rahmen, turm_unten) else None)
    for f in (stand_licht, glocke_kloeppel, turm_wimpel): f().netz(ao=0)
    speichern(sys.argv[-1])
