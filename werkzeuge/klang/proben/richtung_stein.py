"""Steinmetzwerkstatt: alles klingt wie mit den Händen auf einer Werkbank gemacht. Kiesel, Schiefer, Holzklotz, Tontopf, Leder, Meißel.
Auch die Stimmen bestehen nur aus einzelnen kleinen Anschlägen (Körnern), nie aus einem durchgehenden Ton. Trocken und nah, fast kein Hall."""
from functools import lru_cache

from bausteine import *
from instrumente import bass, grosse_trommel, hoerner, laute, rahmentrommel
from mischpult import Mischpult
from stoffe import bronze, saite
from thema import AKKORD

# Stoff: (Teiltöne, Ausklang in s bei 500 Hz, wie schnell die hohen Teiltöne sterben)
STOFF = {
    "kiesel": ([1, 1.52, 2.27, 2.94, 3.71], 0.045, 0.5), "schiefer": ([1, 1.73, 2.31, 3.12, 3.9, 4.83], 0.13, 0.45),
    "klotz": ([1, 1.44, 2.62, 4.1], 0.075, 0.7), "ton": ([1, 1.46, 2.13, 2.87, 3.6], 0.085, 0.6),
    "fels": ([1, 1.31, 1.72, 2.2, 2.74, 3.5, 4.4, 5.7], 0.16, 0.35), "eisen": ([1, 1.63, 2.41, 3.3], 0.10, 0.6),
}


# --- Grundklänge ---

def tock(r, stoff, f, sek=0.25, kontakt=0.0012, lang=1.0, koernig=0.6):
    """Ein Gegenstand wird angeschlagen. kontakt ist die Berührzeit in s: kurz ist hart und hell, lang ist weich und dumpf."""
    teile, dauer, tot = STOFF[stoff]
    n, k = proben(sek), len(teile)
    freqs = f * np.array(teile) * r.uniform(0.975, 1.025, k)
    t60 = dauer * lang * (500 / f) ** 0.5 * r.uniform(0.8, 1.2, k) / (1 + tot * np.arange(k))
    x = schwinger(n, freqs, t60, r.uniform(0.55, 1.0, k) / (1 + 0.3 * np.arange(k)), 0.0002, r)
    stoss = np.hanning(proben(kontakt * 0.5) + 2)
    x = norm(np.convolve(x, stoss / stoss.sum())[:n])
    kante = norm(band(rauschen(n, r), 1100, np.clip(5.5 / kontakt, 2200, 6500), 1) * abfall(n, 0.010 + 4 * kontakt, 0.0002))  # die Kanten knirschen kurz
    return norm(raender(x + kante * koernig, 0.0001, sek * 0.2))


def hohl(r, f, sek=0.16, t60=0.07, knick=0.1):
    """Hohlraum in Topf oder Kasten: kurzer Klopfer, dessen Ton beim Anschlag minimal nachgibt. Luft macht ihn rau."""
    n = proben(sek)
    t = np.arange(n) / RATE
    kurve = f * (1 + knick * np.exp(-t / 0.009)) * (1 + 0.012 * wandern(n, 40, r))
    luft = tief(rauschen(n, r), 70)
    return raender(gleiten(kurve) * (1 + 0.35 * luft / np.std(luft)) * abfall(n, t60, 0.0009), 0.0002, 0.02)


def gluck(r, f, hart=1.0):
    """Ein Kiesel klopft im Tontopf: hohler Bauch, Topfwand und der Kiesel selbst."""
    return norm(mische(0.17, (0, hohl(r, f, 0.16, 0.075), 0.75), (0, tock(r, "ton", f * 1.83, 0.12, 0.0008), 0.5),
        (0, tock(r, "kiesel", r.uniform(1150, 1700), 0.06, 0.0004, 1, 0.6), 0.42 * hart)))


@lru_cache(maxsize=16)
def vorrat(stoff, von, bis, kontakt, zahl=22):
    """Eine Handvoll verschiedener Körner, damit dichte Geräusche schnell gerechnet sind."""
    r = zufall([len(stoff), int(von), int(bis), zahl])
    return [tock(r, stoff, np.exp(r.uniform(np.log(von), np.log(bis))), 0.22, kontakt) for _ in range(zahl)]


