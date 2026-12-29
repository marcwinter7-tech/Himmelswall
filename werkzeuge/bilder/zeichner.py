"""Kleiner Zeichenkasten für Symbole: Formen in 100 x 100 Einheiten, dunkler Umriss, Schatten unten rechts.
Alle Symbole laufen hier durch, damit sie einheitlich aussehen."""
import math
from contextlib import contextmanager
import cairo
import numpy as np
from PIL import Image

UMRISS = "#1a1221"


def rgb(h, a=1.0):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (a,)


def misch(a, b, t):
    A, B = rgb(a), rgb(b)
    return "#" + "".join("%02x" % round(255 * (A[i] * (1 - t) + B[i] * t)) for i in range(3))


class Bild:
    def __init__(self, umriss=4.6, innen=1.7):
        self.teile = []
        self.umriss, self.innen = umriss, innen
        self.basis = self.lage = cairo.Matrix()

    # --- Formen ---
    def weg(self, text, farbe, **k):
        """Pfad mit M L Q C Z in Großbuchstaben, wie in SVG"""
        t = text.replace(",", " ").split()
        folge, i = [], 0
        zahl = {"M": 2, "L": 2, "Q": 4, "C": 6, "Z": 0}
        b = "M"
        while i < len(t):
            if t[i] in zahl:
                b = t[i]
                i += 1
            n = zahl[b]
            folge.append((b, [float(x) for x in t[i:i + n]]))
            i += n
        return self._teil(folge, farbe, **k)

    def vieleck(self, punkte, farbe, **k):
        folge = [("M", list(punkte[0]))] + [("L", list(p)) for p in punkte[1:]] + [("Z", [])]
        return self._teil(folge, farbe, **k)

    def kreis(self, x, y, r, farbe, ry=None, **k):
        ry = r if ry is None else ry
        c = 0.5523
        folge = [("M", [x + r, y]), ("C", [x + r, y + c * ry, x + c * r, y + ry, x, y + ry]), ("C", [x - c * r, y + ry, x - r, y + c * ry, x - r, y]),
                 ("C", [x - r, y - c * ry, x - c * r, y - ry, x, y - ry]), ("C", [x + c * r, y - ry, x + r, y - c * ry, x + r, y]), ("Z", [])]
        return self._teil(folge, farbe, **k)

    def kasten(self, x, y, b, h, farbe, r=0.0, **k):
        if r <= 0:
            return self.vieleck([(x, y), (x + b, y), (x + b, y + h), (x, y + h)], farbe, **k)
        folge = [("M", [x + r, y]), ("L", [x + b - r, y]), ("Q", [x + b, y, x + b, y + r]), ("L", [x + b, y + h - r]), ("Q", [x + b, y + h, x + b - r, y + h]),
                 ("L", [x + r, y + h]), ("Q", [x, y + h, x, y + h - r]), ("L", [x, y + r]), ("Q", [x, y, x + r, y]), ("Z", [])]
        return self._teil(folge, farbe, **k)

    def stern(self, x, y, aussen, kern, zacken, farbe, dreh=-90.0, **k):
        p = []
        for i in range(zacken * 2):
            r = aussen if i % 2 == 0 else kern
            w = math.radians(dreh + 180.0 * i / zacken)
            p.append((x + r * math.cos(w), y + r * math.sin(w)))
        return self.vieleck(p, farbe, **k)

    def linie(self, text, farbe, breite, **k):
        """Strich mit runden Enden. Ohne Schatten."""
        self.weg(text, farbe, **k)
        self.teile[-1]["breite"] = breite

    @staticmethod
    def _matrix(x, y, grad, mass, dx, dy):
        m = cairo.Matrix()
        m.translate(x + dx, y + dy)
        m.rotate(math.radians(grad))
        m.scale(mass, mass)
        m.translate(-x, -y)
        return m

    def drehen(self, x, y, grad, mass=1.0, dx=0.0, dy=0.0):
        """Gilt für alle folgenden Formen, bis zum nächsten drehen(). Mit grad=None ist es vorbei."""
        self.lage = self.basis if grad is None else self._matrix(x, y, grad, mass, dx, dy).multiply(self.basis)

    @contextmanager
    def gruppe(self, x, y, grad, mass=1.0, dx=0.0, dy=0.0):
        """Dreht und verkleinert ein ganzes Symbol"""
        alt = self.basis
        self.basis = self.lage = self._matrix(x, y, grad, mass, dx, dy).multiply(alt)
        yield
        self.basis = self.lage = alt

    def _teil(self, folge, farbe, schatten=0.24, licht=0.0, umriss=True, innen=None, flach=False):
        self.teile.append({"folge": folge, "farbe": farbe, "schatten": 0.0 if flach else schatten, "licht": licht, "umriss": umriss, "innen": innen, "breite": 0.0, "lage": self.lage})
        return self

    # --- Ausgabe ---
    def _pfad(self, c, t, dazu=False):
        if not dazu:
            c.new_path()
        c.save()
        c.transform(t["lage"])
        letzter = (0, 0)
        for b, z in t["folge"]:
            if b == "M":
                c.move_to(*z)
            elif b == "L":
                c.line_to(*z)
            elif b == "C":
                c.curve_to(*z)
            elif b == "Q":
                x0, y0 = letzter
                c.curve_to(x0 + 2 / 3 * (z[0] - x0), y0 + 2 / 3 * (z[1] - y0), z[2] + 2 / 3 * (z[0] - z[2]), z[3] + 2 / 3 * (z[1] - z[3]), z[2], z[3])
            else:
                c.close_path()
            if z:
                letzter = z[-2:]
        c.restore()

    def malen(self, c):
        c.set_line_join(cairo.LINE_JOIN_ROUND)
        c.set_line_cap(cairo.LINE_CAP_ROUND)
        for t in self.teile:
            if t["umriss"]:
                self._pfad(c, t)
                c.set_source_rgba(*rgb(UMRISS))
                c.set_line_width(t["breite"] + self.umriss * 2)
                c.stroke_preserve()
                if not t["breite"]:
                    c.fill()
        for t in self.teile:
            self._pfad(c, t)
            innen = self.innen if t["innen"] is None else t["innen"]
            if t["umriss"] and innen > 0:
                c.set_source_rgba(*rgb(UMRISS))
                c.set_line_width(t["breite"] + innen * 2)
                c.stroke_preserve()
            if t["breite"]:
                c.set_source_rgba(*rgb(t["farbe"]))
                c.set_line_width(t["breite"])
                c.stroke()
                continue
            c.set_source_rgba(*rgb(misch(t["farbe"], "#2a1440", t["schatten"])))
            c.fill()
            if t["schatten"] > 0:
                c.save()
                self._pfad(c, t)
                c.clip()
                c.translate(-4.2, -4.8)
                self._pfad(c, t)
                c.set_source_rgba(*rgb(t["farbe"]))
                c.fill()
                c.restore()
            if t["licht"] > 0:
                c.save()
                self._pfad(c, t)
                c.clip()
                c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
                self._pfad(c, t)
                c.translate(3.4, 3.8)
                self._pfad(c, t, True)
                c.set_source_rgba(1, 1, 0.9, t["licht"])
                c.fill()
                c.restore()

    def bild(self, px=128, rand=6.0):
        n = px * 3
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n)
        c = cairo.Context(s)
        m = n / (100.0 + 2 * rand)
        c.scale(m, m)
        c.translate(rand, rand)
        self.malen(c)
        return zu_pil(s).resize((px, px), Image.LANCZOS)


    def schattenriss(self, px=128, rand=6.0, fuge=2.6):
        """Einfarbig weiß, die Teile nur durch Fugen getrennt. Die Farbe kommt später im Spiel dazu."""
        n = px * 3
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n)
        c = cairo.Context(s)
        m = n / (100.0 + 2 * rand)
        c.scale(m, m)
        c.translate(rand, rand)
        c.set_line_join(cairo.LINE_JOIN_ROUND)
        c.set_line_cap(cairo.LINE_CAP_ROUND)
        for t in self.teile:
            self._pfad(c, t)
            c.set_operator(cairo.OPERATOR_DEST_OUT)
            c.set_source_rgba(0, 0, 0, 1)
            c.set_line_width(t["breite"] + fuge * 2)
            c.stroke_preserve()
            c.set_operator(cairo.OPERATOR_OVER)
            c.set_source_rgba(1, 1, 1, 1)
            if t["breite"]:
                c.set_line_width(t["breite"])
                c.stroke()
            else:
                c.fill()
        return zu_pil(s).resize((px, px), Image.LANCZOS)


def zu_pil(s):
    s.flush()
    a = np.ndarray((s.get_height(), s.get_stride() // 4, 4), np.uint8, s.get_data())[:, :s.get_width()].astype(np.float32)
    al = np.maximum(a[..., 3:4], 1e-3)
    farbe = np.clip(a[..., [2, 1, 0]] / al * 255.0, 0, 255)
    return Image.fromarray(np.concatenate([farbe, a[..., 3:4]], -1).astype(np.uint8), "RGBA")
