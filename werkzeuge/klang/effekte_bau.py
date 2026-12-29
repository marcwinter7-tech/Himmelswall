"""Klänge des Hochbaus. Die Schläge löst src/klang/hochbauklang.gd nach dem Plan der Szene aus, bau_grollen läuft von Anfang an mit.
Die Musik dazu ist musik.hochbau(). Jeder Bauch steht auf D oder A, das passt zu jeder ihrer Harmonien."""
from bausteine import *
from moos import *
from stoffe import *

STILLE, SCHLUSS = 9.375, 10.0  # Marken der Szene in Sekunden


def quader(r, dauer, bauch, t60, weich, groesse, nass=0.0, hart=0.6):
    """Ein Stein sitzt: ganz kurz Stein, dann der gestimmte Bauch (Hertz, Dauer) im weichen Lehm (weich: Tonlage), nasses Nachgeben."""
    fell = lambda f, d: tief(trommel(r, f, d), 1.25 * f)  # die schiefen Obertöne des Fells würden den Bauch verstimmen
    x = mische(dauer, (0, fell(bauch, t60), 0.7), (0, fell(2 * bauch, t60 * 0.6), 0.55), (0, pock(r, weich, min(dauer, 0.4), 1.0, 0.7), 0.9),
        (0, tief(stein(r, groesse, min(dauer, 0.35), 0.8), 3600), hart))
    return x + mische(dauer, (0.02, schmatz(r, 0.04 + 0.1 * t60, 560, 240, 260), nass)) if nass else x


def bau_ruck(r, v):
    """Die Krone löst sich: tiefer Ruck, Wurzeln reißen aus dem Lehm, der Boden saugt nach."""
    x = mische(1.7, (0, trommel(r, 73.4, 0.9), 0.7), (0, trommel(r, 36.7, 1.0), 0.45), (0, pock(r, 130, 0.4, 1.2, 0.8), 0.8), (0.03, knarz(r, 0.95, [(0, 46), (0.95, 9)], 0.8), 0.6),
        (0.12, schmatz(r, 0.55, 190, 560, 170), 0.5), (0.3, klumpen(r, 1.0, 12, (95, 260)), 0.5))
    for t in (0.0, 0.11, 0.17, 0.34, 0.52):  # Steine springen aus ihren Fugen
        x += mische(1.7, (t, tief(stein(r, 2.4, 0.25, 0.6), 2200), 0.3))
    return glanz(satt(waldraum(x, r, 0.2, 0.5, 1100), 1.8), 350, 5)[:proben(1.8)] * verlauf(proben(1.8), [(0, 1), (1.2, 1), (1.8, 0)])


def bau_stein_gross(r, v):
    """Ein mannshoher Quader sinkt in Lehm und Wurzeln und sitzt. Danach gibt der Boden nach, jedes Mal ein wenig anders."""
    f, dauer = ((73.4, 1.1), (110, 1.05), (73.4, 1.2), (110, 1.05), (73.4, 1.05))[v]
    x = 1.3 * quader(r, dauer, f, 0.5, (225, 250, 205, 235, 262)[v], (2.6, 2.2, 3.2, 2.5, 2.0)[v], 0.28, 0.95)
    nachher = [(0.10, knarz(r, 0.6, [(0, 40), (0.6, 9)], 0.9), 0.08), (0.18, klumpen(r, 0.6, 6, (150, 340)), 0.04), (0.12, schmatz(r, 0.34, 520, 230, 170), 0.09)]
    x += mische(dauer, (0, trommel(r, f / 2 if f < 100 else 55, 0.7), 0.22), nachher[v % 3], *(nachher[1:2] if v == 2 else ()))
    return tief(glanz(satt(waldraum(x, r, 0.26, 0.95, 1400), 1.6), 260, 9), 6000, 1)[:proben(dauer)] * verlauf(proben(dauer), [(0, 1), (dauer * 0.75, 1), (dauer, 0)])


def bau_stein_mittel(r, v):
    """Ein Quader, den zwei Leute tragen: kürzer und trockener, der Bauch eine Oktave höher."""
    dauer = (0.6, 0.52, 0.66, 0.55, 0.5, 0.62)[v]
    x = quader(r, dauer, (146.8, 110, 110, 146.8, 110, 146.8)[v], 0.36, (290, 265, 245, 310, 280, 255)[v], (1.6, 1.9, 2.1, 1.4, 1.7, 1.8)[v], 0.17, 0.8)
    if v % 3 == 2:
        x += mische(dauer, (0.13, klumpen(r, 0.25, 3, (180, 340)), 0.07))
    return tief(glanz(satt(waldraum(x, r, 0.2, 0.45, 1400), 1.6), 320, 7), 6000, 1)[:proben(dauer)] * verlauf(proben(dauer), [(0, 1), (dauer * 0.6, 1), (dauer, 0)])