def streuen(r, sek, dichte, kurve, koerner, hoehe=None):
    """Körner fallen zufällig: dichte je Sekunde, kurve [(Sekunde, Stärke)] steuert Menge und Kraft, hoehe die Tonlage."""
    aus = np.zeros(proben(sek + 0.3))
    k = np.asarray(kurve, float)
    for t in np.sort(r.uniform(0, sek, int(dichte * sek))):
        st = np.interp(t, k[:, 0], k[:, 1])
        if r.uniform() > st:
            continue
        schritt = r.uniform(0.85, 1.18) * (1 if hoehe is None else np.interp(t, *np.transpose(hoehe)))
        x = koerner[r.integers(len(koerner))]
        x = np.interp(np.arange(0, len(x) - 1, schritt), np.arange(len(x)), x)
        i = proben(t)
        m = min(len(x), len(aus) - i)
        aus[i:i + m] += x[:m] * st * r.uniform(0.2, 1.0) ** 1.6
    return aus


def rucken(r, sek, takt, korn, unruhe=0.12):
    """Haften und Rutschen: takt [(Sekunde, Rucke je Sekunde)], jeder Ruck ist ein eigenes Korn korn(t) -> Feld."""
    aus = np.zeros(proben(sek + 0.4))
    t = 0.0
    while t < sek:
        x = korn(t)
        i = proben(t)
        m = min(len(x), len(aus) - i)
        aus[i:i + m] += x[:m] * r.uniform(0.55, 1.0)
        t += np.exp(r.normal(0, unruhe)) / np.interp(t, *np.transpose(takt))
    return aus


def leder(r, f=110, sek=0.16):
    """Weicher Patsch: Lederhandschuh auf Stein."""
    n = proben(sek)
    return norm(schlag(n, f * 2, f, 0.012, sek * 0.8, 0.001) + norm(band(rauschen(n, r), 180, 900)) * abfall(n, 0.05, 0.001) * 0.7)


def meissel(r, f=1250, v=1.0):
    """Holzhammer auf Meißel auf Stein: kurzes Eisen, Holz dahinter, zwei Splitter springen ab."""
    x = mische(0.22, (0, tock(r, "eisen", f, 0.18, 0.0005), 0.45), (0, tock(r, "klotz", 430, 0.18, 0.0011), 0.8), (0.001, tock(r, "fels", 560, 0.2, 0.0008, 0.6), 0.6),
        (0.03 + 0.02 * r.uniform(), tock(r, "kiesel", 1500, 0.05, 0.0004), 0.10))
    return norm(x) * v


def kullern(r, f=900, abstand=0.11, zahl=7, treu=0.72):
    """Ein Kiesel hüpft aus: Die Abstände werden immer kürzer, die Hüpfer leiser."""
    teile, t = [], 0.0
    for i in range(zahl):
        teile.append((t, tock(r, "kiesel", f * r.uniform(0.94, 1.06), 0.09, 0.0006), 0.8 ** i))
        t += abstand * treu ** i
    return mische(t + 0.12, *teile)


def raum(x, r, anteil=0.09, sek=0.22, frisch=6.0):
    """Die Werkstatt selbst: ein kleiner Raum voller Bretter, kaum hörbar. frisch (dB) hebt den Anschlag, damit es nah klingt."""
    x = glanz(x, 1900, frisch)
    return raender(draussen(x, r, anteil, sek, 2200)[:len(x)], 0.0002, 0.04)


# --- Die Brocken ---

def laeufer_laut(r, v):
    """Kiesel schnattern im Tontopf. Der Tonbogen (Halbtöne über der Zeit) macht den Ausdruck, am Ende sitzt immer ein deutlicher Schlenker."""
    sek, takt, bogen, pausen = [
        (0.50, [(0, 15), (0.5, 21)], [(0, 3), (0.26, -2), (0.4, 2), (0.5, 5)], [(0.17, 0.23)]),  # fragend: stutzt, dann hinauf
        (0.70, [(0, 23), (0.7, 26)], [(0, 0), (0.1, 6), (0.21, 1), (0.3, 8), (0.42, 2), (0.54, 9), (0.7, 1)], [(0.2, 0.25), (0.42, 0.47)]),  # schnatternd
        (0.62, [(0, 22), (0.62, 9)], [(0, 1), (0.14, 5), (0.62, -6)], []),  # zufrieden: rollt langsam aus
        (0.56, [(0, 19), (0.56, 31)], [(0, 0), (0.13, 7), (0.17, 1), (0.36, 11), (0.4, 4), (0.56, 14)], [(0.13, 0.17)]),  # aufgeregt: überschlägt sich
    ][v]
    schlenker = [(0.56, 11), (0.76, 5), (0.76, -8), (0.62, 16)][v]
    teile, t, i = [], 0.0, 0
    while t < sek:
        if not any(a < t < b for a, b in pausen):
            halb = np.interp(t, *np.transpose(bogen)) + (1.0 if i % 2 else -0.5) + r.normal(0, 0.3)  # zwei Kiesel wechseln sich ab
            teile.append((t, gluck(r, 345 * 2 ** (halb / 12), r.uniform(0.6, 1.2)), (0.9 if i % 3 == 0 else 0.36) * (0.65 + 0.045 * np.clip(halb, -6, 12)) * r.uniform(0.8, 1.05)))
        t += r.normal(1, 0.07) / np.interp(t, *np.transpose(takt))
        i += 1
    teile.append((schlenker[0], gluck(r, 345 * 2 ** (schlenker[1] / 12), 1.0), 1.0))
    if v == 2:
        teile.append((schlenker[0] + 0.085, gluck(r, 345 * 2 ** (-11 / 12), 0.5), 0.6))
    rollen = streuen(r, sek, 90, [(0, 0.5), (sek * 0.7, 0.6), (sek, 0)], vorrat("kiesel", 800, 1500, 0.0007))  # Kiesel reiben am Topfboden
    return raum(satt(mische(0.9, *teile, (0, rollen, 0.10)), 1.3), r, 0.06, 0.15)


