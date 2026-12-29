extends RefCounted
## Alle Balancing-Werte des Spiels an einer Stelle. Hier steht keine Spiellogik.
## Startwerte aus docs/SPIELPLAN.md, Kapitel 9. Nach Änderungen: tests/balancing.gd laufen lassen.

# --- Ablauf ---
const VORLAUF := 3.0 ## Sekunden vom Läuten der Glocke bis zur Welle. Davor ist Ruhe ohne Zeitlimit.
const ABSTAND := 3.0 ## Sekunden zwischen zwei Brocken
const DURCHBRUCH_DAUER := 9.0
const BAU_DAUER := 13.4 ## so lange dauert der Film vom Hochbau, auch wenn ihn jemand für sich überspringt
const LETZTES_STOCKWERK := 3 ## so weit reicht dieser Abschnitt, der Kauf danach löst das Schlussbild aus

# --- Feld (Meter). x läuft an der Mauer entlang, z von der Mauer (0) hinaus ins Feld (negativ) ---
const LAUFWEG := 140.0
const FELD_BREITE := 27.0 ## halbe Breite, auf der Brocken starten
const ZIEL_BREITE := 17.0 ## halbe Breite, auf der sie an der Mauer ankommen
const MAUER_HOEHE := {1: 17.0, 2: 23.0, 3: 29.0, 4: 35.0}
const MAUER_TIEFE := 12.0

# --- Stockwerke ---
const WACHSTUM_LEBEN := 1.77
const WACHSTUM_MUENZEN := 1.5
const WACHSTUM_SCHADEN := 1.5
const STOCKWERK_PREIS := {2: 100.0, 3: 160.0, 4: 240.0}
const MAUERKRAFT := 100.0 ## Stockwerk 1, danach mal WACHSTUM_SCHADEN

# --- Brocken. Leben und Münzen gelten für Stockwerk 1 ---
# koerper und schwach: Kugeln [x, y, z, Radius] im Brocken, z zeigt nach vorn (zur Mauer)
const BROCKEN := {
	"laeufer": {"name": "Moosläufer", "leben": 25.0, "muenzen": 5.0, "tempo": 5.0, "schaden": 2.0, "stoss": 1.0, "vor_mauer": 1.6,
		"groesse": 1.25, "koerper": [[0.0, 1.25, 0.0, 1.25]], "schwach": [0.0, 2.44, -0.12, 0.65]},
	"panzerling": {"name": "Panzerling", "leben": 64.0, "muenzen": 13.4, "tempo": 3.2, "schaden": 4.0, "stoss": 0.5, "vor_mauer": 2.4,
		"front": 0.5, "koerper": [[0.0, 1.5, 0.2, 1.7], [0.0, 1.4, -1.2, 1.3]], "schwach": [0.0, 2.75, -1.75, 0.8]},
	"werfer": {"name": "Werfer", "leben": 51.0, "muenzen": 9.8, "tempo": 4.0, "schaden": 0.0, "stoss": 0.7, "vor_mauer": 60.0,
		"wurf": 8.0, "wurf_takt": 4.0, "koerper": [[0.0, 2.0, 0.0, 1.5], [0.0, 3.7, 0.1, 1.0]], "schwach": [0.0, 2.7, 1.25, 0.65]},
	"anfuehrer1": {"name": "Moosbuckel", "leben": 170.0, "muenzen": 52.0, "tempo": 2.6, "schaden": 6.0, "stoss": 0.0, "vor_mauer": 4.2, "anfuehrer": true,
		"koerper": [[0.0, 3.2, 0.0, 3.1], [0.0, 5.0, 0.6, 1.8]], "schwach": [0.0, 6.7, -0.5, 1.15]},
	"anfuehrer2": {"name": "Brummfels", "leben": 340.0, "muenzen": 85.0, "tempo": 2.6, "schaden": 6.0, "stoss": 0.0, "vor_mauer": 5.0, "anfuehrer": true,
		"koerper": [[0.0, 4.2, 0.0, 3.5], [0.0, 6.9, 0.8, 2.0], [-3.6, 3.6, 0.8, 1.7], [3.6, 3.6, 0.8, 1.7]], "schwach": [0.0, 5.0, 3.3, 1.2]},
	"anfuehrer3": {"name": "Hügelkönig", "leben": 675.0, "muenzen": 145.0, "tempo": 2.6, "schaden": 6.0, "stoss": 0.0, "vor_mauer": 6.0, "anfuehrer": true,
		# Trägt vorn eine Felsplatte wie der Panzerling, sie bricht bei halbem Leben. Wirft unterwegs wie ein Werfer.
		"front": 0.5, "front_bis": 0.5, "wurf": 8.0, "wurf_takt": 7.0,
		"koerper": [[0.0, 5.0, 0.0, 4.4], [0.0, 9.0, 0.6, 2.6], [-4.8, 5.0, 0.8, 2.1], [4.8, 5.0, 0.8, 2.1]], "schwach": [0.0, 11.9, -0.4, 1.5]},
}
## Die Anführer stehen in Kapitel 9.3 schon mit fertigen Werten je Stockwerk, sie wachsen deshalb nicht noch einmal
const ANFUEHRER := {1: "anfuehrer1", 2: "anfuehrer2", 3: "anfuehrer3"}