def bau_stein_klein(r, v):
    """Handgroßer Stein ins Moosbett: knackig und sofort wieder weg, damit dichte Folgen ein klarer Rhythmus bleiben."""
    dauer = 0.27
    x = quader(r, dauer, (220, 293.7, 220, 293.7, 293.7, 220)[v], 0.17, (400, 455, 370, 480, 430, 345)[v], (0.9, 0.75, 1.1, 0.8, 1.0, 1.2)[v], 0.0, 0.75)
    return tief(satt(x, 1.5), 5500, 1) * verlauf(proben(dauer), [(0, 1), (0.08, 1), (0.17, 0.3), (dauer, 0)])


def bau_pfeiler(r, v):
    """Der Lehm bricht auf, ein Pfeiler schiebt sich hoch: Schlag, dann steigendes Schmatzen und Knarren, oben ruckt er fest."""
    dauer, ende = (1.1, 0.95)[v], (0.72, 0.6)[v]
    x = quader(r, dauer, (110, 146.8)[v], 0.45, (240, 275)[v], 2.2, 0.0)
    x += mische(dauer, (0.05, schmatz(r, ende - 0.05, 190, (620, 720)[v], 190), 0.5), (0.04, knarz(r, ende - 0.04, [(0, 16), (ende, 44)], 1.6), 0.4), (ende, pock(r, (300, 340)[v], 0.25, 1.4, 0.6), 0.4))
    return tief(glanz(satt(waldraum(x, r, 0.14, 0.3, 1300), 1.5), 320, 5), 6000, 1)[:proben(dauer)]


def bau_gesims(r, v):
    """Das Gesims klappt ein: flacher Stein und hohles Holz fast zugleich, dann rastet die Kante nach."""
    dauer, nach = (0.44, 0.38, 0.5)[v], (0.075, 0.06, 0.09)[v]
    klapp = lambda f, g: norm(tief(holz(r, f, 0.25, 0.7), 2600) * 0.7 + tief(stein(r, g, 0.25, 0.6), 3400) * 0.6 + pock(r, f * 0.9, 0.25, 1.2, 0.5) * 0.7)
    f = (293.7, 440, 220)[v]
    x = mische(dauer, (0, klapp(f, 1.3), 0.9), (nach, klapp(f * 1.3, 0.9), 0.55), (0, trommel(r, (146.8, 110, 146.8)[v], 0.2), 0.35))
    return tief(satt(waldraum(x, r, 0.22, 0.45, 1600), 1.4), 5500, 1)[:proben(dauer)] * verlauf(proben(dauer), [(0, 1), (dauer * 0.5, 1), (dauer, 0)])


def bau_banner(r, v):
    """Schweres Tuch fällt aus der Rolle: ein Stoß Luft, immer schnellere Falten, am Ende schlägt die Stange weich an."""
    dauer, ende = (1.0, 0.85)[v], (0.66, 0.54)[v]
    n = proben(dauer)
    x = norm(band(rauschen(n, r), 180, 1100, 1)) * verlauf(n, [(0, 0.12), (ende * 0.8, 0.3), (ende, 0.1), (dauer, 0)])
    falten_ = ende * (1 - (1 - np.arange(7 + v) / (7 + v)) ** 1.5)  # die Rolle fällt immer schneller
    for i, t in enumerate(falten_):
        m = min(proben(0.13), n - proben(t))
        tuch = band(rauschen(m, r), r.uniform(150, 220), r.uniform(900, 1500), 1) * abfall(m, 0.11, 0.002 if i == 0 else 0.009)
        x[proben(t):proben(t) + m] += norm(tuch) * (0.9 if i == 0 else r.uniform(0.45, 0.7))
    x += mische(dauer, (0, pock(r, 210, 0.2, 2.0, 0.6), 0.4), (ende, pock(r, (190, 220)[v], 0.25, 2.2, 0.9), 0.7), (ende + 0.05, tief(holz(r, 310, 0.2, 0.6), 1800), 0.2))
    return tief(satt(waldraum(x, r, 0.12, 0.25, 1300), 1.3), 4000, 1)[:n]