def laeufer_schritt(r, v):
    """Hüpfer: zwei Kieselfüße kurz nacheinander auf Schiefer."""
    f = [620, 700, 560, 660][v]
    return mische(0.2, (0, tock(r, "klotz", f, 0.12, 0.0013), 0.8), (0, leder(r, 190, 0.08), 0.2), (0.026 + 0.006 * v, tock(r, "kiesel", f * 1.6, 0.09, 0.0009), 0.45))


def buckel(sek, drehung, flach=0.08):
    """Kraft an der Berührstelle zweier Mühlsteine, Umdrehung für Umdrehung. drehung [(Sekunde, Umdrehungen je Sekunde)]."""
    winkel = 2 * np.pi * np.cumsum(verlauf(proben(sek), drehung)) / RATE
    return flach + (1 - flach) * np.clip(0.75 * np.sin(winkel) + 0.4 * np.sin(2 * winkel + 1.1) + 0.12, 0, 1) ** 1.2


def muehle(r, sek, drehung, kurve, tonlage=1.0, flach=0.08):
    """Zwei Mühlsteine: Bei jeder Umdrehung kommen dieselben Buckel wieder vorbei."""
    n = proben(sek + 0.3)
    st = buckel(sek + 0.3, drehung, flach) * verlauf(n, kurve)
    t = np.arange(0, sek, 0.01)
    huelle = list(zip(t, st[(t * RATE).astype(int)]))
    hoehe = [(a, tonlage * (0.8 + 0.12 * b)) for a, b in drehung]
    koerner = streuen(r, sek, 230, huelle, vorrat("fels", 230, 760, 0.0013), hoehe)
    sand = streuen(r, sek, 300, huelle, vorrat("kiesel", 800, 1700, 0.0006))
    rumpf = band(rauschen(n, r), 90 * tonlage, 300 * tonlage) * st
    return mische(sek + 0.3, (0, norm(koerner), 0.8), (0, norm(sand), 0.38), (0, norm(rumpf), 0.28))


def panzer_laut(r, v):
    """Mahlen, dann klappen die Platten zu. Der zweite Laut ist ein kurzes, mürrisches Doppelmahlen."""
    if v == 0:
        zu, dreh, kurve = 1.17, [(0, 2.4), (0.6, 4.4), (1.15, 2.6)], [(0, 0.3), (0.12, 0.8), (0.6, 1), (1.05, 0.6), (1.15, 0)]
    else:
        zu, dreh, kurve = 1.03, [(0, 3.4), (0.4, 2.6), (0.5, 4.4), (1.0, 2.2)], [(0, 0.3), (0.06, 1), (0.36, 0.7), (0.42, 0.03), (0.5, 0.03), (0.56, 1), (0.9, 0.7), (1.0, 0)]
    mahlen = muehle(r, zu - 0.02, dreh, kurve, 1.0 - 0.14 * v)

    def ruck(t):
        return tock(r, "fels", (128 if v == 0 else 112) * r.uniform(0.97, 1.03), 0.2, 0.0035, 0.45)
    stimme = rucken(r, zu - 0.05, [(0, 20), (zu * 0.5, 34), (zu, 17)], ruck) * buckel(zu + 0.35, dreh, 0.2) * verlauf(proben(zu + 0.35), kurve)
    klapp = mische(0.45, (0, tock(r, "fels", 175 - 20 * v, 0.4, 0.002, 1.3), 1.0), (0.034, tock(r, "schiefer", 330 - 30 * v, 0.3, 0.0015, 0.8), 0.5), (0, leder(r, 80, 0.2), 0.6))
    return raum(satt(mische(1.65, (0, mahlen, 0.75), (0, norm(stimme), 0.55), (zu, klapp, 0.8)), 1.5), r)


