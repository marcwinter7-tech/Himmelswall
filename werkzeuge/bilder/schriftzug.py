"""Der Schriftzug HIMMELSWALL aus gemauerten Buchstaben mit Riss und das Programmsymbol.
Aufruf: ~/bl/bin/python werkzeuge/bilder/schriftzug.py"""
import os
import cairo
import numpy as np
from PIL import Image
from scipy import ndimage
from zeichner import Bild, zu_pil, rgb

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/bilder")
Z = 9.0  # Tiefe der Zinnenlücken


def pfosten(x, b, oben=0.0, unten=100.0, zinnen=True):
    """Senkrechter Balken, oben mit zwei Zinnen"""
    if not zinnen:
        return [(x, oben), (x + b, oben), (x + b, unten), (x, unten)]
    d = b / 3.0
    return [(x - 2, oben), (x + d, oben), (x + d, oben + Z), (x + 2 * d, oben + Z), (x + 2 * d, oben), (x + b + 2, oben), (x + b + 2, oben + Z + 7), (x + b, oben + Z + 10), (x + b, unten), (x, unten), (x, oben + Z + 10), (x - 2, oben + Z + 7)]


def quer(x0, x1, y0, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


S = 27
BUCHSTABEN = {
    "H": (78, [pfosten(0, S), pfosten(78 - S, S), quer(S - 1, 78 - S + 1, 42, 66)]),
    "I": (29, [pfosten(0, 29)]),
    "M": (100, [pfosten(0, S), pfosten(100 - S, S), [(S - 2, 14), (50, 48), (100 - S + 2, 14), (100 - S + 2, 50), (50, 86), (S - 2, 50)]]),
    "E": (62, [pfosten(0, S, zinnen=False), quer(S - 1, 62, 0, 24), quer(S - 1, 55, 39, 61), quer(S - 1, 62, 76, 100)]),
    "L": (60, [pfosten(0, S), quer(S - 1, 60, 74, 100)]),
    "S": (68, [[(14, 0), (66, 0), (66, 24), (30, 24), (27, 27), (27, 35), (30, 38), (54, 38), (68, 52), (68, 86), (54, 100), (2, 100), (2, 76), (38, 76), (41, 73), (41, 65), (38, 62), (14, 62), (0, 48), (0, 14)]]),
    "W": (108, [[(-2, 0), (9, 0), (9, Z), (17, Z), (17, 0), (27, 0), (32, 58), (45, 24), (63, 24), (76, 58), (81, 0), (91, 0), (91, Z), (99, Z), (99, 0), (110, 0), (97, 100), (70, 100), (54, 66), (38, 100), (11, 100)]]),
    "A": (88, [[(30, 0), (58, 0), (88, 100), (60, 100), (56, 84), (32, 84), (28, 100), (0, 100)]]),
}
LOCH = {"A": [(38, 63), (50, 63), (44, 36)]}
WORT, LUECKE = "HIMMELSWALL", 11.0


def maske(b, h, m, x0, y0, bogen):
    """Weiße Buchstaben auf Schwarz und je Buchstabe ein Versatz für die Mauerfugen"""
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, b, h)
    c = cairo.Context(s)
    nr = np.zeros((h, b))
    breite = sum(BUCHSTABEN[k][0] for k in WORT) + LUECKE * (len(WORT) - 1)
    x = 0.0
    for i, k in enumerate(WORT):
        w, formen = BUCHSTABEN[k]
        mitte = (x + w / 2) / breite * 2 - 1
        c.save()
        c.translate(x0 + (x + w / 2) * m, y0 + bogen * mitte * mitte * m)
        c.rotate(mitte * 0.075)
        gross = 1.0 + 0.16 * abs(mitte) ** 2.5
        c.scale(m, m * gross)
        c.translate(-w / 2, -100)
        c.set_source_rgba(1, 1, 1, 1)
        for f in formen:
            c.move_to(*f[0])
            for p in f[1:]:
                c.line_to(*p)
            c.close_path()
            c.fill()
        if k in LOCH:
            c.set_operator(cairo.OPERATOR_CLEAR)
            c.move_to(*LOCH[k][0])
            for p in LOCH[k][1:]:
                c.line_to(*p)
            c.close_path()
            c.fill()
        c.restore()
        x += w + LUECKE
    s.flush()
    a = np.ndarray((h, b, 4), np.uint8, s.get_data())[..., 3].astype(float) / 255
    return a, breite


