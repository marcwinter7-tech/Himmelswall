"""Grundbausteine der Klangerzeugung: Rauschen, Filter, Schwinger, Raum, Lautheit und Schreiben von Dateien.
Alles rechnet mit 44,1 kHz und Gleitkommazahlen, erst beim Schreiben wird auf 16 Bit gerundet."""
import subprocess
import wave
from pathlib import Path

import numpy as np
from scipy import signal

RATE = 44100
WURZEL = Path(__file__).resolve().parents[2]
ZIEL = WURZEL / "assets" / "klang"


def zufall(saat):
    return np.random.default_rng(saat)


def proben(sekunden):
    return max(1, int(round(sekunden * RATE)))


def zeit(sekunden):
    return np.arange(proben(sekunden)) / RATE


def db(wert):
    return 10.0 ** (wert / 20.0)


# --- Filter ---

def _sos(art, grenze, ordnung):
    g = np.clip(np.asarray(grenze, float), 15.0, RATE * 0.48)
    return signal.butter(ordnung, g, art, fs=RATE, output="sos")


def tief(x, grenze, ordnung=2):
    return signal.sosfilt(_sos("low", grenze, ordnung), x, axis=0)


def hoch(x, grenze, ordnung=2):
    return signal.sosfilt(_sos("high", grenze, ordnung), x, axis=0)


def band(x, unten, oben, ordnung=2):
    return signal.sosfilt(_sos("band", [unten, oben], ordnung), x, axis=0)


def glocke_eq(x, mitte, guete, staerke_db):
    """Hebt oder senkt einen Bereich um eine Mittenfrequenz."""
    a = 10.0 ** (staerke_db / 40.0)
    w = 2.0 * np.pi * mitte / RATE
    al = np.sin(w) / (2.0 * guete)
    b = np.array([1 + al * a, -2 * np.cos(w), 1 - al * a])
    n = np.array([1 + al / a, -2 * np.cos(w), 1 - al / a])
    return signal.lfilter(b / n[0], n / n[0], x, axis=0)


# --- Hüllkurven ---

def abfall(n, t60, an=0.0008):
    """Kurzer Anstieg, danach fällt der Klang in t60 Sekunden um 60 dB."""
    t = np.arange(n) / RATE
    return np.exp(-6.91 * t / t60) * np.clip(t / max(an, 1e-5), 0.0, 1.0)


def verlauf(n, punkte):
    """Gerade Stücke zwischen [Sekunde, Wert]."""
    p = np.asarray(punkte, float)
    return np.interp(np.arange(n) / RATE, p[:, 0], p[:, 1])


def raender(x, an=0.0004, aus=0.01):
    """Nimmt Knackser an Anfang und Ende weg."""
    x = np.array(x, float)
    a, b = min(proben(an), len(x)), min(proben(aus), len(x))
    huelle = np.ones(len(x))
    huelle[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    huelle[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return x * (huelle if x.ndim == 1 else huelle[:, None])


# --- Quellen ---

def rauschen(n, r):
    return r.standard_normal(n)


def braun(n, r):
    """Tiefes, weiches Rauschen."""
    x = signal.lfilter([1.0], [1.0, -0.995], r.standard_normal(n + 2000))[2000:]
    return x / (np.std(x) + 1e-12)


def wandern(n, tempo, r):
    """Langsame Zufallskurve mit etwa Streuung 1, tempo in Hertz."""
    stellen = max(4, int(n / RATE * tempo * 2) + 4)
    werte = r.standard_normal(stellen + 4)
    x = signal.resample_poly(werte, 16, 1)[16:]
    return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(x)), x)


def gleiten(freq, phase=0.0):
    """Sinus mit veränderlicher Tonhöhe, freq ist eine Kurve in Hertz."""
    return np.sin(2.0 * np.pi * np.cumsum(freq) / RATE + phase)