def bau_schluss(r, v):
    """Schlussstein: Der ganze Boden gibt einmal nach, eine Druckwelle läuft durch den Wald, dann klingt er in D-Dur auf."""
    dauer = 4.4
    n = proben(1.4)
    druck = norm(band(braun(n, r), 45, 420, 1)) * verlauf(n, [(0, 0.8), (0.06, 1), (0.35, 0.45), (1.4, 0)]) ** 1.5 + norm(band(rauschen(n, r), 300, 1600, 1)) * abfall(n, 0.7, 0.002) * 0.6
    schlaege = [(0, trommel(r, 36.7, 1.6), 0.45), (0, trommel(r, 73.4, 1.4), 0.8), (0, trommel(r, 146.8, 0.9), 0.65), (0, pock(r, 170, 0.45, 1.0, 0.9), 1.0),
        (0, tief(stein(r, 3.0, 0.6, 0.8), 3400), 0.75), (0, druck, 0.55), (0.03, schmatz(r, 0.2, 420, 160, 260), 0.3), (0.3, klumpen(r, 2.0, 22, (80, 280), 1.3), 0.4)]
    klang = [(0.0, 146.83, 0.8), (0.03, 220.0, 0.6), (0.06, 293.66, 0.65), (0.10, 369.99, 0.6), (0.15, 440.0, 0.45), (0.21, 587.33, 0.3)]
    x = mische(dauer, *schlaege, *[(t, erdglocke(r, f, dauer - t, 6.0, 0.5), s * 1.05) for t, f, s in klang])
    return tief(glanz(satt(draussen(x, r, 0.35, 1.6, 1700), 2.0), 350, 7), 5000, 1)[:proben(dauer)] * verlauf(proben(dauer), [(0, 1), (3.0, 1), (dauer, 0)])


def bau_grollen(r, v):
    """Die Erde unter der Musik: erst rieselt nur Staub, dann atmet sie tief und immer schneller, Wurzeln spannen sich, das Moor kocht hoch.
    Vor dem Schlussstein hält alles die Luft an, danach setzt es sich."""
    dauer = 15.2
    n = proben(dauer)
    # Atem: vor der Stille wird er schneller und größer, danach läuft er aus
    phase = np.cumsum(verlauf(n, [(0, 0.35), (3.3, 0.45), (9.4, 1.3), (10, 0.5), (dauer, 0.25)])) / RATE
    atem = 0.6 + 0.4 * np.sin(2 * np.pi * phase - 1.3)
    wuchs = verlauf(n, [(0, 0.02), (0.9, 0.08), (1.6, 0.5), (3.3, 0.5), (7.5, 0.8), (9.3, 1.0), (SCHLUSS, 0.9), (10.8, 0.6), (13, 0.22), (dauer, 0)])
    erde = norm(tief(braun(n, r), 95)) * 0.5 + norm(band(braun(n, r), 110, 480, 1)) + norm(band(rauschen(n, r), 350, 1100, 1)) * 0.25 * (0.4 + np.abs(wandern(n, 14, r)))
    x = erde * atem * wuchs
    # Wurzeln: jede spannt sich stärker, die letzte bis kurz vor dem Reißen
    for t, d, a, b, s, st in ((0.7, 0.9, 8, 14, 1.1, 0.10), (2.2, 1.0, 22, 9, 0.85, 0.22), (3.9, 1.2, 10, 30, 1.25, 0.24), (5.8, 1.2, 12, 38, 1.3, 0.30), (7.7, 1.6, 14, 62, 1.6, 0.42), (10.9, 1.1, 20, 6, 0.8, 0.18), (12.5, 1.0, 11, 5, 0.85, 0.08)):
        x += mische(dauer, (t, raender(knarz(r, d, [(0, a), (d, b)], s), 0.1, 0.2), st))
    moor = np.zeros(n)
    kette(moor, r, 1.7, 9.3, [(0, 170), (0.4, 260), (1, 620)], [(0, 2), (0.35, 5), (1, 16)], 0.3, 0.3, 0.7, 1.5)
    kette(moor, r, 10.4, 14.4, [(0, 420), (1, 150)], [(0, 11), (1, 1.5)], 0.22, 0.3, 0.7, 1.6)
    x += moor * np.maximum(wuchs, 0.35)
    # Staub und Krümel: rieseln vor dem Ruck, und noch einmal, wenn alles sitzt
    for ab, bis, zahl, st in ((0.1, 2.4, 110, 0.13), (10.3, 13.6, 90, 0.08)):
        for t in ab + (bis - ab) * r.beta(1.3, 2.0, zahl):
            korn(x, r, t, np.exp(r.uniform(np.log(700), np.log(2400))), r.uniform(0.008, 0.025), st * r.uniform(0.3, 1.0) * min(1, 0.3 + t - ab))
    x += mische(dauer, (10.25, klumpen(r, 2.6, 16, (90, 260), 1.6), 0.25))
    x *= verlauf(n, [(0, 1), (STILLE - 0.05, 1), (STILLE, 0.3), (STILLE + 0.04, 0.02), (STILLE + 0.1, 0), (SCHLUSS, 0), (SCHLUSS + 0.03, 1), (dauer, 1)])
    blase(x, r, STILLE + 0.3, 540, 0.02, 0.6, 1.8)  # ein einzelner Tropfen in der Stille
    return glanz(satt(x, 1.3), 300, 3)