def riss_linie():
    """Gezackte Linie von oben nach unten durch das Wort, dazu kurze Seitenäste: (x, y) in Anteilen des Bildes"""
    haupt = [(0.551, 0.03), (0.536, 0.15), (0.549, 0.235), (0.522, 0.34), (0.541, 0.43), (0.517, 0.55), (0.533, 0.64), (0.518, 0.74), (0.527, 0.80), (0.508, 0.95)]
    aeste = [[(0.549, 0.235), (0.572, 0.275), (0.583, 0.255), (0.606, 0.315)], [(0.522, 0.34), (0.500, 0.315), (0.487, 0.36), (0.462, 0.335)],
             [(0.541, 0.43), (0.561, 0.50), (0.575, 0.48), (0.592, 0.53)], [(0.517, 0.55), (0.496, 0.60), (0.483, 0.575), (0.466, 0.62)]]
    return haupt, aeste


def riss_bild(b, h, breite):
    s = cairo.ImageSurface(cairo.FORMAT_A8, b, h)
    c = cairo.Context(s)
    c.set_line_join(cairo.LINE_JOIN_MITER)
    haupt, aeste = riss_linie()

    def keil(p, breiten):
        n = len(p)
        l, r = [], []
        for i, (x, y) in enumerate(p):
            t = i / (n - 1)
            w = np.interp(t, np.linspace(0, 1, len(breiten)), breiten) * (1.3 if i % 2 else 0.75)
            l.append((x * b - w, y * h))
            r.append((x * b + w, y * h))
        for i, q in enumerate(l + r[::-1]):
            (c.move_to if i == 0 else c.line_to)(*q)
        c.close_path()
        c.fill()

    keil(haupt, [breite * 0.1, breite * 0.8, breite * 1.35, breite * 0.9, breite * 0.08])
    for a in aeste:
        keil(a, [breite * 0.5, breite * 0.3, breite * 0.02])
    s.flush()
    a = np.ndarray((h, s.get_stride()), np.uint8, s.get_data())[:, :b].astype(float) / 255
    return a