# --- Wellen: L Läufer, P Panzerling, W Werfer, A Anführer ---
const WELLEN := {
	1: ["LLLLLL", "LLLLLLL", "LLLLA"],
	2: ["LLLLLL", "LLPLL", "LLPLLL", "LLLLA"],
	3: ["LLLLLL", "LLPLL", "LWLLW", "LPLWL", "LLLLA"],
}

# --- Zusammenspiel: 1 bis 4 Spieler ---
const TEAM_LEBEN := [1.0, 1.8, 2.6, 3.4]
const TEAM_ANZAHL := [1.0, 1.4, 1.8, 2.2]
const TEAM_MUENZEN := [1.0, 1.1, 1.2, 1.3]

# --- Waffen ---
const WAFFEN := {
	"jagdbogen": {"name": "Jagdbogen", "familie": "boegen", "ab_stock": 1, "preis": 0.0, "schaden": 12.0, "spannen": 1.0, "nachlegen": 0.18,
		"ladung_min": 0.3, "tempo_min": 34.0, "tempo_max": 92.0, "fall": 9.0, "streuung": 0.35, "wackeln": 0.35, "reichweite": 260.0, "dicke": 0.12,
		"kurz": "Spannen, zielen, loslassen. Trifft Schwachstellen auf jede Entfernung."},
	"pistole": {"name": "Pistole", "familie": "kugeln", "ab_stock": 2, "preis": 40.0, "schaden": 7.0, "takt": 1.0 / 3.0, "schuss": 8, "laden": 1.2,
		"tempo_max": 170.0, "fall": 2.0, "streuung": 0.9, "wackeln": 0.0, "reichweite": 130.0, "voll_bis": 45.0, "fern_faktor": 0.3, "fern_ab": 90.0, "dicke": 0.1,
		"kurz": "Schnell, 8 Schuss, stark auf kurze Strecke. Gut gegen Läufer nahe der Mauer."},
}
const SCHWACHSTELLE := 2.0
## Weit weg wird großzügiger getroffen: so viel Radius kommt je Meter Entfernung dazu
const TREFFER_HILFE := 0.0035

# --- Schmiede und Werkstatt ---
const SCHMIEDE_PLUS := 1.10
const SCHMIEDE_PREIS := 14.0
const SCHMIEDE_TEURER := 1.17
const WERKSTATT_PLUS := 1.10
const WERKSTATT_PREIS := 12.0
const WERKSTATT_TEURER := 1.18

# --- Türme ---
const TUERME := {
	"schuetzenturm": {"name": "Schützenturm", "ab_stock": 2, "preis": 55.0, "schaden": 3.7, "takt": 1.0, "treffer": 0.8, "reichweite": 125.0, "pfeil_tempo": 75.0,
		"kurz": "Eine Helferin schießt mit und trifft zuverlässig kleine Brocken."},
}
const TURM_GEGEN_ANFUEHRER := 0.5
const TURM_PLAETZE := {2: 1} ## ab Stockwerk: Zahl der Plätze

# --- Skillpunkte ---
const PUNKTE_ANFUEHRER := 3

# --- Skills: Stärke je Stufe ---
const SKILL := {
	"schnelle_finger": 0.05, "ruhige_hand": 0.12, "volles_magazin": 0.10,
	"dicke_luft": 0.08, "gute_schule": 0.05, "sparfuchs": 0.05, "flinke_maurer": 0.008, # Anteil der Mauerkraft je Sekunde
	"zwei_finger": {"anteil": 0.56, "abstand": 0.45},
	"zittern_verboten": {"tempo": 1.2},
	"splitterpfeil": {"anteil": 0.2, "ziele": 5, "radius": 5.0},
	"groessere_trommel": 12,
	"beidhaendig": {"takt": 0.82},
	"querschlaeger": {"anteil": 0.35, "radius": 9.0},
	"pfeilhagel": {"jeder": 10, "pfeile": 5},
	"brandsatz": {"dauer": 4.0, "schaden": 1.6}, # Schaden je Sekunde, wächst mit der Schmiede
	"wucht": {"meter": 5.0},
}
## Wird ein Brocken an der Schwachstelle besiegt, zerspringt sein Himmelssplitter: kleine Explosion.
## Damit hat der Zerstörer-Ast von Anfang an etwas zu verbessern (docs/ENTSCHEIDUNGEN.md).
const SPLITTERKNALL := {"schaden": 6.0, "radius": 4.0}

# --- Durchbruch und Dorfstimmung ---
const STIMMUNG_VERLUST := 0.10
const STIMMUNG_MINIMUM := 0.70
const STIMMUNG_ERHOLUNG := 0.05

# --- Spieler ---
const TEMPO_LAUFEN := 5.6
const TEMPO_RENNEN := 8.6
const SPRUNG := 5.2
const TREFFER_BIS_BENOMMEN := 3
const TREFFER_FENSTER := 14.0 ## so lange zählt ein Treffer mit
const BENOMMEN := 4.0
const AUFHELFEN := 1.0
const AUFHELFEN_WEITE := 3.0
const WURF_FLUG := 2.6 ## Sekunden, die ein geworfenes Stück fliegt
const WURF_RADIUS := 2.0
const ABSTIMMUNG := 30.0