def schwinger(n, freqs, t60s, staerken, an=0.0006, r=None):
    """Summe ausklingender Teiltöne: Holz, Metall, Fell oder Stein, je nach Zahlen."""
    t = np.arange(n) / RATE
    aus = np.zeros(n)
    for f, d, s in zip(freqs, t60s, staerken):
        if f < RATE * 0.45:
            ph = 0.0 if r is None else r.uniform(0, 0.6)
            aus += s * np.sin(2 * np.pi * f * t + ph) * np.exp(-6.91 * t / d)
    return aus * np.clip(t / an, 0, 1)


def schlag(n, von, bis, fall, t60, an=0.001):
    """Tiefer Körper eines Schlags: Ton, der schnell von hoch nach tief rutscht."""
    t = np.arange(n) / RATE
    return gleiten(bis + (von - bis) * np.exp(-t / fall)) * abfall(n, t60, an)


def saite(freq, sekunden, r, t60=2.0, hell=0.5, zupf=0.18, anschlag_hz=6000.0):
    """Gezupfte Saite (Karplus-Strong mit genauer Stimmung). hell 0..1: wie lange die Höhen bleiben."""
    n = proben(sekunden)
    s = 0.5 * (1.0 - hell) + 0.02
    laenge = RATE / freq - s
    ganz = int(laenge)
    bruch = laenge - ganz
    if bruch < 0.1:
        ganz -= 1
        bruch += 1.0
    g = 10.0 ** (-3.0 / (freq * t60))
    a0, a1, a2 = g * (1 - s) * (1 - bruch), g * ((1 - s) * bruch + s * (1 - bruch)), g * s * bruch
    # Anregung: eine Periode Rauschen, an der Zupfstelle ausgekämmt und je nach Anschlag dumpfer
    quelle = r.uniform(-1, 1, ganz + 3)
    quelle -= quelle.mean()
    kamm = max(1, int(zupf * ganz))
    quelle = quelle - 0.9 * np.roll(quelle, kamm)
    quelle = tief(np.tile(quelle, 3), anschlag_hz, 1)[ganz + 3:2 * (ganz + 3)]
    quelle /= np.max(np.abs(quelle)) + 1e-9
    y = np.zeros(n + 2 * ganz + 8)
    y[:ganz + 3] = quelle
    p = ganz + 3
    while p < len(y):
        e = min(p + ganz, len(y))
        m = e - p
        y[p:e] = a0 * y[p - ganz:p - ganz + m] + a1 * y[p - ganz - 1:p - ganz - 1 + m] + a2 * y[p - ganz - 2:p - ganz - 2 + m]
        p = e
    return y[ganz + 3:ganz + 3 + n]


# --- Bearbeiten ---

def satt(x, druck=1.5):
    """Weiche Sättigung: macht warm und dicht, ohne hart abzuschneiden."""
    m = np.max(np.abs(x)) + 1e-12
    return np.tanh(x / m * druck) / np.tanh(druck)


def glanz(x, ab, staerke_db):
    """Hebt alles über der Frequenz ab sanft an (oder senkt es)."""
    return x + hoch(x, ab, 1) * (db(staerke_db) - 1.0)


def norm(x, spitze=1.0):
    return x * (spitze / (np.max(np.abs(x)) + 1e-12))


def mische(laenge_s, *teile):
    """Legt Schichten übereinander. Jede ist (Sekunde, Klang, Stärke)."""
    aus = np.zeros(proben(laenge_s))
    for start, x, staerke in teile:
        i = int(start * RATE)
        m = min(len(x), len(aus) - i)
        if m > 0:
            aus[i:i + m] += np.asarray(x[:m]) * staerke
    return aus