def schriftzug():
    b, h, m = 3200, 1000, 3.18
    x0 = (b - 912 * m) / 2
    a, breite = maske(b, h, m, x0 + 0.0, 640, 26.0)
    # wirklich mittig setzen
    spalten = np.where(a.max(0) > 0.5)[0]
    a = np.roll(a, (b - spalten[0] - spalten[-1]) // 2, 1)
    riss = riss_bild(b, h, 15)
    drin = ndimage.distance_transform_edt(a > 0.5)
    y, x = np.mgrid[0:h, 0:b].astype(float)
    # Quader: Reihen und versetzte Fugen
    ry = 47.0
    reihe = np.floor((y - 330) / ry)
    lang = 104.0
    vers = (np.mod(reihe * 0.5, 1.0) + 0.17 * np.sin(reihe * 3.1)) * lang
    spalte = np.floor((x + vers) / lang)
    zuf = np.mod(np.sin(reihe * 127.1 + spalte * 311.7) * 43758.5453, 1.0)
    fy = np.mod(y - 330, ry)
    fx = np.mod(x + vers, lang)
    fuge = np.minimum(np.minimum(fy, ry - fy), np.minimum(fx, lang - fx))
    rng = np.random.default_rng(8)
    fleck = ndimage.gaussian_filter(rng.normal(size=(h, b)), 7)
    fleck /= fleck.std()
    hoch = np.clip((y - 300) / 380, 0, 1)
    grund = np.array(rgb("#fbf0d6")[:3]) * (1 - hoch[..., None]) + np.array(rgb("#c9a57c")[:3]) * hoch[..., None]
    stein = grund * (0.90 + 0.17 * zuf + 0.022 * np.tanh(fleck * 1.6))[..., None]
    stein *= (1 - 0.40 * (1 - np.clip((fuge - 1.6) / 2.6, 0, 1)))[..., None]
    licht = np.clip(1 - (fy - 4) / 6, 0, 1) * (fy > 4) * (fuge > 3)
    stein = np.clip(stein * (1 + 0.10 * licht[..., None]), 0, 1)
    # Fase am Buchstabenrand
    w = ndimage.gaussian_filter(np.minimum(drin, 13.0), 1.5)
    gy, gx = np.gradient(w)
    kante = np.clip(stein * np.where(drin < 13, 1 + 0.42 * (gx * 0.45 + gy * 0.9), 1.0)[..., None], 0, 1)
    # Tiefe: der Buchstabe nach unten gezogen
    tiefe = 46
    dick = a.copy()
    for i in range(1, tiefe + 1):
        dick = np.maximum(dick, np.roll(a, i, 0))
    unten = np.clip((y - 420) / 330, 0, 1)
    seite = np.array(rgb("#8a5c46")[:3]) * (1 - unten[..., None]) + np.array(rgb("#5a3348")[:3]) * unten[..., None]
    seite = seite * (0.9 + 0.12 * (np.mod(y, ry) > 4))[..., None]
    aussen = ndimage.distance_transform_edt(dick < 0.5)
    umriss = np.clip(17 - aussen, 0, 1)
    hof = np.clip(26 - aussen, 0, 1)
    bild = np.zeros((h, b, 4))

    def auf(f, d):
        d = np.clip(d, 0, 1)
        al = d + bild[..., 3] * (1 - d)
        bild[..., :3] = np.where(al[..., None] > 1e-4, (f * d[..., None] + bild[..., :3] * (bild[..., 3] * (1 - d))[..., None]) / np.maximum(al, 1e-4)[..., None], bild[..., :3])
        bild[..., 3] = al

    violett, tuerkis = np.array(rgb("#8f56e8")[:3]), np.array(rgb("#58ecd8")[:3])
    t = np.clip((y / h - 0.12) / 0.7, 0, 1)[..., None]
    farbe = violett * (1 - t) + tuerkis * t
    # Schein hinter dem Wort, damit es sich von jedem Hintergrund löst
    auf(np.array(rgb("#120a1c")[:3]) * np.ones((h, b, 1)), ndimage.gaussian_filter(np.roll(hof, 14, 0), 13) * 0.62)
    riss_frei = ndimage.gaussian_filter(riss, 1.0)
    auf(farbe, ndimage.gaussian_filter(riss, 34) * 1.5)
    auf(np.array(rgb("#1a1221")[:3]) * np.ones((h, b, 1)), umriss)
    auf(seite, dick)
    auf(kante, a)
    # Moos auf einigen Kronen
    oben = a * (np.roll(a, 26, 0) < 0.5)
    wo = ndimage.gaussian_filter(rng.normal(size=(1, b)), (0, 60))[0]
    wo = np.where(wo / wo.std() > 0.35, 1.0, 0.0)
    hoehe = 13 + 9 * np.abs(np.sin(np.arange(b) / 17.0)) + 6 * np.abs(np.sin(np.arange(b) / 7.3))
    von_oben = np.where(a > 0.5, 1, 0).cumsum(0)
    erster = (a > 0.5) & (von_oben <= hoehe[None]) & (wo[None] > 0) & (y < 372 + 75 * (x / b * 2 - 1) ** 2)
    moos = np.clip(ndimage.gaussian_filter(np.maximum(erster, np.roll(erster, -7, 0)).astype(float), 2.2) * 2 - 0.5, 0, 1)
    rand_m = np.clip(ndimage.gaussian_filter(ndimage.binary_dilation(moos > 0.5, iterations=5).astype(float), 1), 0, 1)
    auf(np.array(rgb("#2c4a1e")[:3]) * np.ones((h, b, 1)), rand_m)
    mh = np.clip((np.roll(moos, 5, 0) > 0.5).astype(float), 0, 1)
    auf(np.array(rgb("#9ad04f")[:3]) * (1 - mh[..., None]) + np.array(rgb("#6fae3a")[:3]) * mh[..., None], moos)
    # Riss: dunkle Kante, Farbe, heller Kern
    d_r = ndimage.distance_transform_edt(riss < 0.5)
    d_i = ndimage.distance_transform_edt(riss > 0.5)
    auf(np.array(rgb("#1a1221")[:3]) * np.ones((h, b, 1)), np.clip(7 - d_r, 0, 1))
    auf(farbe, riss_frei)
    kern = np.clip((d_i - 4.5) / 4, 0, 1)
    auf(np.array(rgb("#f4fffc")[:3]) * np.ones((h, b, 1)), kern)
    schein2 = ndimage.gaussian_filter(riss, 20) * 1.1 * (1 - np.clip(8 - d_r, 0, 1))
    auf(farbe, np.clip(schein2, 0, 0.55))
    roh = np.concatenate([bild[..., :3] * bild[..., 3:], bild[..., 3:]], -1).reshape(h // 2, 2, b // 2, 2, 4).mean((1, 3))
    al = np.maximum(roh[..., 3:], 1e-4)
    im = Image.fromarray((np.clip(np.concatenate([roh[..., :3] / al, roh[..., 3:]], -1), 0, 1) * 255).astype(np.uint8), "RGBA")
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox())
    im.save(os.path.join(ZIEL, "schriftzug.png"))
    return im


def symbolbild(px):
    """Mauer unter dem Himmel mit Riss. Kleine Größen lassen Einzelheiten weg."""
    klein = px <= 32
    n = px * 4
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n)
    c = cairo.Context(s)
    c.scale(n / 100, n / 100)
    rund = Bild(0, 0)
    rund.kasten(3, 3, 94, 94, "#2f2a6e", 20, flach=True)
    rund._pfad(c, rund.teile[0])
    c.clip()
    g = cairo.LinearGradient(0, 0, 0, 80)
    for t, f in ((0, "#2b1f5c"), (0.55, "#5f4fb0"), (1, "#e9a5a0")):
        g.add_color_stop_rgba(t, *rgb(f))
    c.set_source(g)
    c.paint()
    g = cairo.RadialGradient(52, 30, 2, 52, 30, 44)
    for t, a in ((0, 0.95), (0.4, 0.45), (1, 0)):
        g.add_color_stop_rgba(t, *rgb("#8ff5e6" if t < 0.3 else "#a478ea", a))
    c.set_source(g)
    c.paint()
    b = Bild(2.6 if not klein else 1.5, 1.2 if not klein else 0)
    breit = 1.0 if not klein else 1.5
    p = [(72, -4), (60, 10), (68, 20), (54, 32), (59, 41), (44, 60), (41, 44), (47, 35), (38, 24), (49, 12), (47, -4)]
    b.vieleck([(52 + (x - 52) * breit, y) for x, y in p], "#9a5ff0", flach=True)
    b.vieleck([(52 + (x - 52) * 0.62 * breit, y - 2) for x, y in p], "#5fe0d0", flach=True, innen=0)
    if not klein:
        b.vieleck([(59, -4), (54, 10), (58, 19), (51, 31), (52, 39), (47, 50), (46, 42), (50, 33), (47, 23), (52, 11), (52, -4)], "#f2fffc", flach=True, umriss=False, innen=0)
        for x, y, r in ((18, 20, 5), (82, 26, 6), (16, 44, 3.4), (77, 46, 3)):
            b.stern(x, y, r, r * 0.38, 4, "#e6dcff", flach=True, umriss=False, innen=0)
        for x, y, g_, r in ((30, 20, 20, 5), (72, 38, 50, 4.2), (30, 38, 70, 3)):
            b.drehen(x, y, g_)
            b.vieleck([(x - r, y - r * 0.6), (x + r * 0.7, y - r), (x + r, y + r * 0.7), (x - r * 0.5, y + r)], "#a478ea")
            b.drehen(0, 0, None)
    b.weg("M -6 110 L -6 57 L 13 57 L 13 69 L 28 69 L 28 57 L 42 57 L 42 69 L 58 69 L 58 57 L 72 57 L 72 69 L 87 69 L 87 57 L 106 57 L 106 110 Z", "#cbbfa8", licht=0.45 if not klein else 0.0, schatten=0.24 if not klein else 0.0)
    if not klein:
        for x, y, w in ((6, 77, 20), (31, 77, 18), (54, 77, 21), (80, 77, 14), (12, 88, 24), (41, 88, 16), (62, 88, 22)):
            b.kasten(x, y, w, 7, "#a0958c", 2, flach=True, umriss=False, innen=0)
    b.malen(c)
    c.reset_clip()
    if not klein:
        rund._pfad(c, rund.teile[0])
        c.set_line_width(4.5)
        c.set_source_rgba(*rgb("#1a1221"))
        c.stroke()
        innen = Bild(0, 0)
        innen.kasten(5.6, 5.6, 88.8, 88.8, "#d9a441", 17.5, flach=True)
        innen._pfad(c, innen.teile[0])
        c.set_line_width(2.4)
        c.set_source_rgba(*rgb("#e6b352"))
        c.stroke()
    return zu_pil(s).resize((px, px), Image.LANCZOS)


if __name__ == "__main__":
    print(schriftzug().size)
    symbolbild(256).save(os.path.join(ZIEL, "symbol.png"))
    groessen = [16, 24, 32, 48, 64, 128, 256]
    bilder = [symbolbild(g) for g in groessen]
    bilder[-1].save(os.path.join(ZIEL, "symbol.ico"), sizes=[(g, g) for g in groessen], append_images=bilder[:-1])
