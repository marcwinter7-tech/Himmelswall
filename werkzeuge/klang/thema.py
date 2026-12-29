"""Das Hauptthema von Himmelswall und seine Harmonien.

Idee: Der Bass steigt über acht Takte eine ganze Oktave Stufe für Stufe hinauf, so wie die Mauer wächst.
Darüber ruft die Melodie immer mit derselben Geste (Ton, Quarte darunter, Ton, Schritt nach oben) und fällt als Antwort zurück.
Tonart: D-Dorisch. Ein Takt hat vier Schläge bei Tempo 72, in den schnellen Stücken (144) dauert er zwei Takte."""

# Akkord: (Basston, fünf Töne für Laute und Fläche)
AKKORD = {
    "Dm": (38, (50, 57, 62, 65, 69)), "C/E": (40, (52, 55, 60, 64, 67)), "F": (41, (53, 57, 60, 65, 69)), "G": (43, (50, 55, 59, 62, 67)),
    "Am": (45, (52, 57, 60, 64, 69)), "G/H": (47, (50, 55, 59, 62, 67)), "C": (48, (52, 55, 60, 64, 67)), "Dm+": (50, (50, 57, 62, 65, 69)),
    "B": (46, (53, 58, 62, 65, 70)), "Gm": (43, (50, 55, 58, 62, 67)), "Es": (39, (51, 55, 58, 63, 67)), "A": (45, (52, 57, 61, 64, 69)),
    "Asus": (45, (52, 57, 62, 64, 69)), "D": (38, (50, 57, 62, 66, 69)), "Dm9": (38, (50, 57, 60, 64, 69)), "Ct": (36, (52, 55, 60, 64, 67)),
}

TEIL_A = ["Dm", "C/E", "F", "G", "Am", "G/H", "C", "Dm+"]
TEIL_B = ["F", "Ct", "G", "Dm", "B", "F", "C", "A"]
TEIL_DUNKEL = ["B", "Gm", "Es", "Dm", "B", "Gm", "Asus", "A"]


def folge_lesen(text):
    """"d2:1.5 a1:.5 ..." wird zu [(Beginn, Dauer, MIDI)]. h = H, b = B, 1 = eingestrichene Oktave, - = Pause."""
    stufen = {"c": 0, "cis": 1, "d": 2, "es": 3, "e": 4, "f": 5, "fis": 6, "g": 7, "gis": 8, "a": 9, "b": 10, "h": 11}
    aus, t = [], 0.0
    for wort in text.split():
        if wort == "|":
            assert abs(t % 4) < 1e-6, f"Takt geht nicht auf bei {t}: {text}"
            continue
        name, dauer = wort.split(":")
        d = float(dauer)
        if name != "-":
            aus.append((t, d, 60 + 12 * (int(name[-1]) - 1) + stufen[name[:-1]]))
        t += d
    assert abs(t % 4) < 1e-6, text
    return aus


MELODIE_A = folge_lesen("d2:1.5 a1:.5 d2:1 e2:1 | g2:1.5 e2:.5 c2:2 | f2:1.5 c2:.5 f2:1 g2:1 | h2:1.5 g2:.5 d2:2 | "
    "a2:1.5 e2:.5 a2:1 h2:1 | d3:1.5 h2:.5 g2:2 | c3:1 h2:.5 g2:.5 e2:1 f2:1 | d2:3 -:1")
MELODIE_B = folge_lesen("a2:2 c3:1 a2:1 | g2:3 e2:1 | d2:1 g2:1 h2:1.5 a2:.5 | a2:2.5 f2:.5 d2:1 | b2:1.5 a2:.5 g2:1 f2:1 | "
    "c2:1 f2:1 a2:2 | g2:1.5 e2:.5 c2:1 e2:1 | d2:1 e2:1 cis2:2")
MELODIE_DUNKEL = folge_lesen("f2:1.5 d2:.5 f2:1 g2:1 | b2:1.5 g2:.5 d2:2 | g2:1.5 es2:.5 g2:1 b2:1 | a2:3 f2:1 | d3:2 c3:1 b2:1 | "
    "g2:1.5 b2:.5 d3:2 | d3:1.5 a2:.5 e2:1 g2:1 | a2:2 g2:1 e2:1")

# Gegenstimme: bewegt sich, wenn die Melodie ruht, und geht ihr entgegen
GEGEN_A = folge_lesen("f1:2 a1:2 | g1:3 a1:1 | a1:2 c2:2 | h1:1 g1:1 h1:1 c2:1 | c2:3 d2:1 | d2:2 h1:1 d2:1 | g1:2 c2:1 a1:1 | g1:1.5 e1:.5 f1:2")
GEGEN_B = folge_lesen("f1:1 a1:1 c2:2 | c2:2 g1:1 c2:1 | h1:2 d2:2 | f1:1 a1:3 | d2:2 b1:2 | a1:2 f1:1 a1:1 | g1:2 e1:1 g1:1 | a1:1 h1:1 a1:2")


def setzen(folge, ab=0.0, dehnung=1.0, versatz=0, staerke=0.8, betonung=0.12):
    """Macht aus einer Folge spielbare Noten. Lange und hohe Töne und die Eins bekommen etwas mehr."""
    hoch_ = max(m for _, _, m in folge)
    tief_ = min(m for _, _, m in folge)
    aus = []
    for b, d, m in folge:
        v = staerke + betonung * ((m - tief_) / max(1, hoch_ - tief_) - 0.4) + (0.05 if b % 4 == 0 else 0.0)
        aus.append(((ab + b) * dehnung, d * dehnung, m + versatz, max(0.05, v)))
    return aus


def nachbar(m):
    """Nächsthöherer Ton der Leiter D-Dorisch."""
    return m + (1 if m % 12 in (4, 11) else 2)


def verzieren(noten, stellen):
    """Kurzer Vorschlag von oben auf ausgewählten Noten (Nummern), wie ihn Dorfflöten spielen."""
    aus = []
    for i, (b, d, m, v) in enumerate(noten):
        if i in stellen and d > 0.4:
            aus.append((b, 0.09, nachbar(m), v * 0.9))
            aus.append((b + 0.09, d - 0.09, m, v))
        else:
            aus.append((b, d, m, v))
    return aus


def ausschnitt(folge, von, bis):
    """Nur die Noten, die zwischen zwei Schlägen beginnen."""
    return [(b, d, m) for b, d, m in folge if von <= b < bis]
