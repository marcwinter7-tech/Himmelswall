extends "res://tests/pruefung.gd"

const Skilltree := preload("res://src/daten/skilltree.gd")

func _team(aenderung := {}) -> Team:
	var t := Team.new()
	t.d.merge(aenderung, true)
	return t

func test_preise() -> void:
	var t := _team({"tuerme": [{"art": "schuetzenturm", "platz": 0}], "stock": 2, "muenzen": 1e9})
	gleich(t.preis("schmiede"), 14.0, "Schmiede 1")
	gleich(t.preis("werkstatt"), 12.0, "Werkstatt 1")
	gleich(t.preis("stockwerk"), 160.0, "Stockwerk 3")
	gleich(t.preis("waffe:pistole"), 40.0, "Pistole")
	gleich(t.preis("turm:schuetzenturm"), 55.0, "Schützenturm")
	for i in 5:
		nahe(t.preis("schmiede"), roundf(14.0 * pow(1.17, i)), "Schmiede Stufe %d" % (i + 1))
		nahe(t.preis("werkstatt"), roundf(12.0 * pow(1.18, i)), "Werkstatt Stufe %d" % (i + 1))
		gleich(t.kaufen("schmiede"), "", "Schmiede kaufen")
		gleich(t.kaufen("werkstatt"), "", "Werkstatt kaufen")
	nahe(t.schaden("jagdbogen"), 12.0 * pow(1.1, 5), "Schaden nach 5 Stufen")
	gleich(_team().preis("stockwerk"), 100.0, "Stockwerk 2")
	gleich(_team({"stock": 3}).preis("stockwerk"), 240.0, "Stockwerk 4")

func test_kauf_zieht_geld_ab() -> void:
	var t := _team({"muenzen": 20.0})
	gleich(t.kaufen("schmiede"), "", "Kauf klappt")
	nahe(t.d.muenzen, 6.0, "Rest")
	gleich(t.d.schmiede, 1, "Stufe")
	gleich(t.d.statistik.kaeufe, 1, "gezählt")
	gleich(t.kaufen("schmiede"), "Zu wenig Münzen.", "zweiter Kauf")
	nahe(t.d.muenzen, 6.0, "nichts abgezogen")

func test_genau_genug_geld() -> void:
	var t := _team({"muenzen": 14.0 - 0.0005}) # Rechenrest darf niemanden aufhalten
	gleich(t.kaufen("schmiede"), "", "Kauf mit Rechenrest")
	ist(t.d.muenzen >= 0.0, "Münzen nie unter null, sind %s" % t.d.muenzen)

func test_sperrgruende() -> void:
	var arm := _team()
	gleich(arm.sperre("schmiede"), "Zu wenig Münzen.", "arm")
	gleich(arm.sperre("werkstatt"), "Erst einen Turm bauen.", "ohne Turm")
	gleich(arm.sperre("waffe:pistole"), "Ab Stockwerk 2.", "Pistole unten")
	gleich(arm.sperre("turm:schuetzenturm"), "Ab Stockwerk 2.", "Turm unten")
	gleich(arm.sperre("waffe:jagdbogen"), "Gehört euch schon.", "Bogen")
	gleich(arm.sperre("waffe:jagdgewehr"), "Kommt später.", "unbekannte Waffe")
	gleich(arm.sperre("turm:ballonturm"), "Kommt später.", "unbekannter Turm")
	gleich(arm.sperre("stockwerk"), "Erst den Anführer besiegen.", "Stockwerk")
	for unsinn: String in ["", ":", "waffe", "waffe:", "turm", "skill", "skill:", "quatsch:1", "stockwerk2"]:
		ist(arm.sperre(unsinn) != "", "Unsinn „%s“ ist gesperrt" % unsinn)
	var reich := _team({"muenzen": 1e6, "stock": 2, "tuerme": [{"art": "schuetzenturm", "platz": 0}], "waffen": ["jagdbogen", "pistole"]})
	gleich(reich.sperre("waffe:pistole"), "Gehört euch schon.", "Pistole doppelt")
	gleich(reich.sperre("turm:schuetzenturm"), "Alle Turmplätze sind besetzt.", "Turmplatz")
	reich.d.abschnitt_fertig = true
	gleich(reich.sperre("stockwerk"), "Hier geht es bald weiter.", "Abschnitt fertig")

func test_stockwerk() -> void:
	var t := _team({"muenzen": 1000.0, "anfuehrer": [1], "welle": 2, "folge": 1})
	gleich(t.kaufen("stockwerk"), "", "Stockwerk 2")
	gleich([t.d.stock, t.d.kampf_stock, t.d.welle, t.d.folge], [2, 2, 0, 0], "neues Stockwerk beginnt vorn")
	nahe(t.mauer_max(), 150.0, "Mauerkraft Stockwerk 2")
	t.d.anfuehrer = [1.0, 2.0] # so kommt es aus einer Datei
	gleich(t.kaufen("stockwerk"), "", "Stockwerk 3")
	nahe(t.mauer_max(), 225.0, "Mauerkraft Stockwerk 3")
	t.d.anfuehrer.append(3)
	gleich(t.kaufen("stockwerk"), "", "Stockwerk 4")
	gleich([t.d.stock, t.d.abschnitt_fertig], [3, true], "danach Schlussbild, Stockwerk bleibt 3")
	nahe(t.d.muenzen, 500.0, "100 + 160 + 240 bezahlt")

func test_skill_reihenfolge() -> void:
	var t := _team({"punkte": 40, "stock": 2})
	ist(t.sperre("skill:zittern_verboten").contains("Zwei Finger"), "Reihe 2 braucht Reihe 1")
	gleich(t.sperre("skill:groessere_trommel"), "Dafür braucht ihr zuerst: Pistole.", "ohne Pistole")
	gleich(t.kaufen("skill:zwei_finger"), "", "Zwei Finger")
	gleich(t.sperre("skill:zwei_finger"), "Schon voll ausgebaut.", "Zwei Finger doppelt")
	gleich(t.kaufen("skill:zittern_verboten"), "", "Zittern verboten")
	gleich(t.kaufen("skill:splitterpfeil"), "", "Splitterpfeil")
	gleich(t.punkte_frei(), 34, "1 + 2 + 3 Punkte weg")
	for i in 3:
		gleich(t.kaufen("skill:schnelle_finger"), "", "Schnelle Finger %d" % (i + 1))
	gleich(t.sperre("skill:schnelle_finger"), "Schon voll ausgebaut.", "drei Stufen")
	ist(t.sperre("skill:gibt_es_nicht") != "", "unbekannter Skill")
	for s: Dictionary in Skilltree.skills().values():
		if not s.aktiv:
			ist(t.sperre("skill:" + s.id).begins_with("Schläft"), "%s schläft" % s.id)
	var arm := _team({"punkte": 0})
	gleich(arm.sperre("skill:schnelle_finger"), "Kostet 1 Punkte, ihr habt 0.", "ohne Punkte")

func test_neu_verteilen() -> void:
	var t := _team({"punkte": 3})
	ist(not t.neu_verteilen(), "ohne Skills gibt es nichts zu verteilen")
	t.kaufen("skill:schnelle_finger")
	ist(t.neu_verteilen(), "erstes Mal")
	gleich(t.punkte_frei(), 3, "alle Punkte zurück")
	t.kaufen("skill:schnelle_finger")
	ist(not t.neu_verteilen(), "nur einmal je Stockwerk")
	t.d.stock = 2
	ist(t.neu_verteilen(), "im nächsten Stockwerk wieder")