def werfer_aus(r, v):
    """Ein Balken wird gespannt: Klopfzeichen auf dem Kasten, dann knarzt es immer schneller und höher, bis es festsitzt."""
    sek = [0.78, 0.92][v]
    f0 = [205, 180][v]
    lauf = [(0, 11), (sek * 0.5, 24), (sek, 62)] if v == 0 else [(0, 14), (0.3, 32), (0.42, 13), (sek, 66)]  # der zweite greift einmal nach
    ton = [(0, 1.0), (sek * 0.5, 1.25), (sek, 1.9)] if v == 0 else [(0, 1.0), (0.3, 1.35), (0.42, 1.05), (sek, 2.0)]

    def ruck(t):
        f = f0 * np.interp(t, *np.transpose(ton)) * np.exp(r.normal(0, 0.045))  # Balken steigt ruckweise, der Kasten bleibt gleich
        kasten = [(0, hohl(r, f0 * k * r.uniform(0.98, 1.02), 0.19, 0.09, 0.04), st * r.uniform(0.3, 1.0)) for k, st in ((1.0, 0.6), (1.63, 0.45), (2.9, 0.35))]
        return mische(0.2, *kasten, (0, tock(r, "klotz", f * 2.0, 0.14, 0.0008, 0.8), r.uniform(0.5, 0.9)), (0, tock(r, "klotz", f * 4.3, 0.07, 0.0005, 0.7), r.uniform(0.1, 0.5)))
    knarz = rucken(r, sek, lauf, ruck, 0.07) * verlauf(proben(sek + 0.4), [(0, 0.45), (sek * 0.5, 0.7), (sek, 1.0), (sek + 0.4, 1.0)])
    fasern = streuen(r, sek, 60, [(0, 0.1), (sek, 1)], vorrat("klotz", 900, 1700, 0.0005, 12))
    klopf = [(0.0, tock(r, "klotz", f0 * 1.5, 0.2, 0.0014, 1.4), 0.8), (0.0, hohl(r, f0, 0.2, 0.14), 0.8)]
    fest = mische(0.25, (0, tock(r, "klotz", f0 * 3.1, 0.2, 0.0007, 1.3), 0.9), (0, hohl(r, f0 * 2.1, 0.2, 0.09), 0.6))
    return raum(satt(mische(1.2, *klopf, (0.09, norm(knarz), 0.85), (0.09, fasern, 0.2), (sek + 0.11, fest, 0.9)), 1.6), r)


def anfuehrer_ruf(r, v):
    """Ein Steinbruch räuspert sich: zweimal kurz, dann ein langes Grollen, ein Block kippt um. Zuletzt kullert ein einzelner Kiesel."""
    huelle = [(0, 0), (0.05, 0.75), (0.26, 0.5), (0.34, 0.03), (0.46, 0.03), (0.52, 0.85), (0.74, 0.5), (0.82, 0.05), (0.92, 0.1), (1.12, 1), (1.7, 0.9), (2.15, 0.35), (2.3, 0)]
    dreh = [(0, 3.5), (0.5, 4), (1.1, 3.2), (1.5, 4.6), (2.3, 1.8)]
    takt = [(0, 34), (0.3, 24), (0.5, 38), (0.8, 25), (0.95, 27), (1.35, 46), (2.3, 17)]
    lage = [(0, 1.0), (0.3, 0.8), (0.5, 1.15), (0.8, 0.85), (0.95, 0.9), (1.35, 1.3), (2.3, 0.7)]

    def ruck(t):
        f = np.interp(t, *np.transpose(lage)) * r.uniform(0.96, 1.04)
        return mische(0.35, (0, tock(r, "fels", 86 * f, 0.34, 0.004, 0.3), 0.55), (0, tock(r, "fels", 235 * f, 0.25, 0.0016, 0.5), 0.9), (0, hohl(r, 165 * f, 0.2, 0.08, 0.03), 0.45), (0, tock(r, "fels", 520 * f, 0.15, 0.001, 0.6), 0.35))
    kehle = norm(rucken(r, 2.3, takt, ruck, 0.16)) * verlauf(proben(2.7), huelle) * buckel(2.7, dreh, 0.35)
    schutt = muehle(r, 2.3, dreh, huelle, 0.75)
    platten = streuen(r, 2.3, 26, huelle, vorrat("schiefer", 260, 620, 0.0014, 14))
    kippt = mische(0.8, (0, tock(r, "fels", 96, 0.8, 0.004, 1.2), 1.0), (0, grosse_trommel(r, 0.7, 58)[:proben(0.8)], 0.45), (0.05, tock(r, "fels", 230, 0.4, 0.0018), 0.45))
    x = mische(3.3, (0, kehle, 0.95), (0, schutt, 0.5), (0, platten, 0.35), (2.12, kippt, 0.85), (2.55, kullern(r, 820, 0.15, 6), 0.16))
    return raum(glocke_eq(satt(hoch(x, 60), 2.4), 520, 0.7, 4), r, 0.14, 0.4, 4)


