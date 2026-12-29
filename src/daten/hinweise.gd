extends RefCounted
## Kurze Hinweise im richtigen Moment (docs/SPIELPLAN.md, Kapitel 9.1). Hier stehen nur die Texte, wann sie kommen, weiß anzeige/hinweisgeber.gd.
## {schiessen} wird zur passenden Taste. "vor": wichtiger als alles, was weiter unten steht. dauer: so lange höchstens, 0 = bis es getan ist.

const LISTE := [
	{"id": "ausweichen", "symbol": "brocken", "dauer": 9.0, "text": "Autsch! Fliegt ein Stück auf dich zu, lauf zur Seite. Nach drei Treffern bist du benommen."},
	{"id": "aufhelfen", "symbol": "benommen", "dauer": 8.0, "text": "Da ist jemand benommen. Geh hin und halte {benutzen} zum Aufhelfen."},
	{"id": "durchbruch", "symbol": "dorf", "dauer": 10.0, "text": "Halb so wild: Alles Gekaufte bleibt. Das Dorf ist nur kurz verstimmt und zahlt etwas weniger."},
	{"id": "spannen", "symbol": "bogen", "dauer": 0.0, "text": "Halte {schiessen} zum Spannen und lass los zum Schießen."},
	{"id": "laeuten", "symbol": "glocke", "dauer": 0.0, "text": "Lass dir Zeit. Die nächste Welle kommt erst, wenn jemand läutet: mit {glocke} oder an der Glocke."},
	{"id": "mauer", "symbol": "mauerkraft", "dauer": 8.0, "text": "Sie stehen an der Mauer! Jeder Schlag kostet Mauerkraft. Beug dich vor und schieß nach unten."},
	{"id": "werfer", "symbol": "brocken", "dauer": 11.0, "text": "Werfer bleiben weit hinten und bewerfen euch. Hol sie zuerst!"},
	{"id": "panzerling", "symbol": "brocken", "dauer": 11.0, "text": "Panzerling! Vorn prallt die Hälfte ab. Sein Rücken glüht, triff ihn dort."},
	{"id": "schwachstelle", "symbol": "schwachstelle", "dauer": 12.0, "text": "Siehst du das Glühen? Das ist die Schwachstelle: doppelter Schaden!"},
	{"id": "zielen", "symbol": "schuetze", "dauer": 9.0, "text": "Halte {zielen}, dann siehst du näher heran und triffst genauer."},
	{"id": "nachladen", "symbol": "kugeln", "dauer": 7.0, "text": "Fast leer. {nachladen} lädt nach."},
	{"id": "wechseln", "symbol": "pistole", "dauer": 10.0, "text": "Mit {waffe1} und {waffe2} oder dem Mausrad wechselst du die Waffe."},
	{"id": "stand", "symbol": "amboss", "dauer": 0.0, "text": "Genug Münzen für die Schmiede! Geh zum Stand hinter dir und drück {benutzen}."},
	{"id": "skillpunkte", "symbol": "skillpunkt", "dauer": 0.0, "text": "Eure ersten Skillpunkte! Am Stand wartet der Skilltree."},
	{"id": "stockwerk", "symbol": "mauer", "dauer": 0.0, "text": "Der Anführer ist weg, jetzt dürft ihr höher bauen: am Stand unter Mauer."},
	{"id": "pistole", "symbol": "pistole", "dauer": 12.0, "text": "Neu am Stand: die Pistole. Schnell und stark auf kurze Strecke."},
	{"id": "turm", "symbol": "turm", "dauer": 12.0, "text": "Hilfe gefällig? Am Stand könnt ihr einen Schützenturm bauen, der mitschießt."},
]