def hallantwort(sekunden, r, hell=5000.0, vorlauf=0.012, breite=True, frueh=0.6, dicht=True):
    """Erzeugte Raumantwort: frühe Rückwürfe und ein Nachhall, dessen Höhen schneller verklingen."""
    n = proben(sekunden * 1.25)
    kanaele = 2 if breite else 1
    aus = np.zeros((n, kanaele))
    t = np.arange(n) / RATE
    for k in range(kanaele):
        for unten, oben, anteil in [(60, 250, 1.0), (250, 800, 1.0), (800, 2500, 0.75), (2500, 6000, 0.5), (6000, 12000, 0.3)]:
            if unten > hell:
                continue
            x = band(r.standard_normal(n), unten, min(oben, hell * 1.3))
            aus[:, k] += x * np.exp(-6.91 * t / (sekunden * anteil)) * (0.8 if unten > 2000 else 1.0)
        aus[:, k] *= np.clip(t / 0.02, 0, 1) if dicht else 1.0
        aus[:, k] /= np.sqrt(np.sum(aus[:, k] ** 2)) + 1e-12
        for i in range(9):
            wo = proben(0.004 + 0.055 * r.uniform(0, 1) ** 1.3)
            aus[wo, k] += frueh * 0.33 * r.choice([-1, 1]) * (1 - i / 14)
    stille = np.zeros((proben(vorlauf), kanaele))
    aus = np.vstack([stille, aus])
    return aus if breite else aus[:, 0]


def falten(x, antwort):
    """Schickt den Klang durch einen Raum. Das Ergebnis ist um den Nachhall länger."""
    if x.ndim == 1 and antwort.ndim == 1:
        return signal.fftconvolve(x, antwort)
    x2 = x if x.ndim == 2 else np.stack([x, x], 1)
    return np.stack([signal.fftconvolve(x2[:, k], antwort[:, k]) for k in range(2)], 1)


def draussen(x, r, anteil=0.18, sekunden=0.7, hell=2600.0):
    """Hall über dem freien Feld: ein paar dumpfe Rückwürfe von Mauer und Hügeln."""
    h = hallantwort(sekunden, r, hell, 0.02, False, 0.9)
    nass = falten(x, h)
    aus = np.zeros(len(nass))
    aus[:len(x)] = x
    bezug = np.sqrt(np.mean(x ** 2) * len(x)) / (np.sqrt(np.mean(nass ** 2) * len(nass)) + 1e-12)
    return aus + nass * anteil * bezug


# --- Lautheit nach BS.1770 ---

_K1 = ([1.5308412300498355, -2.6509799951536985, 1.1690790799210682], [1.0, -1.6636551132560204, 0.7125954280732254])
_K2 = ([1.0, -2.0, 1.0], [1.0, -1.9891696736297957, 0.9891990357870394])


def _leistung(x):
    k = signal.lfilter(*_K2, signal.lfilter(*_K1, x, axis=0), axis=0)
    k = k if k.ndim == 2 else k[:, None]
    return np.sum(k ** 2, axis=1)


def lautheit(x):
    """Lautheit über alles in LUFS, mit den üblichen Schwellen für leise Stellen."""
    p = np.concatenate([[0.0], np.cumsum(_leistung(x))])
    fenster, schritt = proben(0.4), proben(0.1)
    if len(p) <= fenster + 1:
        return momentan(x)
    a = np.arange(0, len(p) - fenster, schritt)
    m = (p[a + fenster] - p[a]) / fenster
    l = -0.691 + 10 * np.log10(m + 1e-12)
    m = m[l > -70]
    if len(m) == 0:
        return -99.0
    schwelle = -0.691 + 10 * np.log10(np.mean(m)) - 10
    m2 = m[-0.691 + 10 * np.log10(m + 1e-12) > schwelle]
    return float(-0.691 + 10 * np.log10(np.mean(m2)))


def momentan(x):
    """Lauteste 0,4 Sekunden. So werden kurze Klänge untereinander verglichen."""
    f = proben(0.4)
    leer = np.zeros((f,) if x.ndim == 1 else (f, x.shape[1]))
    p = np.concatenate([[0.0], np.cumsum(_leistung(np.concatenate([leer, x, leer])))])
    return float(-0.691 + 10 * np.log10(np.max(p[f:] - p[:-f]) / f + 1e-12))