# --- Treffer ---

def treffer(r, v):
    """Pfeil steckt im Lehm: Holzschaft tockt, Lehm bricht, ein, zwei Krümel."""
    f = [345, 385, 315, 365][v]
    kruemel = [(0.045 + 0.035 * i * r.uniform(0.8, 1.3), tock(r, "kiesel", r.uniform(850, 1350), 0.07, 0.0007), 0.24 * 0.75 ** i) for i in range(2 + v % 3)]
    return raum(satt(mische(0.36, (0, tock(r, "klotz", f, 0.22, 0.0011, 1.2), 0.9), (0, leder(r, 125 + 8 * v, 0.15), 0.42), (0.003, tock(r, "ton", f * 1.9, 0.14, 0.0006, 1, 0.8), 0.7), *kruemel), 2.0), r, 0.05, 0.12, 5)


def klangstab(r, f, sek=0.5, t60=0.33):
    """Gestimmter Schieferstab auf Filz, mit Holz geschlagen: kurz und satt wie ein Marimbaton, aber steinern."""
    n = proben(sek)
    x = np.zeros(n)
    for verstimmt, st in ((1.0, 1.0), (1.0045, 0.5)):
        x += schwinger(n, f * verstimmt * np.array([1, 2.74, 5.2]), t60 * np.array([1, 0.35, 0.12]), np.array([1, 0.34, 0.14]) * st, 0.0008, r)
    return norm(mische(sek, (0, norm(x), 0.8), (0, tock(r, "klotz", f * 0.75, 0.1, 0.0007), 0.4), (0, tock(r, "schiefer", f * 1.5, 0.12, 0.0006, 0.5), 0.25)))


def treffer_schwach(r, v):
    """Volltreffer: derselbe Tock, dazu springt ein Dreiklang aus Schieferstäben heraus."""
    toene = [(587.3, 880.0, 1174.7), (698.5, 880.0, 1318.5)][v]
    stab = [(0.004 + 0.062 * i, klangstab(r, f, 0.55, 0.36 - 0.05 * i), 0.62 + 0.1 * i) for i, f in enumerate(toene)]
    return raum(satt(mische(0.72, (0, tock(r, "klotz", 330, 0.2, 0.001), 0.55), (0, leder(r, 130, 0.15), 0.4), *stab), 1.3), r, 0.08, 0.25)


def tot(r, v):
    """Ein Tontopf voller Steine fällt von der Werkbank. Danach kommt jedes Mal etwas anderes zur Ruhe."""
    bruch = [(0.011 * i * r.uniform(0.6, 1.4), tock(r, "ton", r.uniform(260, 620), 0.25, 0.0009, 1.3), 0.7 * 0.86 ** i) for i in range(8)]
    wucht = [(0, leder(r, 84 + 5 * v, 0.24), 0.6), (0, tock(r, "fels", 215 + 15 * v, 0.35, 0.0014, 1.1), 0.9)]
    steine = streuen(r, 0.6, 85, [(0, 1), (0.15, 0.7), (0.6, 0.05)], vorrat("fels", 380, 1000, 0.0009))
    if v == 0:  # eine Schieferplatte trudelt aus
        teile, t = [], 0.0
        for i in range(15):
            teile.append((t, tock(r, "schiefer", 470 * (1.07 if i % 2 else 1.0) * (1 + 0.012 * i), 0.12, 0.001, 0.6), 0.88 ** i))
            t += 0.088 * 0.9 ** i
        ruhe = (0.36, mische(1.0, *teile), 0.5)
    elif v == 1:  # Kiesel hüpfen eine Treppe hinab
        ruhe = (0.30, mische(0.9, (0, kullern(r, 980, 0.15, 7), 0.8), (0.11, kullern(r, 690, 0.17, 6), 0.8)), 0.55)
    else:  # ein Holzklotz kippelt und fällt
        ruhe = (0.40, mische(0.8, *[(a, tock(r, "klotz", f, 0.2, 0.0013, 1.3), s) for a, f, s in ((0, 390, 0.7), (0.17, 350, 0.55), (0.30, 390, 0.4), (0.47, 300, 1.0))]), 0.65)
    return raum(satt(mische(1.2, *wucht, *bruch, (0.02, steine, 0.5), ruhe), 1.7), r)