def _freudenruf(r, sekunden, grund):
    """Eine Stimme aus der Menge: offener Laut ohne Wort, der hochspringt und wieder absinkt."""
    n = proben(sekunden)
    f0 = grund * verlauf(n, [(0, 0.85), (sekunden * 0.25, 1.3), (sekunden * 0.55, 1.22), (sekunden, 0.9)]) * np.exp(0.03 * wandern(n, 7, r))
    quelle = tief(2 * (np.cumsum(f0) / RATE % 1.0) - 1, 1100, 1) + rauschen(n, r) * 0.05
    mund = ((560, 920, 2450), (700, 1150, 2500), (480, 1500, 2400))[r.integers(3)]
    x = sum(band(quelle, f * 0.9, f * 1.1, 1) * s for f, s in zip(mund, (1.0, 0.7, 0.2)))
    return norm(x * np.sin(np.pi * np.linspace(0, 1, n) ** 0.6) ** 1.2)


def bau_jubel(r, v):
    """Das Dorf unten jubelt: Stimmen springen hoch und verlaufen sich, Hände klatschen, Holz klappert, kleine Glocken. Alles fern und warm."""
    dauer = 3.3
    n = proben(dauer)
    bogen = verlauf(n, [(0, 0.35), (0.45, 1), (1.5, 0.85), (dauer, 0)])
    stimmen = sum(norm(murmeln(r, dauer, f, 2400)) for f in (125, 160, 205, 250, 310)) * 0.35
    for t in np.sort(r.beta(1.0, 2.0, 34)) * 2.3:
        ruf = _freudenruf(r, r.uniform(0.5, 1.0), r.choice([130, 165, 210, 260, 320]) * r.uniform(0.9, 1.1))
        stimmen += mische(dauer, (t, ruf, r.uniform(0.4, 1.0) * (1 - 0.3 * t)))
    klatschen, klappern = np.zeros(n), np.zeros(n)
    for _ in range(11):  # jeder klatscht in seinem eigenen Tempo
        t, takt, hand = r.uniform(0.05, 0.6), r.uniform(0.19, 0.27), r.uniform(650, 1300)
        while t < dauer - 0.1:
            klatschen += mische(dauer, (t, norm(band(rauschen(2600, r), hand, hand * 2, 1) * abfall(2600, 0.05, 0.001)), r.uniform(0.5, 1.0)))
            t += takt * r.uniform(0.93, 1.07)
    for ab, f in ((0.35, 420), (0.55, 560), (0.8, 350)):
        for k in range(int(r.integers(6, 9))):
            klappern += mische(dauer, (ab + 0.21 * k + r.normal(0, 0.012), holz(r, f * r.uniform(0.98, 1.02), 0.2, 0.3), r.uniform(0.5, 1.0)))
    glocken = [(t, erdglocke(r, f, dauer - t, 1.6, 0.3), s) for t, f, s in ((0.25, 587.3, 0.8), (0.62, 880, 0.6), (1.0, 740, 0.7), (1.38, 587.3, 0.6), (1.75, 880, 0.45), (2.12, 740, 0.35))]
    x = norm(stimmen) + norm(klatschen) * 0.7 + norm(klappern) * 0.4 + norm(mische(dauer, *glocken)) * 0.35
    return tief(draussen(satt(x * bogen, 1.5), r, 0.4, 0.8, 2000), 4200, 1)[:n] * verlauf(n, [(0, 1), (2.6, 1), (dauer, 0)])
