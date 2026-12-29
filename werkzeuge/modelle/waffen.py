"""Was man in der Hand hält: Jagdbogen, Pfeil, Pistole, Handschuhe, Ärmel. Maße in Metern, Schussrichtung -z.
Bogen: Griff im Ursprung, Sehne bei +z. Die Wurfarme biegt der Shader (ansicht.gdshaderinc), ab |y| = 0,17."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from weich import *

HOLZ, HOLZ_H, HOLZ_D = '#8a5230', '#c98a52', '#5a3220'
MESSING, MESSING_H, MESSING_D = '#d9a441', '#ffd97a', '#a87428'
STAHL, STAHL_H, STAHL_D = '#59657f', '#8f9cb5', '#343b50'
LEDER, LEDER_H, LEDER_D = '#8b5632', '#b98350', '#5b3521'
ROT, CREME = '#c8433a', '#f3e6cf'

def leiste(m, pkt, breit, dick, farbe, o=Matrix(), **k):
    """Flaches Holz entlang einer Linie (y, z), quer immer x. Kanten gerundet"""
    bm = bmesh.new(); R = []; n = len(pkt)
    for i, (y, z) in enumerate(pkt):
        a, b = pkt[max(i - 1, 0)], pkt[min(i + 1, n - 1)]; t = Vector((0, b[0] - a[0], b[1] - a[1])).normalized(); q = Vector((0, -t.z, t.y))
        w, d = breit[i] / 2, dick[i] / 2; f = min(w, d) * .45
        R.append([bm.verts.new(Vector((x, y, z)) + q * h) for x, h in ((-w, -d + f), (-w + f, -d), (w - f, -d), (w, -d + f), (w, d - f), (w - f, d), (-w + f, d), (-w, d - f))])
    for a, b in zip(R, R[1:]):
        for i in range(8): bm.faces.new((a[i], b[i], b[(i + 1) % 8], a[(i + 1) % 8]))
    bm.faces.new(R[0]); bm.faces.new(R[-1][::-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update()
    return m.dazu(bm, farbe, o, **k)

def ring(m, r, dick, farbe, o=Matrix(), sx=1., sz=1., ecken=20, rund=6, **k):
    """Reif um y"""
    bm = bmesh.new(); R = [[bm.verts.new(((r + dick * math.cos(b)) * math.cos(a) * sx, dick * math.sin(b), (r + dick * math.cos(b)) * math.sin(a) * sz)) for b in [j * math.tau / rund for j in range(rund)]] for a in [i * math.tau / ecken for i in range(ecken)]]
    for i in range(ecken):
        for j in range(rund): bm.faces.new((R[i][j], R[i][(j + 1) % rund], R[(i + 1) % ecken][(j + 1) % rund], R[(i + 1) % ecken][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); return m.dazu(bm, farbe, o, **k)

# --- Bogen ---

ARM = [(.150, -.004), (.19, .0), (.24, .010), (.30, .032), (.36, .062), (.42, .096), (.48, .128), (.53, .150), (.57, .160), (.605, .157), (.635, .142)]
ARM_B = [.031, .036, .038, .038, .036, .0335, .030, .026, .022, .0185, .015]
ARM_D = [.022, .019, .016, .0145, .0135, .013, .012, .0115, .011, .011, .011]

def _arm(y):
    """Mitte, Breite und Dicke des Wurfarms auf Höhe y"""
    Y = [p[0] for p in ARM]; return y, *(float(np.interp(y, Y, L)) for L in ([p[1] for p in ARM], ARM_B, ARM_D))

class Gespiegelt(Modell):
    """Spiegeln dreht Flächen auf links, dann sieht man durch sie hindurch. Hier werden sie wieder richtig herum gedreht."""
    def dazu(s, bm, farbe, m=Matrix(), **k):
        n = len(s.f); super().dazu(bm, farbe, m, **k)
        if m.determinant() < 0: s.f[n:] = [f[::-1] for f in s.f[n:]]
        return s

def bogen():
    m = Gespiegelt('bogen', 4)
    for s in (1, -1):
        sp = Matrix.Diagonal((1, s, 1, 1))
        # Wurfarme: hinten dunkles, zum Schützen hin helles Holz, dazwischen eine feine Leimfuge
        leiste(m, ARM, ARM_B, ARM_D, HOLZ, sp, farbe2=HOLZ_H, misch=lambda c, n: 1. if n.z > .25 else (.55 if n.z > -.3 else 0.), streu=0)
        for a in (.232, .512): # Wicklungen aus rotem Garn, eingefasst von Messing
            for q in range(-3, 4):
                pk = [_arm(a + q * .0056 + e) for e in (-.0026, 0, .0026)]; f = (1.0, 1.10, 1.0) if abs(q) < 3 else (1.06, 1.14, 1.06)
                leiste(m, [(y, z) for y, z, _, _ in pk], [w * g + .0015 for (_, _, w, _), g in zip(pk, f)], [d * (g + .10) + .0012 for (_, _, _, d), g in zip(pk, f)], ROT if abs(q) < 3 else MESSING, sp, streu=.03)
        # Eingelegte dunkle Linie auf der hellen Seite
        for x in (-.30, .30):
            pk = [_arm(.262 + i * .0235) for i in range(10)]; m.rohr([(x * w, y - .29 * d, z + .46 * d) for y, z, w, d in pk], [.0006] + [.0015] * 8 + [.0006], HOLZ_D, ecken=4, m=sp)
        # Messinghülse, wo der Wurfarm ins Mittelstück greift
        leiste(m, [(.150, -.004), (.156, -.004), (.186, .0), (.192, .001)], [.033, .041, .044, .039], [.022, .029, .027, .021], MESSING, sp, farbe2=MESSING_H, streu=0)
        for y in (.163, .179): m.kugel((.0042, .0042, .003), MESSING_D, sp @ ort(0, y, .0155), fein=1, streu=0)
        # Spitze aus Messing mit Kerbe für die Sehne
        leiste(m, [(.588, .1605), (.596, .1595), (.603, .158)], [.0265, .028, .0265], [.019, .020, .019], MESSING, sp, streu=0)
        w = Weich(.004); w.kette([(0, .607, .156), (0, .630, .145), (0, .646, .128)], [.0085, .0095, .0045], farbe=MESSING, platt=(1.15, 1, 1)); w.in_modell(m, .003, sp, verlauf=.1)
    # Mittelstück aus einem Stück Holz, über dem Griff ausgeschnitten für den Pfeil
    w = Weich(.012)
    w.kette([(0, .040, .000), (0, .078, -.008), (0, .125, -.009), (0, .172, -.002)], [.0165, .0215, .0195, .0135], farbe=HOLZ, platt=(.92, 1, 1.15))
    w.kette([(0, -.050, .002), (0, -.085, -.006), (0, -.128, -.007), (0, -.172, -.002)], [.0165, .0215, .0190, .0135], farbe=HOLZ, platt=(.92, 1, 1.15))
    w.kasten((-.020, .082, 0), (.028, .032, .08), rund=.006, weg=True, k=.006)
    def maser(P, N, C):
        g = .5 + .5 * np.sin((P[:, 2] * 1.0 + .35 * np.abs(P[:, 0]) + .006 * np.sin(P[:, 1] * 40)) * 900); return C * (1 + .18 * (g - .5))[:, None] + hexf(HOLZ_H) * (.22 * np.clip(N[:, 2], 0, 1))[:, None]
    w.in_modell(m, .003, male=maser)
    m.kiste((.013, .004, .030), MESSING, ort(-.010, .0665, .0), fase=.0015, streu=0) # Auflage
    # Griff mit Lederband umwickelt
    w = Weich(.01); w.kette([(0, -.056, .003), (0, -.012, .006), (0, .052, .000)], [.0165, .0185, .0165], farbe=LEDER, platt=(.92, 1, 1.12))
    gang = lambda P: (P[:, 1] / .0125 + np.arctan2(P[:, 2], P[:, 0]) / math.tau) % 1.
    w.in_modell(m, .0024, welle=lambda P: .0016 * (1 - np.sin(np.pi * gang(P))) , male=lambda P, N, C: C * (.72 + .5 * np.sin(np.pi * gang(P)))[:, None])
    for y in (-.060, .056): ring(m, .0165, .0036, MESSING, ort(0, y, .001), .95, 1.18, streu=0)
    # Schmuckknopf mit blauem Stein, zum Schützen hin
    m.rund(.0115, .0100, .005, MESSING, ort(0, .128, .0125) @ dreh(x=90), ecken=16, fase=.0015, streu=0); m.kugel((.0068, .0068, .0045), '#3f8fd9', ort(0, .128, .0185), fein=2, streu=0)
    # Zwei Federn am unteren Wurfarm
    for a, f, l in ((-14, ROT, .085), (12, CREME, .070)):
        o = ort(.004, -.235, .020) @ dreh(z=a, x=-10); m.rohr([(0, 0, 0), (0, -.02, 0)], .0011, LEDER_D, ecken=5, m=o)
        feder(m, l, .011, f, o @ ort(0, -.018, 0) @ dreh(x=180))
    return m

def feder(m, h, b, farbe, o):
    """Kleine Schmuckfeder, wächst nach +y"""
    um = [(0, 0), (b * .5, h * .14), (b * .62, h * .5), (b * .45, h * .8), (0, h), (-b * .42, h * .82), (-b * .6, h * .52), (-b * .34, h * .44), (-b * .5, h * .16)]
    m.platte(um, .0016, farbe, o, fase=.0005, streu=0); m.rohr([(0, -.003, 0), (0, h * .92, 0)], .0011, CREME, ecken=5, m=o)

def pfeil():
    """Spitze bei -z, Kerbe im Ursprung, 0,62 lang"""
    m = Modell('pfeil', 2); o = dreh(x=-90)
    m.rund(.0046, .0046, .56, '#d8b27c', o, ecken=10, fase=0, streu=0)
    m.drehteil([(0, -.001), (.0052, 0), (.0058, .006), (.0054, .016), (.0046, .019)], '#3b2a2a', o, ecken=10)
    for y in (.028, .142, .545): 
        for i in range(3): ring(m, .0046, .0014, ROT, o @ ort(0, y + i * .0027, 0), ecken=10, rund=4, streu=0)
    for i in range(3): # Federn: hinten hoch, nach vorn auslaufend, leicht schräg gestellt
        f = [(.004, .034), (.019, .030), (.0225, .040), (.0215, .072), (.0155, .108), (.004, .138)]
        m.platte(f, .0014, ROT if i == 0 else CREME, o @ dreh(y=90 + i * 120) , fase=.0004, streu=0, farbe2='#ffffff' if i else '#e8685a', misch=lambda c, n: .0)
        for y in (.055, .082): m.kiste((.013, .0012, .0024), '#8d2a26' if i == 0 else '#cdb892', o @ dreh(y=90 + i * 120) @ ort(.0135, y, 0) @ dreh(z=38), fase=0, streu=0)
    # Blattspitze aus Stahl
    m.drehteil([(.0046, .548), (.0066, .556), (.0056, .574), (0, .580)], MESSING, o, ecken=10)
    for w in (0, 90): m.platte([(0, .560), (.0135, .566), (.0115, .588), (0, .624), (-.0115, .588), (-.0135, .566)], .0030, STAHL_H, o @ dreh(y=w), fase=.0011, streu=0)
    return m

# --- Hände. Ein Handschuh ist eine einzige Haut aus Kapseln ---

def _naht(P, N, C):
    return C * (1 + .16 * np.sin(P[:, 1] * 210) * np.sin(P[:, 2] * 170 + P[:, 0] * 90))[:, None]

def handschuh(name, finger, daumen, ballen, stulpe, kissen=()):
    m = Modell(name, 6); w = Weich(.0065)
    for pkt, r in finger: w.kette(pkt, r, farbe=LEDER, k=.0035)
    for t in ballen: w.kapsel(*t, farbe=LEDER, k=.014)
    w.kette(daumen[0], daumen[1], farbe=LEDER, k=.006)
    w.kapsel(*stulpe[0], farbe=LEDER, k=.012)
    w.in_modell(m, .0027, male=_naht)
    # Stulpe: weiter Lederrand mit heller Kante
    a, b, r1, r2 = stulpe[1]; a, b = Vector(a), Vector(b); d = (b - a); o = Matrix.Translation(a) @ Vector((0, 1, 0)).rotation_difference(d).to_matrix().to_4x4(); l = d.length
    m.drehteil([(r1 * .9, 0), (r1, .001), (r2, l * .8), (r2 * 1.03, l * .9), (r2, l), (r2 * .86, l), (r1 * .8, l * .3)], LEDER_D, o, ecken=20, streu=0)
    ring(m, r2 * .99, .0042, LEDER_H, o @ ort(0, l * .92, 0), ecken=22, streu=0); ring(m, r1 * 1.02, .0034, LEDER_H, o @ ort(0, .006, 0), ecken=22, streu=0)
    # Aufgenähte Polster über den Knöcheln
    for p, r in kissen: m.kugel(r, LEDER_H, ort(*p), fein=2, streu=.03)
    return m

def hand_bogen():
    """Linke Faust um den Griff: Handrücken links, Finger vorn herum"""
    F = []
    for y, r, q in ((.036, .0125, 1.), (.0115, .0132, 1.05), (-.0135, .0127, 1.02), (-.037, .0112, .94)):
        F.append(([(-.034 * q, y + .002, .012), (-.033 * q, y, -.014), (-.012, y - .001, -.0345 * q), (.016, y - .002, -.033 * q), (.0325, y - .002, -.012), (.030, y - .002, .006)], [r * 1.05, r * 1.08, r, r * .98, r * .92, r * .82]))
    daumen = ([(-.020, .016, .036), (.006, .034, .038), (.028, .042, .022), (.034, .043, .000)], [.0155, .0145, .0130, .0110])
    ballen = [((-.034, .026, .018), (-.032, -.028, .018), .0165, .0150), ((-.022, .018, .032), (-.026, -.026, .034), .0170, .0165)]
    return handschuh('hand_bogen', F, daumen, ballen, [((-.030, -.004, .034), (-.046, -.020, .082), .0205, .0225), ((-.040, -.013, .062), (-.062, -.036, .118), .0255, .0350)],
        [((-.0465, y, -.004), (.0055, .0095, .0125)) for y in (.037, .0125, -.0135, -.037)])

def hand_zug():
    """Rechte Hand an der Sehne: drei Finger, der Pfeil liegt zwischen Zeige- und Mittelfinger"""
    F = [([(.031, y * 1.12, .058), (.0290, y * 1.05, .016), (.0145, y, -.0100), (-.0050, y, -.0135), (-.0165, y, -.0020)], [r * 1.1, r * 1.08, r, r * .97, r * .85]) for y, r in ((.0178, .0120), (-.0178, .0124), (-.0410, .0116))]
    F.append(([(.030, -.060, .064), (.0265, -.064, .030), (.0090, -.063, .016), (-.0050, -.060, .028), (-.0010, -.056, .046)], [.0112, .0112, .0104, .0100, .0092]))
    daumen = ([(.020, .008, .098), (-.002, .020, .078), (-.013, .021, .052), (-.014, .015, .032)], [.0165, .0150, .0132, .0112])
    ballen = [((.030, .018, .066), (.028, .010, .104), .0165, .0175), ((.030, -.022, .066), (.028, -.016, .108), .0170, .0185), ((.029, -.050, .070), (.026, -.032, .108), .0140, .0170)]
    return handschuh('hand_zug', F, daumen, ballen, [((.027, -.010, .108), (.026, -.014, .150), .0225, .0230), ((.027, -.012, .134), (.025, -.022, .196), .0262, .0352)],
        [((.0430, y, .048), (.0055, .0092, .0125)) for y in (.0200, -.0200, -.0450)])

def hand_pistole():
    """Rechte Hand am Pistolengriff, Zeigefinger am Abzug. Griffmitte oben im Ursprung"""
    F = []
    for i, r in enumerate((.0130, .0126, .0114)):
        y, z = -.026 - .0245 * i, .012 + .0085 * i
        F.append(([(.034, y, z + .012), (.033, y, z - .020), (.012, y - .001, z - .0395), (-.014, y - .002, z - .0375), (-.0305, y - .002, z - .016), (-.0285, y - .002, z + .004)], [r * 1.08, r * 1.08, r, r * .98, r * .94, r * .82]))
    F.append(([(.0335, .000, .022), (.0330, .003, -.020), (.0230, -.001, -.046), (.0040, -.005, -.0560)], [.0135, .0130, .0116, .0100]))
    daumen = ([(.010, -.006, .056), (-.016, .008, .044), (-.0305, .013, .014), (-.0300, .013, -.014)], [.0165, .0150, .0132, .0110])
    ballen = [((.031, -.002, .026), (.032, -.070, .050), .0165, .0150), ((.018, -.008, .046), (.018, -.066, .066), .0175, .0180)]
    return handschuh('hand_pistole', F, daumen, ballen, [((.018, -.036, .062), (.016, -.058, .108), .0235, .0235), ((.017, -.050, .092), (.013, -.080, .150), .0265, .0355)],
        [((.0465, -.026 - .0245 * i, .004 + .0085 * i), (.0055, .0092, .0120)) for i in range(3)] + [((.0460, .002, -.002), (.0052, .0090, .0120))])

def arm():
    """Unterarm vom Handgelenk (Ursprung) nach +z zum Ellbogen: Armschiene aus Leder, Stoffärmel einfärbbar"""
    m = Modell('arm', 9); o = dreh(x=90)
    w = Weich(.01); w.kette([(0, 0, 0), (0, 0, .08), (0, 0, .125)], [.0285, .0350, .0400], farbe=LEDER_D, platt=(1.06, .96, 1)); w.in_modell(m, .0045, male=_naht)
    for z, r in ((.034, .0325), (.076, .0365)): # Riemen mit Messingschnallen
        ring(m, r, .0040, LEDER_H, ort(0, 0, z) @ o, 1.08, .98, ecken=24, streu=.02)
        for a in (40, 215):
            q = ort(0, 0, z) @ dreh(z=a) @ ort(0, r * 1.02 + .003, 0); m.kiste((.017, .006, .013), MESSING, q, fase=.002, streu=0); m.kiste((.009, .004, .006), LEDER_D, q @ ort(0, .002, 0), fase=.001, streu=0)
    # Stoffärmel mit Falten und breitem Saum
    w = Weich(.012); w.kette([(0, 0, .130), (0, 0, .19), (.003, -.003, .30), (.006, -.008, .44)], [.0455, .0540, .0620, .0690], farbe='#8f8f8f')
    falte = lambda P: .0022 * np.sin(P[:, 2] * 105 + 3.4 * np.sin(np.arctan2(P[:, 1], P[:, 0]) + .6 + P[:, 2] * 7) + 1.3 * np.sin(np.arctan2(P[:, 1], P[:, 0]) * 3)) * np.clip((P[:, 2] - .110) * 22, 0, 1)
    w.in_modell(m, .0062, tint=1., welle=falte, male=lambda P, N, C: C * (1 - 40 * falte(P))[:, None])
    ring(m, .0455, .0072, CREME, ort(0, 0, .112) @ o, ecken=26, rund=8, streu=0)
    return m

# --- Pistole: Griffmitte oben im Ursprung, Lauf nach -z auf y = 0,066 ---

LAUF = .066
TROMMEL_Z = -.075

def trommel():
    """Eigener Ursprung in der Trommelmitte, dreht um z"""
    m = Modell('pistole_trommel', 3); bm = bmesh.new(); n = 96; R = .0360; T = .0062
    profil = [(-.0335, .80, 1.), (-.0335, .955, 1.), (-.0310, 1., 1.), (-.0060, 1., 1.), (.0040, 1., .75), (.0100, 1., 0.), (.0310, 1., 0.), (.0335, .955, 0.), (.0335, .80, 0.)]
    ringe = [[bm.verts.new((math.cos(a) * r, math.sin(a) * r, z)) for i in range(n) for a in [i * math.tau / n] for r in [R * q - T * f * max(0, math.cos(a * 8)) ** .7]] for z, q, f in profil]
    for a, b in zip(ringe, ringe[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(ringe[0]); bm.faces.new(ringe[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.normal_update()
    m.dazu(bm, STAHL, streu=0, farbe2=STAHL_D, misch=lambda c, n: min(1, max(0, (R - .0012 - math.hypot(c.x, c.y)) / T)) * .8 if c.z < .006 else 0.)
    ring(m, R + .0004, .0030, MESSING, ort(0, 0, .0210) @ dreh(x=90), ecken=48, streu=0); ring(m, R * .60, .0022, MESSING, ort(0, 0, .0338) @ dreh(x=90), ecken=24, streu=0)
    for i in range(8):
        a = (i + .5) * math.tau / 8; o = ort(math.cos(a) * .0235, math.sin(a) * .0235, 0)
        m.rund(.0066, .0066, .003, '#171320', o @ ort(0, 0, -.0325) @ dreh(x=-90), ecken=12, fase=0, streu=0); ring(m, .0068, .0012, STAHL_H, o @ ort(0, 0, -.0338) @ dreh(x=90), ecken=12, rund=4, streu=0)
        m.rund(.0066, .0060, .004, MESSING_H, o @ ort(0, 0, .0325) @ dreh(x=90), ecken=12, fase=.001, streu=0)
    m.rund(.0078, .0060, .012, MESSING, ort(0, 0, -.032) @ dreh(x=-90), ecken=12, fase=.002, streu=0); return m

def pistole():
    m = Modell('pistole', 5); q = dreh(x=-90)
    # Griff aus Nussholz, unten Messingkappe mit Ring
    w = Weich(.012); w.kette([(0, .040, .012), (0, .004, .010), (0, -.050, .026), (0, -.098, .046)], [.0215, .0205, .0225, .0250], farbe=HOLZ, platt=(.80, 1, 1.12))
    def maser(P, N, C): return C * (1 + .22 * np.sin((P[:, 2] - .35 * P[:, 1] + .004 * np.sin(P[:, 1] * 70)) * 620))[:, None]
    w.in_modell(m, .0032, male=maser)
    k = ort(0, -.106, .0495) @ dreh(x=-22); m.drehteil([(0, -.016), (.012, -.015), (.0215, -.007), (.0235, .002), (.0215, .008), (.019, .009)], MESSING, k @ Matrix.Diagonal((.86, 1, 1.15, 1)), ecken=20, streu=0); ring(m, .0095, .0022, MESSING_D, k @ ort(0, -.025, 0) @ dreh(z=90), ecken=14, streu=0)
    for s in (-1, 1): m.rund(.0088, .0075, .0045, MESSING, ort(s * .0165, -.026, .019) @ dreh(z=-s * 90), ecken=14, fase=.0014, streu=0); m.kugel((.002, .0048, .0048), ROT, ort(s * .0212, -.026, .019), fein=2, streu=0)
    # Rahmen aus Messing rund um die Trommel
    m.kiste((.019, .013, .110), MESSING, ort(0, LAUF + .0440, TROMMEL_Z + .004), fase=.004, streu=0, verlauf=.08)
    m.kiste((.024, .017, .112), MESSING, ort(0, LAUF - .0455, TROMMEL_Z + .008), fase=.004, streu=0)
    m.drehteil([(0, -.0050), (.0200, -.0050), (.0300, -.0040), (.0315, .0), (.0295, .0060), (.0225, .0115), (.012, .0140), (0, .0145)], STAHL, ort(0, LAUF, TROMMEL_Z + .0400) @ dreh(x=90), ecken=36, streu=0, farbe2=STAHL_H, misch=lambda c, n: .30 * max(0, n.y))
    ring(m, .0312, .0032, MESSING, ort(0, LAUF, TROMMEL_Z + .0395) @ dreh(x=90), ecken=36, streu=0)
    m.kiste((.027, .090, .017), MESSING, ort(0, LAUF - .001, TROMMEL_Z - .0450), fase=.004, streu=0)
    m.kiste((.028, .052, .036), MESSING, ort(0, .034, -.008) @ dreh(x=10), fase=.007, streu=0, farbe2=MESSING_D, misch=lambda c, n: .25)
    for s in (-1, 1): # Verzierte Seitenplatten: Ranke aus dunklerem Messing
        m.rohr([(s * .0150, .020, .004), (s * .0152, .032, -.006), (s * .0152, .044, -.002), (s * .0152, .046, .006), (s * .0150, .040, .008)], .0016, MESSING_D, ecken=5); m.kugel((.0022, .0032, .0032), MESSING_H, ort(s * .0150, .024, -.012), fein=1, streu=0)
    # Lauf: achtkantiger Stahl, vorn eine weite Messingmündung, unten Holz mit Ladestock
    v = TROMMEL_Z - .050
    m.rund(.0195, .0175, .130, STAHL, ort(0, LAUF, v) @ q @ dreh(y=22.5), ecken=8, fase=0, streu=0, farbe2=STAHL_H, misch=lambda c, n: .35 if n.y > .8 else 0.)
    m.drehteil([(.0150, .060), (.0205, .062), (.0215, .068), (.0205, .074), (.0170, .076)], MESSING, ort(0, LAUF, v) @ q, ecken=20, streu=0)
    m.drehteil([(.0165, .112), (.0205, .114), (.0215, .124), (.0235, .138), (.0275, .150), (.0270, .154), (.0190, .1535), (.0135, .146), (.0125, .100)], MESSING, ort(0, LAUF, v) @ q, ecken=24, streu=0, farbe2=MESSING_H, misch=lambda c, n: 1. if c.z < v - .146 else 0.)
    m.rund(.0132, .0132, .004, '#120e18', ort(0, LAUF, v - .118) @ q, ecken=16, fase=0, streu=0)
    w = Weich(.006); w.kette([(0, LAUF - .024, v + .004), (0, LAUF - .024, v - .060), (0, LAUF - .020, v - .088)], [.0135, .0125, .0070], farbe=HOLZ, platt=(.95, 1, 1)); w.in_modell(m, .003, male=maser)
    m.rohr([(0, LAUF - .040, v + .010), (0, LAUF - .039, v - .096)], .0038, STAHL_D, ecken=8); m.kugel((.0062, .0062, .0070), MESSING, ort(0, LAUF - .039, v - .098), fein=2, streu=0)
    m.kugel((.0036, .0052, .0062), MESSING_H, ort(0, LAUF + .0245, v - .128), fein=2, streu=0) # Korn
    for s in (-1, 1): m.kiste((.0045, .009, .010), MESSING_D, ort(s * .0062, LAUF + .0535, -.026), fase=.0014, streu=0) # Kimme
    # Abzug und Bügel
    m.rohr([(0, .016, -.026), (0, -.012, -.031), (0, -.028, -.050), (0, -.028, -.072), (0, -.012, -.092), (0, .016, -.100)], .0034, MESSING, ecken=8); m.rohr([(0, .016, -.054), (0, .000, -.052), (0, -.014, -.058)], [.0040, .0036, .0026], STAHL_D, ecken=8)
    return m

def hahn():
    """Ursprung im Drehpunkt, sitzt an der Pistole bei (0, 0.070, -0.012)"""
    m = Modell('pistole_hahn', 1); w = Weich(.005); w.kette([(0, -.004, 0), (0, .020, .004), (0, .034, .013)], [.0078, .0068, .0060], farbe=STAHL, platt=(.8, 1, 1)); w.kapsel((0, .024, .002), (0, .026, -.014), .0065, .0055, farbe=STAHL, platt=(.8, 1, 1)); w.kapsel((0, .034, .013), (0, .036, .028), .0062, .0072, farbe=MESSING, platt=(1.2, .8, 1))
    w.in_modell(m, .0024); return m

def schnelllader():
    """Acht Patronen auf einer Scheibe, Ursprung in der Mitte"""
    m = Modell('schnelllader', 2); m.rund(.029, .029, .006, LEDER_D, dreh(x=90), ecken=20, fase=.002, streu=0); m.rund(.010, .008, .016, MESSING, dreh(x=90), ecken=12, fase=.003, streu=0)
    for i in range(8):
        a = (i + .5) * math.tau / 8; o = ort(math.cos(a) * .0225, math.sin(a) * .0225, 0) @ dreh(x=-90); m.rund(.0060, .0060, .020, MESSING, o, ecken=10, fase=.001, streu=0); m.kugel((.0055, .0085, .0055), STAHL_H, o @ ort(0, .020, 0), fein=2, streu=0)
    return m

if __name__ == '__main__':
    leeren()
    for f in (bogen, pfeil, hand_bogen, hand_zug, hand_pistole, arm, trommel, pistole, hahn, schnelllader): f().netz(ao=40, weite=.035, staerke=.7)
    speichern(sys.argv[-1])