# --- Glocke und Bau ---

def glocke(r, v):
    """Schwere Werkstattglocke, die Hand liegt noch halb darauf: Der Holzklöppel ist so wichtig wie der Ton."""
    f = 220.0 * [1.0, 0.997, 1.004][v]
    ton = tief(bronze(r, f, 3.4, [3.0, 2.6, 3.3][v], [0.8, 1.0, 0.65][v]), 4200, 1)
    holz = mische(0.3, (0, tock(r, "klotz", [360, 400, 335][v], 0.25, 0.0009, 1.5, 0.9), 1.0), (0, leder(r, 105, 0.2), 0.6))
    nach = [(0.115, holz, 0.16)] if v == 1 else [(0.42, mische(3.0, (0, ton[:proben(2.9)], 0.35), (0, holz, 0.3)), 1.0)] if v == 2 else []  # prallt nach oder schlägt leise zweimal
    return raum(satt(glocke_eq(mische(3.4, (0, ton, 0.95), (0, holz, 0.75), *nach), 900, 0.6, 8), 2.8), r, 0.10, 0.5)


def quader(r, f, schwer, sek):
    """Steinblock trifft auf Steinblock: Kante, Körper, Boden."""
    n = proben(sek)
    return mische(sek, (0, tock(r, "fels", f, sek, 0.0012 + 0.002 * schwer, 0.7 + 1.0 * schwer), 1.0), (0, tock(r, "fels", f * 2.7, 0.3, 0.0009), 0.75), (0.002, tock(r, "schiefer", 520 + 1.2 * f, 0.25, 0.0008, 0.7 + 0.5 * schwer), 0.45),
        (0, schlag(n, 210 - 60 * schwer, 110 - 48 * schwer, 0.022, 0.12 + 0.42 * schwer, 0.001), 0.3 + 0.2 * schwer))


def bau_schlag(r, v, gewicht):
    """Ein Quader rastet ein, der Hammer setzt ihn nach. Leichte Steine sind helle Hammerschläge, schwere sind ganze Blöcke."""
    sek = 0.35 + 0.75 * gewicht
    f = (330 - 215 * gewicht) * [1.0, 1.09, 0.94, 1.04][v % 4]
    teile = [(0, quader(r, f, gewicht, sek), 1.0), (0, tock(r, "klotz", 420, 0.2, 0.001), 0.35 * (1.2 - gewicht))]
    if gewicht > 0.8:  # setzt sich mit einem zweiten Rums und etwas Sand
        teile += [(0.055, quader(r, f * 1.35, 0.5, 0.4), 0.38), (0.03, streuen(r, 0.3, 90, [(0, 0.8), (0.3, 0)], vorrat("kiesel", 700, 1500, 0.0007)), 0.16)]
    else:
        teile.append((0, meissel(r, 1100 + 60 * (v % 3)), 0.4))
    x = raum(satt(mische(sek + 0.1, *teile), 1.8 + 0.8 * gewicht), r, 0.05 + 0.08 * gewicht, 0.35, 4)
    return raender(x[:proben(0.29 - 0.03 * (v - 16))], 0.0001, 0.2) if v >= 16 else x  # die letzten drei hält eine Hand fest, damit die Pause still wird


def bau_ruck(r, v):
    """Die Krone bricht los: Knacken, ein Ruck, dann schiebt sich Fels über Fels."""
    knack = [(0.035 * i, tock(r, "fels", 520 - 90 * i, 0.3, 0.001, 1.0), 0.6 + 0.1 * i) for i in range(3)]
    schub = muehle(r, 1.05, [(0, 6), (1.05, 2)], [(0, 0), (0.05, 1), (0.6, 0.6), (1.05, 0)], 0.6)
    return raum(satt(mische(1.55, *knack, (0.09, quader(r, 92, 1.0, 1.1), 1.0), (0.09, grosse_trommel(r, 0.9, 58), 0.45), (0.13, schub, 0.95)), 2.0), r, 0.15, 0.6, 4)


