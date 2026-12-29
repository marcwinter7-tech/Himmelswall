"""Zusätzliche Formen für die Welt: scharfkantige Bretter, Laubwolken, Dächer, Mauersteine.
teil: 1 = Dach, 2 = Putz, 3 = Läden und Türen, 4 = Feldsteinwand, 5 = Kirchturm (färbt der Haus-Shader je Haus anders ein)"""
from bau import *
from scipy.spatial import Voronoi

STEIN = ['#a39a8d', '#8f8a86', '#b0a48f', '#96908f', '#a89c86']
HOLZ, HOLZ_D, HOLZ_H = '#9a6a42', '#6f4a30', '#b98654'
MESSING, EISEN = '#d9a441', '#3a3540'
DACH, PUTZ = '#c4553a', '#efe0c0'
ROT, CREME = '#c8433a', '#f3e6cf'
LICHT = '#ffc65c'
MOOS, MOOS2, MOOS_D = '#6fae3a', '#a5cf4d', '#3f7a34'

_dazu = Modell.dazu
def _dazu_gezaehlt(s, bm, *a, **k):
    bm.verts.index_update(); return _dazu(s, bm, *a, **k)  # von Hand gebaute Formen haben noch keine Punktnummern
Modell.dazu = _dazu_gezaehlt

def brett(m, gr, farbe, o=Matrix(), wackel=0., unten=1., ohne_boden=False, **k):
    """Kasten mit harten Kanten, nur 12 Dreiecke"""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        u = unten if v.co.y < 0 else 1.
        v.co = Vector((v.co.x * gr[0] * u, v.co.y * gr[1], v.co.z * gr[2] * u)) + Vector([m.r.uniform(-1, 1) * wackel for _ in range(3)])
    if ohne_boden: bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y < -gr[1] * .4], context='FACES_ONLY')
    bmesh.ops.split_edges(bm, edges=bm.edges[:]); bm.normal_update()
    return m.dazu(bm, farbe, o, **k)

def balken(m, a, b, dick, farbe=HOLZ_D, **k):
    """Balken von Punkt a nach b"""
    a, b = Vector(a), Vector(b); d = b - a
    o = Matrix.Translation((a + b) / 2) @ Vector((0, 1, 0)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    dx, dz = dick if isinstance(dick, tuple) else (dick, dick)
    return brett(m, (dx, d.length, dz), farbe, o, **k)

def laub(m, kugeln, farbe, o=Matrix(), fein=3, rauh=.06, flach=None, farbe2=None, **k):
    """Mehrere Kugeln (x, y, z, r) zu einer einzigen bauschigen Haut verschmolzen, von der ersten aus gesehen"""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=fein, radius=1); K = [(Vector(q[:3]), q[3]) for q in kugeln]; z = K[0][0].copy()
    of = Vector([m.r.uniform(-50, 50) for _ in range(3)]); gr = max(r for _, r in K)
    for v in bm.verts:
        d = v.co.normalized(); t = .05
        for c, r in K:
            w = c - z; b = d.dot(w); q = b * b - w.dot(w) + r * r
            if q > 0: t = max(t, b + math.sqrt(q))
        v.co = z + d * t * (1 + rauh * noise.noise(d * 4.5 + of) * 2)
        if flach is not None and v.co.y < flach: v.co.y = flach + (v.co.y - flach) * .18
    bm.normal_update(); return m.dazu(bm, farbe, o, farbe2=farbe2, **k)