def echte_spitze(x):
    """Spitze zwischen den Abtastwerten, vierfach überabgetastet, in dB."""
    return float(20 * np.log10(np.max(np.abs(signal.resample_poly(x, 4, 1, axis=0))) + 1e-12))


def begrenzen(x, decke_db=-1.0, vorschau=0.003, erholung=0.06):
    """Begrenzer mit Vorschau: drückt nur Spitzen weg, die über die Decke gingen."""
    decke = db(decke_db)
    p = np.abs(x) if x.ndim == 1 else np.max(np.abs(x), axis=1)
    v = proben(vorschau)
    noetig = np.minimum(1.0, decke / (p + 1e-12))
    # kleinster Wert im Fenster, dann weich erholen und glätten
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    m = minimum_filter1d(noetig, 2 * v + 1, mode="nearest")
    k = np.exp(-1.0 / (erholung * RATE))
    rest = 1.0 - m
    if rest.max() > 0:
        block = 32  # Erholung in Blöcken, damit es schnell bleibt
        nb = (len(rest) + block - 1) // block
        gb = np.maximum.reduceat(rest, np.arange(0, len(rest), block))
        kb, z = k ** block, 0.0
        for i in range(nb):
            z = max(gb[i], z * kb)
            gb[i] = z
        rest = np.maximum(rest, np.interp(np.arange(len(rest)), np.arange(nb) * block + block / 2, gb))
    g = uniform_filter1d(1.0 - rest, v, mode="nearest")
    aus = x * (g if x.ndim == 1 else g[:, None])
    return np.clip(aus, -decke, decke)


def verdichten(x, schwelle_db=-20.0, verhaeltnis=2.0, an=0.02, aus=0.2):
    """Sanfter Verdichter für ganze Musikstücke. Regelt beide Seiten gemeinsam."""
    p = np.mean(x ** 2, axis=1) if x.ndim == 2 else x ** 2
    block = 64
    nb = len(p) // block + 1
    p = np.pad(p, (0, nb * block - len(p))).reshape(nb, block).mean(1)
    ka, ks = np.exp(-block / (an * RATE)), np.exp(-block / (aus * RATE))
    z, h = p[0], np.zeros(nb)
    for i in range(nb):
        k = ka if p[i] > z else ks
        z = k * z + (1 - k) * p[i]
        h[i] = z
    ueber = np.maximum(0.0, 10 * np.log10(h + 1e-12) - schwelle_db)
    g = db(-ueber * (1 - 1 / verhaeltnis))
    kurve = np.interp(np.arange(len(x)), np.arange(nb) * block + block / 2, g)
    return x * (kurve[:, None] if x.ndim == 2 else kurve)


# --- Dateien ---

def wav_schreiben(pfad, x):
    pfad.parent.mkdir(parents=True, exist_ok=True)
    kanaele = 1 if x.ndim == 1 else x.shape[1]
    streuen = zufall(7).triangular(-1, 0, 1, x.shape) * (np.abs(x) > 0)
    roh = np.clip(np.round(x * 32767 + streuen), -32768, 32767).astype("<i2")
    with wave.open(str(pfad), "wb") as w:
        w.setnchannels(kanaele)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(roh.tobytes())


def ogg_schreiben(pfad, x, guete=5):
    pfad.parent.mkdir(parents=True, exist_ok=True)
    kanaele = 1 if x.ndim == 1 else x.shape[1]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", str(kanaele), "-i", "-",
        "-c:a", "libvorbis", "-q:a", str(guete), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(pfad)],
        input=x.astype("<f4").tobytes(), check=True)


def lesen(pfad):
    """Beliebige Klangdatei als Feld (Proben, Kanäle)."""
    kan = int(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels", "-of", "csv=p=0", str(pfad)],
        capture_output=True, text=True, check=True).stdout.strip())
    roh = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(pfad), "-f", "f32le", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(roh, "<f4").reshape(-1, kan).astype(float)