def bau_schluss(r, v):
    """Der Schlussstein sitzt: der größte Block, alle Trommeln, Bronze und eine tiefe Saite in D. Nur hier gibt es richtigen Hall."""
    block = [(0, quader(r, 84, 1.0, 1.6), 1.0), (0.004, quader(r, 137, 0.9, 1.2), 0.6), (0.09, quader(r, 190, 0.6, 0.6), 0.3)]
    fell = [(0, grosse_trommel(r, 1.0, 55), 0.55), (0, grosse_trommel(r, 0.9, 73.4), 0.45), (0, rahmentrommel(r, "dum", 0.8), 0.4)]
    klang = [(0, tief(bronze(r, 146.8, 3.8, 5.0, 0.7), 3200, 1), 0.6)]
    klang += [(0.004 * i, norm(saite(f, 3.4, r, 3.2, 0.45, 0.2, 3000)), 0.34) for i, f in enumerate((73.4, 110.0, 146.8, 220.0, 293.7, 370.0))]
    schutt = streuen(r, 1.3, 60, [(0, 0), (0.08, 0.9), (0.4, 0.5), (1.3, 0)], vorrat("fels", 380, 1000, 0.0009))
    wucht = satt(glocke_eq(hoch(mische(4.0, *block, *fell, (0, schutt, 0.3)), 50), 550, 0.6, 6), 3.0)
    akkord = satt(glocke_eq(hoch(mische(4.0, *klang), 70), 650, 0.6, 6), 2.2)
    x = satt(mische(4.0, (0, wucht, 0.8), (0, akkord, 0.75)), 2.2)
    return raender(draussen(x, r, 0.6, 1.6, 3400)[:proben(4.0)], 0.0002, 1.0)


# Hochbau: Der Bass steigt wie im Hauptthema die Mauer hinauf, ein Akkord je Viertel. Der Schlussstein macht aus Moll Dur.
STUFEN = [(8, "Dm"), (10, "C/E"), (12, "F"), (14, "G"), (16, "Am"), (18, "G/H"), (20, "C"), (22, "A")]


