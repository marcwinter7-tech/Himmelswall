"""Mischpult für die Musik: Spuren mit Platz im Stereobild und Hallanteil, am Ende eine nahtlose Schleife.

Alles, was über das Ende hinausklingt (Saiten, Hall), wird vorn wieder dazugemischt. Dadurch passt das Ende genau an den Anfang.
Hinter dem Schleifenpunkt steht noch kurz Stille (UEBERHANG): Godot mischt beim Sprung ein paar Proben von dahinter über den Anfang.
Mit Stille ist der Übergang genau, mit einem Stück Anfang würde er für 3 ms doppelt so laut (nachgemessen in Godot 4.8)."""
import numpy as np

from bausteine import *

UEBERHANG = 8820  # 0,2 s
NACHKLANG = 6.0
BEZUG = -20.0


class Mischpult:
    def __init__(self, tempo, takte, hall_s=2.0, hall_hell=5500.0, saat=1):
        self.tempo, self.takte = tempo, takte
        self.schlag = 60.0 / tempo
        self.n = int(round(takte * 4 * self.schlag * RATE))
        self.laenge = self.n / RATE + NACHKLANG  # so lang rechnet jedes Instrument
        self.trocken = np.zeros((proben(self.laenge), 2))
        self.nass = np.zeros_like(self.trocken)
        self.antwort = hallantwort(hall_s, zufall(900 + saat), hall_hell, 0.022, True, 0.5)

    def spur(self, x, pegel_db, seite=0.0, hall_db=-14.0):
        """Legt eine Spur auf. pegel_db ist die gehörte Lautheit (LUFS der klingenden Stellen) gegenüber BEZUG. seite: -1 links, 1 rechts."""
        x = x[:len(self.trocken)]
        if x.ndim == 1:
            w = (seite + 1) * np.pi / 4
            x = np.stack([x * np.cos(w), x * np.sin(w)], 1)
        x = x * db(BEZUG + pegel_db - lautheit(x))
        self.trocken[:len(x)] += x
        self.nass[:len(x)] += x * db(hall_db)

    def schlaege(self, liste, pegel_db, seite=0.0, hall_db=-14.0):
        """Trommelspur aus [(Beginn in Schlägen, Klang)]. Auch hier ist pegel_db die gehörte Lautheit gegenüber BEZUG."""
        x = np.zeros(len(self.trocken))
        for b, k in liste:
            i = max(0, proben(b * self.schlag))
            m = min(len(k), len(x) - i)
            x[i:i + m] += k[:m]
        self.spur(x, pegel_db, seite, hall_db)

    def _summe(self, schleife):
        hall = hoch(falten(self.nass, self.antwort), 180, 1)
        x = np.zeros((max(len(hall), 2 * self.n), 2))
        x[:len(self.trocken)] += self.trocken
        x[:len(hall)] += hall
        if not schleife:
            return x
        rund = x[:self.n].copy()
        rest = x[self.n:]
        while len(rest) > 0:
            m = min(len(rest), self.n)
            rund[:m] += rest[:m]
            rest = rest[m:]
        return rund

    def fertig(self, ziel=-18.0, schleife=True, dauer_s=None):
        """Summe bearbeiten: Tiefen aufräumen, sanft verdichten, auf Lautheit bringen, Spitzen fangen."""
        x = self._summe(schleife)
        if schleife:
            x = np.concatenate([x, x, x])  # die Regler sollen am Schleifenpunkt schon eingeschwungen sein
        else:
            x = x[:proben(dauer_s)]
            x = raender(x, 0.002, 1.2)
        x = hoch(x, 32)
        x = x * db(-18.0 - lautheit(x))
        x = verdichten(x, -20.0, 1.7, 0.03, 0.25)
        x = glocke_eq(x, 260, 0.8, -1.5)
        x = x + hoch(x, 6000, 1) * 0.25
        for _ in range(3):
            x = begrenzen(x * db(ziel - lautheit(x)), -2.0)
        if schleife:
            return np.concatenate([x[self.n:2 * self.n], np.zeros((UEBERHANG, 2))])
        return x