def steinplatte(m, ring, dicke, farbe, fase=.035, neig=.012, o=Matrix(), **k):
    """Bodenplatte aus einem Vieleck in x/z, Oberseite bei y = 0"""
    P = [Vector((x, 0, z)) for x, z in ring]
    Q = []  # Ecken einmal abschneiden
    for i, p in enumerate(P):
        a, b = P[i - 1], P[(i + 1) % len(P)]; Q += [p.lerp(a, min(.25, .11 / max((a - p).length, .01))), p.lerp(b, min(.25, .11 / max((b - p).length, .01)))]
    c = sum(Q, Vector()) / len(Q); nx, nz, h = m.r.uniform(-neig, neig), m.r.uniform(-neig, neig), m.r.uniform(-neig, neig * .5)
    auf = lambda p, y: Vector((p.x, y + h + (p.x - c.x) * nx + (p.z - c.z) * nz, p.z))
    bm = bmesh.new(); R = []
    for ein, y in ((0, -dicke), (0, -fase * .9), (fase * .45, -fase * .25), (fase * 1.3, 0), (fase * 5, 0)):
        R.append([bm.verts.new(auf(c + (p - c) * max(.1, 1 - ein / max((p - c).length, .05)), y)) for p in Q])
    n = len(Q)
    for a, b in zip(R, R[1:]):
        for i in range(n): bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bm.faces.new(R[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update()
    if sum((f.normal * f.calc_area() for f in bm.faces if abs(f.normal.y) > .7), Vector()).y < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.normal_update()
    return m.dazu(bm, farbe, o, **k)

def pflaster(m, breite, z0, z1, anzahl, fuge=.035, saat=1, dicke=.12, farben=STEIN, reihen=3):
    """Unregelmäßige Platten, in x nahtlos wiederholbar"""
    r = np.random.default_rng(saat); P = np.c_[r.uniform(0, breite, anzahl), r.uniform(z0, z1, anzahl)]
    def alle(P):
        q = [P + [d, 0] for d in (-breite, 0, breite)]; a = np.concatenate(q)
        return np.concatenate([a, np.c_[a[:, 0], 2 * z0 - a[:, 1]], np.c_[a[:, 0], 2 * z1 - a[:, 1]]])
    for _ in range(reihen):  # etwas glätten, damit keine Splitter entstehen
        V = Voronoi(alle(P)); 
        P = np.array([V.vertices[V.regions[V.point_region[anzahl + i]]].mean(0) for i in range(anzahl)])
    V = Voronoi(alle(P)); s = 0
    for i in range(anzahl):
        e = V.vertices[V.regions[V.point_region[anzahl + i]]]; c = e.mean(0)
        e = e[np.argsort(np.arctan2(e[:, 1] - c[1], e[:, 0] - c[0]))]
        g = [p for j, p in enumerate(e) if np.linalg.norm(p - e[j - 1]) > .09]
        if len(g) < 3: continue
        g = [c + (p - c) * (1 - fuge / max(np.linalg.norm(p - c), .1)) for p in g]
        steinplatte(m, g, dicke, farben[r.integers(len(farben))], streu=.09); s += 1
    return [p for p in V.vertices if .2 < p[0] < breite - .2 and z0 + .1 < p[1] < z1 - .1]  # Kreuzungen der Fugen

def ziegeldach(m, b, t, h, y, o=Matrix(), ueber=.45, reihen=6, spalten=6, farbe=DACH, teil=1, dick=.13, durchhang=.12):
    """Satteldach, First läuft entlang x. b = Länge, t = Tiefe, h = Höhe"""
    L = b + 2 * ueber; H = t / 2 + ueber; st = h / (t / 2)
    for s in (-1, 1):
        for i in range(reihen):
            u0, u1 = i / reihen, (i + 1.18) / reihen
            for j in range(spalten):
                x0, x1 = -L / 2 + L * j / spalten, -L / 2 + L * (j + 1) / spalten; hang = lambda x: -durchhang * (1 - (2 * x / L) ** 2)
                w = m.r.uniform(-.03, .03); z0, z1 = H * u0, min(H * u1, H * 1.03)
                y0, y1 = y + h - z0 * st, y + h - z1 * st; e = m.r.uniform(-.05, .05)
                P = [(x0 + .012, y0 + hang(x0), s * z0), (x1 - .012, y0 + hang(x1), s * z0), (x1 - .012, y1 + hang(x1) + dick * .75 + w, s * (z1 + e)), (x0 + .012, y1 + hang(x0) + dick * .75 + w, s * (z1 + e))]
                bm = bmesh.new(); v = [bm.verts.new(p) for p in P]; u = [bm.verts.new(Vector(p) - Vector((0, dick, 0))) for p in P[2:]]
                u2 = [bm.verts.new(p) for p in P[2:]]
                F = [v, [u2[0], u[0], u[1], u2[1]]]
                bm.faces.new(F[0] if s < 0 else F[0][::-1]); bm.faces.new(F[1] if s < 0 else F[1][::-1])
                bm.normal_update(); f = bm.faces[:] 
                if f[0].normal.y < 0: bmesh.ops.reverse_faces(bm, faces=f)
                bm.normal_update(); m.dazu(bm, farbe, o, teil=teil, streu=.11)
        # Unterseite und Ortgang
        a = math.atan2(h, t / 2); q = math.hypot(H, H * st)
        brett(m, (L - .06, .07, q), HOLZ_D, o @ ort(0, y + h - H * st / 2 - .1 - durchhang, s * H / 2) @ dreh(x=s * math.degrees(a)))
        for x in (-1, 1): brett(m, (.1, .24, q), HOLZ_D, o @ ort(x * L / 2, y + h - H * st / 2 - .02, s * H / 2) @ dreh(x=s * math.degrees(a)))
    n = max(3, int(L / .6))
    for i in range(n):
        x = -L / 2 + L * (i + .5) / n
        brett(m, (L / n * 1.03, .15, .3), farbe, o @ ort(x, y + h + .05 - durchhang * (1 - (2 * x / L) ** 2), 0) @ dreh(z=m.r.uniform(-3, 3)), teil=teil, streu=.12)

def giebel(m, t, h, y, x, farbe=PUTZ, o=Matrix(), teil=2, balken_farbe=HOLZ_D):
    """Dreieckige Wand unter dem Dach samt Fachwerk, bei +-x"""
    for s in (-1, 1):
        bm = bmesh.new(); v = [bm.verts.new((s * x, y, -t / 2)), bm.verts.new((s * x, y, t / 2)), bm.verts.new((s * x, y + h, 0))]; f = bm.faces.new(v if s < 0 else v[::-1])
        bm.normal_update()
        if f.normal.x * s < 0: bmesh.ops.reverse_faces(bm, faces=[f])
        m.dazu(bm, farbe, o, teil=teil)
        if balken_farbe:
            X = s * (x + .03)
            for A, B in (((X, y + .02, 0), (X, y + h * .95, 0)), ((X, y + h * .42, -t * .27), (X, y + h * .42, t * .27)), ((X, y + .05, -t * .18), (X, y + h * .4, -t * .06)), ((X, y + .05, t * .18), (X, y + h * .4, t * .06))):
                balken(m, o @ Vector(A), o @ Vector(B), (.1, .15), balken_farbe)

def fenster(m, o, b=.7, h=.85, laeden=True, kasten=False, glut=.85):
    """Fenster auf der Fläche z = 0, schaut nach +z"""
    brett(m, (b, h, .05), LICHT, o @ ort(0, 0, .02), glut=glut, streu=.03)
    for x in (-1, 1): brett(m, (.09, h + .18, .13), HOLZ_D, o @ ort(x * b / 2, 0, .05))
    for y in (-1, 1): brett(m, (b + .22, .1, .16), HOLZ_D, o @ ort(0, y * h / 2, .05))
    brett(m, (.05, h, .08), HOLZ_D, o @ ort(0, 0, .05)); brett(m, (b, .05, .08), HOLZ_D, o @ ort(0, h * .08, .05))
    if laeden:
        for x in (-1, 1): brett(m, (b * .46, h + .06, .06), '#4f7f8a', o @ ort(x * (b * .5 + b * .25 + .05), 0, .06) @ dreh(y=-x * 12), teil=3)
    if kasten:
        brett(m, (b + .2, .2, .24), HOLZ, o @ ort(0, -h / 2 - .16, .16))
        for i in range(4): m.kugel((.13, .11, .11), ['#e5533f', '#f7d23e', '#fff6ee', '#f08fb4'][i], o @ ort((i - 1.5) * b * .28, -h / 2 - .02, .18), fein=1)

def tuer(m, o, b=.95, h=1.95):
    brett(m, (b, h, .08), '#7d4a34', o @ ort(0, h / 2, .02), teil=3)
    for x in (-1, 1): brett(m, (.14, h + .1, .16), HOLZ_D, o @ ort(x * (b / 2 + .05), h / 2, .04))
    brett(m, (b + .4, .15, .2), HOLZ_D, o @ ort(0, h + .06, .05)); brett(m, (b + .5, .16, .5), '#a39a8d', o @ ort(0, .06, .25))
    m.kugel((.05, .05, .05), MESSING, o @ ort(b * .32, h * .5, .1), fein=1)