def bau_musik(r, marken):
    """Die Bauleute sind das Orchester. Die Quader schlagen auf den Achteln, Meißel, Holz und Trommeln antworten dazwischen."""
    S = marken["ruck"] / 4  # eine Achtel
    p = Mischpult(72, 4, 0.7, 3200, 3)
    lang = p.laenge

    def spur(liste, pegel, seite=0.0, hall=-20.0):  # Zeiten in Achteln
        p.schlaege([(t / 2, x) for t, x in liste], pegel, seite, hall)

    def staerke(t):  # wächst vom ersten Stein bis zur Atempause
        return float(np.interp(t, [0, 8, 14, 22.7, 24], [0.12, 0.38, 0.6, 1.0, 0.9]))

    def reihe(von, bis, schritt, muster):  # Muster aus Ziffern 0 bis 9
        return [(von + i * schritt, int(muster[i % len(muster)]) / 9) for i in range(int(round((bis - von) / schritt))) if muster[i % len(muster)] != "0"]

    # Meißel links und rechts im Wechsel, erst einzeln, dann in Rollen
    links = reihe(8, 14, 0.5, "00950075") + reihe(14, 18, 0.5, "07090706") + reihe(18, 22.5, 0.25, "0706090607")
    rechts = reihe(10, 14, 0.5, "00000907") + reihe(14, 18, 0.5, "00700095") + reihe(18, 22.5, 0.25, "00600080")
    spur([(1.0, meissel(r, 1150, 0.10)), (2.5, meissel(r, 1150, 0.08)), (3.0, meissel(r, 1300, 0.12))] + [(t, meissel(r, 1150, s * staerke(t))) for t, s in links], -4, -0.55)
    spur([(t, meissel(r, 1380, s * staerke(t))) for t, s in rechts], -5, 0.6)
    # Holzklötze im Muster 3-3-2: das zieht nach vorn
    holz = reihe(8, 22.5, 0.5, "90060090" "60090060")
    spur([(t, mische(0.3, (0, tock(r, "klotz", 300 if i % 3 else 245, 0.25, 0.0012, 1.4), 1), (0, hohl(r, 190, 0.2, 0.12), 0.6)) * s * staerke(t)) for i, (t, s) in enumerate(holz)], -2, 0.3)
    # Große Trommeln: Auftakte vor den Quadern, am Ende ein Wirbel
    trommel = [(4, 0.5), (5.5, 0.25), (6, 0.3), (7.5, 0.35), (9.5, 0.6), (11.5, 0.7), (13.5, 0.7), (15, 0.5), (15.5, 0.8), (17, 0.6), (17.5, 0.9)]
    trommel += reihe(18, 21, 0.5, "759687") + reihe(21, 22.6, 0.25, "6677889")
    spur([(t, grosse_trommel(r, 0.95, 62 if i % 2 else 55) * s * staerke(t)) for i, (t, s) in enumerate(trommel)] + [(24, grosse_trommel(r, 1, 55)), (28, grosse_trommel(r, 0.45, 60)), (30, grosse_trommel(r, 0.25, 60))], -5, 0, -16)
    spur([(t, rahmentrommel(r, "dum", s * staerke(t))) for t, s in reihe(12, 22.5, 0.5, "0607")], -8, -0.25)

    # Tiefe Saiten: Grundton und Oktave, später laufende Sechzehntel
    tiefe, zupf = [], []
    for t, name in STUFEN:
        grund, toene = AKKORD[name]
        s = 0.2 + 0.8 * staerke(t)
        ende = min(t + 2, 22.7)
        tiefe += [(t / 2, (ende - t) / 2, grund - 12 if grund > 45 else grund, s)]
        if t < 22:
            tiefe += [(t / 2 + 0.5, 0.22, grund, s * 0.7), (t / 2 + 0.75, 0.22, grund, s * 0.8)]
        schritt = 0.5 if t >= 12 else 1.0
        lauf = [toene[k] - 12 for k in (0, 2, 1, 3)]
        zupf += [((t + i * schritt) / 2, 0.3, lauf[i % 4], s * (0.9 if i % 2 == 0 else 0.65)) for i in range(int(round((ende - t) / schritt)))]
    tiefe += [(12, 4, 38, 1.0), (12, 4, 26, 0.8), (14, 1, 33, 0.5), (15, 2, 38, 0.6)]
    zupf += [(12 + 0.02 * i, 4, m, 0.9) for i, m in enumerate((38, 45, 50, 57, 62, 66))] + [(16 + 0.03 * i, 1.3, m, 0.35) for i, m in enumerate((50, 57, 62, 66))]
    p.spur(bass(tiefe, p.schlag, lang, r), -4, 0, -20)
    p.spur(laute(zupf, p.schlag, lang, r, 0.003), -8, -0.15, -18)

    # Hörner: steigen über dem Bass hinauf und rufen am Schlussstein den Anfang des Hauptthemas, jetzt in Dur
    oben = [(8, 1, 52, 0.45), (9, 1, 55, 0.6), (10, 1, 60, 0.75), (11, 0.33, 61, 0.9), (12, 1.5, 62, 1.0), (13.5, 0.5, 57, 0.85), (14, 1, 62, 0.95), (15, 0.5, 64, 0.9), (15.5, 1.7, 66, 0.85)]
    unten = [(9, 1, 50, 0.5), (10, 1, 52, 0.65), (11, 0.33, 57, 0.8), (12, 3.5, 54, 0.75), (15.5, 1.7, 57, 0.6)]
    p.spur(hoerner(oben, p.schlag, lang, r, 0.9), -1, 0.12, -10)
    p.spur(hoerner(unten, p.schlag, lang, r, 0.8), -4, -0.2, -10)

    # Fels unter allem: fast still, nach dem Ruck deutlich, wächst mit
    sek = marken["ende"]
    kurve = [(0, 0.05), (marken["ruck"], 0.12), (marken["ruck"] + 0.1, 0.8), (marken["aufbau"], 0.45), (marken["stille"], 1.0), (marken["stille"] + 0.05, 0), (sek, 0)]
    p.spur(muehle(r, sek, [(0, 1.2), (marken["stille"], 4.8), (sek, 1)], kurve, 0.6, 0.3), -10, 0, -24)

    x = glocke_eq(glocke_eq(p.fertig(-18, False, 14.55), 60, 0.8, -4), 700, 0.6, 3)
    # Atempause: alle halten die Hände still, nur ein Kiesel fällt
    t = np.arange(len(x)) / RATE
    zu, auf = marken["stille"], marken["schluss"]
    x *= np.interp(t, [0, 1.6, 1.68, 3.3, 7.5, zu, zu + 0.12, auf - 0.004, auf, auf + 1.9, marken["ende"], 14.5], [0.35, 0.5, 1.2, 1.5, 1.4, 1.5, 0.004, 0.004, 2.1, 1.7, 0.9, 0])[:, None]
    for wo, was, st in ((zu + 0.2, kullern(r, 900, 0.09, 3), 0.010), (marken["ende"] - 1 * S, meissel(r, 1150), 0.035), (marken["ende"], meissel(r, 1150), 0.022), (marken["ende"] + S / 2, meissel(r, 1300), 0.028)):
        i = proben(wo)
        x[i:i + len(was)] += was[:len(x) - i, None] * st
    return x
