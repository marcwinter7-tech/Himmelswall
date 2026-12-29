"""Erzeugt Tafeln, Knöpfe, Reiter, Balken und Schalter als Neun-Felder-Bilder nach assets/bilder/tafeln/.
Aufruf: ~/bl/bin/python werkzeuge/bilder/tafeln.py
Die Ränder stehen in src/oberflaeche/anzeige/thema.gd (RAND), beides muss zusammenpassen."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/bilder/tafeln")
F = 3  # so viel größer wird gerechnet und dann verkleinert
UMRISS, HOLZ, HOLZ_D, MESSING, CREME = "#1a1221", "#94633d", "#4a2f20", "#d9a441", "#f3e6cf"


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def stufe(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Leinwand:
    def __init__(self, b, h):
        self.b, self.h = b, h
        self.y, self.x = np.mgrid[0:h * F, 0:b * F] / F + 0.5 / F
        self.farbe = np.zeros((h * F, b * F, 3))
        self.alpha = np.zeros((h * F, b * F))

    def abstand(self, x0, y0, x1, y1, r):
        """Abstand zum Rand eines runden Kastens, innen negativ"""
        cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
        qx, qy = np.abs(self.x - cx) - hx, np.abs(self.y - cy) - hy
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r

    def malen(self, maske, farbe, deckung=1.0):
        """maske: Abstand (innen negativ), farbe: Hexwert oder Bild"""
        m = np.clip(0.5 - maske * F, 0, 1) * deckung if maske.dtype != bool else maske * deckung
        f = rgb(farbe) if isinstance(farbe, str) else farbe
        self.mischen(m, f)

    def mischen(self, m, f):
        a = m + self.alpha * (1 - m)
        self.farbe = np.where(a[..., None] > 1e-4, (f * m[..., None] + self.farbe * (self.alpha * (1 - m))[..., None]) / np.maximum(a, 1e-4)[..., None], self.farbe)
        self.alpha = a

    def sichern(self, name):
        roh = np.concatenate([self.farbe * self.alpha[..., None], self.alpha[..., None]], -1)
        klein = roh.reshape(self.h, F, self.b, F, 4).mean((1, 3))
        a = np.maximum(klein[..., 3:4], 1e-4)
        aus = np.concatenate([klein[..., :3] / a, klein[..., 3:4]], -1)
        Image.fromarray((np.clip(aus, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(ZIEL, name + ".png"))


def bretter(L, ton, brett=64, feld=256, samen=1, kante=0.55, maserung=1.0):
    """Gemalte Bretter, wiederholt sich alle feld Pixel, damit die Mitte gekachelt werden kann"""
    rng = np.random.default_rng(samen)
    n = feld * F
    rau = ndimage.gaussian_filter(rng.normal(size=(n, n)), (1.6 * F, 34 * F), mode="wrap")
    fein = ndimage.gaussian_filter(rng.normal(size=(n, n)), (0.55 * F, 16 * F), mode="wrap")
    rau, fein = rau / rau.std(), fein / fein.std()
    y = np.arange(n)[:, None] / F
    nr = (y // brett).astype(int)
    hell = rng.uniform(-0.055, 0.055, feld // brett + 1)[nr]
    # Drei Töne mit weichem Übergang wirken gemalt statt fotografiert
    ton_ = 0.055 * np.tanh(rau * 2.2) + 0.03 * (stufe(0.9, 1.3, fein) - stufe(0.9, 1.3, -fein))
    b = np.ones((n, n)) + hell + ton_ * maserung
    in_brett = y % brett
    b = b + 0.09 * (1 - stufe(1.4, 3.4, in_brett)) - 0.08 * stufe(brett - 6, brett - 1.5, in_brett)
    fuge = np.minimum(in_brett, brett - in_brett)
    bild = rgb(ton)[None, None] * b[..., None]
    dunkel = (1 - stufe(0.7, 1.6, fuge)) * kante
    bild = bild * (1 - dunkel[..., None]) + rgb("#2a1822") * dunkel[..., None]
    iy = (np.round((L.y[:, 0] - 0.5 / F) * F).astype(int)) % n
    ix = (np.round((L.x[0] - 0.5 / F) * F).astype(int)) % n
    return np.clip(bild[iy][:, ix], 0, 1)


def metall(L, d, breite, ton=MESSING, kraft=1.0):
    """Runder Metallstab entlang eines Randes: hell oben links, dunkel unten rechts, dazu ein harter Glanz"""
    gy, gx = np.gradient(d)
    ln = np.maximum(np.hypot(gx, gy), 1e-6)
    licht = -(gx * 0.55 + gy * 0.83) / ln
    t = np.clip(-d / breite, 0, 1) * 2 - 1  # -1 außen, 1 innen
    hell = -licht * t * np.sign(1) * 1.0
    hoehe = -t * licht * -1
    w = 0.92 - 0.34 * hoehe * kraft + 0.0 * hell
    glanz = stufe(0.45, 0.7, -hoehe) * 0.32
    f = rgb(ton) * w[..., None]
    return np.clip(f * (1 - glanz[..., None]) + rgb("#fff0b8") * glanz[..., None], 0, 1)


def niete(L, x, y, r=4.2, ton="#e8bb5a"):
    d = np.hypot(L.x - x, L.y - y) - r
    L.malen(d - 1.3, UMRISS)
    L.malen(d, "#a8752a")
    L.malen(np.hypot(L.x - x + 0.9, L.y - y + 1.0) - r * 0.72, ton)
    L.malen(np.hypot(L.x - x + 1.5, L.y - y + 1.7) - r * 0.3, "#fff2c4")


def tafel(name="tafel", mit_holz=True):
    M, C = 52, 256
    n = C + 2 * M
    L = Leinwand(n, n)
    d = L.abstand(3, 3, n - 3, n - 3, 20)
    L.malen(d - 3, UMRISS)
    holz = bretter(L, HOLZ, 64, C, 3)
    # Schatten des Rahmens auf dem Holz
    innen = L.abstand(15, 15, n - 15, n - 15, 11)
    schatten = 1 - 0.42 * np.exp(np.minimum(innen, 0) / 9.0) * (0.6 + 0.4 * (L.y < n / 2))
    if mit_holz:
        L.malen(d, holz * schatten[..., None])
    else:  # nur der Rahmen, innen durchsichtig
        L.farbe[:] = rgb(UMRISS)
        L.alpha = np.where(d + 13 < 0, 0.0, L.alpha)
    ring = np.maximum(d, -(d + 11))
    L.malen(ring, metall(L, d, 11))
    L.malen(np.maximum(d + 11, -(d + 13.2)), UMRISS)
    for fx in (0, 1):
        for fy in (0, 1):
            ex, ey = (3 if fx == 0 else n - 3), (3 if fy == 0 else n - 3)
            ax, ay = np.abs(L.x - ex), np.abs(L.y - ey)
            eck = np.maximum(np.maximum(ax + ay - 58, np.maximum(ax, ay) - 43), d)
            L.malen(np.maximum(eck - 2.2, d), UMRISS)
            L.malen(eck, metall(L, np.maximum(eck, d), 7, "#cf9a3a", 0.8))
            for px, py in ((16, 16), (35, 13), (13, 35)):
                niete(L, ex + (px if fx == 0 else -px), ey + (py if fy == 0 else -py), 3.6)
    L.sichern(name)


def feld(name, ton, deckung, rand_ton=None, rand=0.0, hell=0.12):
    """Vertiefte Fläche, auf der Text steht"""
    n = 96
    L = Leinwand(n, n)
    d = L.abstand(2, 2, n - 2, n - 2, 12)
    L.malen(d - 0.6, "#fff0c8", 0.16 * (L.y > n / 2)[..., None][..., 0])
    L.malen(d, UMRISS, 0.9)
    L.malen(d + 1.8, ton, deckung)
    oben = np.exp(np.minimum(d + 1.8, 0) / 5.0) * np.clip(1.2 - L.y / 40, 0, 1)
    L.mischen(np.where(d + 1.8 < 0, oben * 0.45, 0), rgb("#12080f"))
    unten = np.exp(np.minimum(d + 1.8, 0) / 2.2) * np.clip((L.y - 50) / 40, 0, 1)
    L.mischen(np.where(d + 1.8 < 0, unten * hell, 0), rgb("#ffe0a8"))
    if rand_ton:
        L.malen(np.maximum(d + 1.8, -(d + 1.8 + rand)), rand_ton)
        L.malen(np.maximum(d + 1.8 + rand, -(d + 3.0 + rand)), UMRISS, 0.8)
    L.sichern(name)


def knopf(name, ton, zustand, haupt=False):
    """Erhabenes Brett mit Messingrand. gedrückt sitzt es tiefer, darunter schaut die Kante hervor."""
    b, h = 112, 80
    L = Leinwand(b, h)
    tief = 6 if zustand != "gedrueckt" else 2
    ab = 6 - tief
    grund = L.abstand(3, 3 + ab, b - 3, h - 3, 14)
    L.malen(grund - 2.6, UMRISS)
    L.malen(grund, "#6b4a1c" if haupt else "#3a2218")
    d = L.abstand(3, 3 + ab, b - 3, h - 3 - tief, 13)
    L.malen(d - 1.2, UMRISS, 0.75)
    if haupt:
        licht = 1.0 + 0.14 * (1 - stufe(0, h * 0.62, L.y - ab)) - 0.1 * stufe(h * 0.5, h * 0.92, L.y)
        rng = np.random.default_rng(5)
        rau = ndimage.gaussian_filter(rng.normal(size=L.x.shape), (0.7 * F, 9 * F), mode="wrap")
        flaeche = rgb(ton) * (licht + 0.012 * rau / rau.std())[..., None]
        L.malen(d, metall(L, d, 6, "#e6b352"))
        L.malen(d + 5, UMRISS, 0.55)
        L.malen(d + 6.2, np.clip(flaeche, 0, 1))
    else:
        holz = bretter(L, ton, 40, 80, 11, 0.0, 0.8)
        licht = 1.0 + 0.12 * (1 - stufe(0, h * 0.5, L.y - ab)) - 0.1 * stufe(h * 0.5, h * 0.9, L.y)
        L.malen(d, metall(L, d, 5, "#c98f38"))
        L.malen(d + 4.2, UMRISS, 0.8)
        L.malen(d + 5.6, np.clip(holz * licht[..., None], 0, 1))
    glanz = np.maximum(d + 6.5, -(d + 8.4))
    L.malen(glanz, "#fff3d0", np.clip(0.55 - (L.y - ab) / 42, 0, 1) * (0.9 if zustand != "gesperrt" else 0.3))
    L.sichern(name)


def fokus():
    b, h = 112, 80
    L = Leinwand(b, h)
    d = L.abstand(7, 7, b - 7, h - 7, 14)
    L.mischen(np.exp(-np.maximum(np.abs(d) - 1.0, 0) / 2.6) * 0.75, rgb("#ffe08a"))
    L.malen(np.maximum(d - 1.6, -(d + 1.6)), "#fff6d0")
    L.sichern("fokus")


def reiter(name, ton, hoch):
    b, h = 128, 84
    L = Leinwand(b, h)
    oben = 4 if hoch else 14
    d = L.abstand(4, oben, b - 4, h + 40, 16)
    L.malen(d - 2.8, UMRISS)
    L.malen(d, metall(L, d, 6, MESSING if hoch else "#a8772f"))
    L.malen(d + 5.4, UMRISS, 0.85)
    holz = bretter(L, ton, 42, 128, 21, 0.0)
    if not hoch:
        holz = holz * (1 - 0.45 * stufe(h - 26, h, L.y))[..., None]
    L.malen(d + 7, holz)
    L.sichern(name)


def balken():
    b, h = 64, 40
    L = Leinwand(b, h)
    d = L.abstand(3, 3, b - 3, h - 3, 13)
    L.malen(d - 2.4, UMRISS)
    L.malen(d, metall(L, d, 5))
    L.malen(d + 4.4, UMRISS)
    L.malen(d + 5.6, "#24161f")
    s = np.exp(np.minimum(d + 5.6, 0) / 4) * np.clip(1.3 - L.y / 16, 0, 1)
    L.mischen(np.where(d + 5.6 < 0, s * 0.6, 0), rgb("#08040a"))
    L.sichern("balken")
    # Schmaler Balken ohne Metall für kleine Anzeigen
    L = Leinwand(40, 20)
    d = L.abstand(2, 2, 38, 18, 8)
    L.malen(d - 1.6, UMRISS)
    L.malen(d, "#2b1b24")
    L.sichern("balken_klein")
    # Füllung in Grau, die Farbe kommt im Spiel dazu
    for name, hh, r in (("fuellung", 28, 8), ("fuellung_klein", 14, 6)):
        L = Leinwand(40, hh)
        d = L.abstand(0.5, 0.5, 39.5, hh - 0.5, r)
        ton = 0.92 - 0.24 * stufe(hh * 0.55, hh * 0.62, L.y)
        ton = ton + 0.08 * (L.y < hh * 0.2)
        L.malen(d, np.repeat(ton[..., None], 3, -1))
        gl = L.abstand(5, hh * 0.18, 35, hh * 0.36, hh * 0.09)
        L.malen(gl, "#ffffff", 0.75)
        L.sichern(name)


def zettel():
    """Helles Schild für Hinweise und Kärtchen"""
    n = 96
    L = Leinwand(n, n)
    d = L.abstand(4, 4, n - 4, n - 6, 12)
    L.mischen(np.exp(-np.maximum(L.abstand(4, 8, n - 4, n - 3, 12), 0) / 3.0) * 0.35, rgb("#0c0610"))
    L.malen(d - 2.6, UMRISS)
    L.malen(d, "#c9a878")
    L.malen(d + 2.2, CREME)
    L.malen(np.maximum(d + 5.5, -(d + 6.9)), "#c98f38", 0.8)
    L.sichern("zettel")


def schild():
    """Durchscheinendes dunkles Brett hinter den Anzeigen beim Schießen"""
    n = 96
    L = Leinwand(n, n)
    d = L.abstand(4, 4, n - 4, n - 4, 15)
    L.mischen(np.exp(-np.maximum(d, 0) / 2.4) * 0.3, rgb(UMRISS))
    L.alpha = np.where(d < 0, 0.0, L.alpha)
    holz = bretter(L, "#3b2620", 48, 96, 31, 0.4, 0.8)
    m = np.clip(0.5 - d * F, 0, 1)
    L.farbe = np.where(m[..., None] > 0.5, holz, L.farbe)
    L.alpha = np.maximum(L.alpha, m * 0.8)
    L.malen(np.maximum(d + 1.0, -(d + 3.2)), "#c98f38", 0.85)
    L.sichern("schild")


def taste():
    b, h = 48, 48
    L = Leinwand(b, h)
    d0 = L.abstand(3, 3, b - 3, h - 3, 9)
    L.malen(d0 - 2.2, UMRISS)
    L.malen(d0, "#b39468")
    d = L.abstand(3, 3, b - 3, h - 9, 9)
    L.malen(d, "#fff6e2")
    L.malen(d + 2.6, CREME)
    L.sichern("taste")


def schalter():
    for name, an in (("schalter_an", True), ("schalter_aus", False)):
        b, h = 84, 44
        L = Leinwand(b, h)
        d = L.abstand(4, 5, b - 4, h - 5, 17)
        L.malen(d - 2.6, UMRISS)
        L.malen(d, metall(L, d, 4))
        L.malen(d + 3.4, UMRISS)
        L.malen(d + 4.6, "#6fa83e" if an else "#3a2620")
        x = b - 22 if an else 22
        k = np.hypot(L.x - x, L.y - h / 2) - 16
        L.malen(k - 2.4, UMRISS)
        L.malen(k, metall(L, k, 16, "#e6b352"))
        L.malen(k + 6, "#d9a441")
        L.sichern(name)
    n = 44
    L = Leinwand(n, n)
    k = np.hypot(L.x - n / 2, L.y - n / 2) - 17
    L.malen(k - 2.6, UMRISS)
    L.malen(k, metall(L, k, 17, "#e6b352"))
    L.malen(k + 6, "#d9a441")
    L.malen(np.hypot(L.x - n / 2 + 3, L.y - n / 2 + 4) - 4.5, "#fff0b8", 0.8)
    L.sichern("griff")


def wappen():
    """Runde Fassungen für die Sternenkarte: Messingring und dunkler Ring"""
    n = 128
    for name, ton, kern in (("fassung", MESSING, "#3b2620"), ("fassung_dunkel", "#4a4258", "#1c1628")):
        L = Leinwand(n, n)
        k = np.hypot(L.x - n / 2, L.y - n / 2) - 56
        L.malen(k - 4, UMRISS)
        L.malen(k, metall(L, k, 11, ton))
        L.malen(k + 11, UMRISS)
        L.malen(k + 13.5, kern)
        s = np.exp(np.minimum(k + 13.5, 0) / 9) * np.clip(1.3 - L.y / 60, 0, 1)
        L.mischen(np.where(k + 13.5 < 0, s * 0.5, 0), rgb("#08040a"))
        L.sichern(name)
    # weißer Kern, der in der Bereichsfarbe leuchtet
    L = Leinwand(n, n)
    r = np.hypot(L.x - n / 2, L.y - n / 2)
    ton = 0.72 + 0.28 * (1 - stufe(0, 44, np.hypot(L.x - 50, L.y - 46)))
    L.malen(r - 43.5, np.repeat(ton[..., None], 3, -1))
    L.sichern("kern")
    # weicher Schein
    y, x = np.mgrid[0:256, 0:256]
    r = np.hypot(x - 127.5, y - 127.5) / 127.5
    a = np.clip(1 - r, 0, 1) ** 2.2
    Image.fromarray(np.dstack([np.full((256, 256, 3), 255, np.uint8), (a * 255).astype(np.uint8)]), "RGBA").save(os.path.join(ZIEL, "schein.png"))


def raender():
    """Bildschirmrand für Treffer und eine Abdunklung für Menüs"""
    b, h = 480, 270
    y, x = np.mgrid[0:h, 0:b]
    u, v = (x + 0.5) / b * 2 - 1, (y + 0.5) / h * 2 - 1
    r = (np.abs(u) ** 3.2 + np.abs(v) ** 3.2) ** (1 / 3.2)
    a = stufe(0.62, 1.12, r)
    rng = np.random.default_rng(3)
    rau = ndimage.gaussian_filter(rng.normal(size=(h, b)), 9)
    a = np.clip(a * (1 + 0.25 * rau / rau.std()), 0, 1)
    Image.fromarray(np.dstack([np.full((h, b, 3), 255, np.uint8), (a * 255).astype(np.uint8)]), "RGBA").save(os.path.join(ZIEL, "rand.png"))


if __name__ == "__main__":
    os.makedirs(ZIEL, exist_ok=True)
    tafel()
    tafel("tafel_rahmen", False)
    feld("feld", "#33211c", 0.93)
    feld("feld_hell", "#5a3b28", 0.95)
    feld("karte", "#432c21", 0.97, "#8a6230", 2.2)
    feld("karte_drueber", "#543728", 0.98, "#e6b352", 2.6)
    feld("karte_gesperrt", "#2c2024", 0.95, "#4d4048", 1.6, 0.04)
    feld("karte_fertig", "#3c3524", 0.97, "#7f9c4a", 2.2)
    feld("eingabe", "#241620", 0.97, "#8a6230", 1.8)
    feld("eingabe_fokus", "#2e1c26", 0.98, "#ffd77a", 2.4)
    knopf("knopf", "#a06c42", "normal")
    knopf("knopf_drueber", "#b98052", "normal")
    knopf("knopf_gedrueckt", "#8a5b37", "gedrueckt")
    knopf("knopf_gesperrt", "#5c4a44", "gesperrt")
    knopf("haupt", "#e2ab45", "normal", True)
    knopf("haupt_drueber", "#f3c263", "normal", True)
    knopf("haupt_gedrueckt", "#c8923a", "gedrueckt", True)
    fokus()
    reiter("reiter", "#6b4630", False)
    reiter("reiter_drueber", "#855a3b", False)
    reiter("reiter_aktiv", "#a06c42", True)
    balken()
    zettel()
    schild()
    taste()
    schalter()
    wappen()
    raender()
    print("Tafeln fertig")
