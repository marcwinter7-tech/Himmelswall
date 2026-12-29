extends "res://tests/pruefung.gd"
## Abstimmung, Benommenheit, Treffer und Käufe in der Partie

const Brocken := preload("res://src/logik/brocken.gd")
const REICH := {"muenzen": 500.0, "anfuehrer": [1]}

func test_abstimmung_mehrheit() -> void:
	for n in range(1, 5):
		var p := partie(n, REICH.duplicate(true))
		p.kaufen(1, "stockwerk")
		var noetig: int = [1, 2, 2, 3][n - 1]
		for i in range(2, noetig + 1):
			gleich(p.team.d.stock, 1, "zu %d noch nicht nach %d Stimmen" % [n, i - 1])
			p.stimme(i, true)
		gleich([p.team.d.stock, p.phase], [2, "bau"], "zu %d reichen %d Stimmen" % [n, noetig])
		gleich(p.abstimmung, {}, "Abstimmung vorbei")
		nahe(p.team.d.muenzen, 400.0, "einmal bezahlt")
		mitschrift.clear()

func test_abstimmung_zurueck_und_ablauf() -> void:
	var p := partie(4, REICH.duplicate(true))
	p.kaufen(2, "stockwerk")
	p.stimme(3, false)
	ist(not p.abstimmung.is_empty(), "ein Nein von anderen beendet nichts")
	p.stimme(2, true)
	p.stimme(2, true)
	gleich(p.abstimmung.ja, [2], "niemand zählt doppelt")
	p.stimme(9, true)
	gleich(p.abstimmung.ja, [2], "Unbekannte zählen nicht")
	p.stimme(2, false)
	gleich(p.abstimmung, {}, "wer gefragt hat, kann zurückziehen")
	p.kaufen(2, "stockwerk")
	p.kaufen(3, "stockwerk")
	gleich(p.abstimmung.ja, [2, 3], "selbst kaufen wollen zählt als Ja")
	laufen(p, 31.0)
	gleich(p.abstimmung, {}, "läuft nach 30 Sekunden ab")
	gleich(p.team.d.stock, 1, "nichts gebaut")

func test_abstimmung_wer_geht() -> void:
	var p := partie(3, REICH.duplicate(true))
	p.kaufen(3, "stockwerk")
	p.verlassen(3)
	gleich(p.abstimmung, {}, "Fragender weg, Frage weg")
	gleich(p.team.d.stock, 1, "nichts gebaut")
	p = partie(4, REICH.duplicate(true))
	p.kaufen(1, "stockwerk")
	p.stimme(2, true)
	p.verlassen(4)
	gleich(p.team.d.stock, 2, "zu dritt reichen zwei Stimmen, auch wenn der Vierte erst jetzt geht")

func test_abstimmung_ueber_die_welle() -> void:
	var p := partie(2, REICH.duplicate(true))
	p.kaufen(1, "stockwerk")
	naechste_welle(p, 2)
	p.stimme(2, true)
	gleich(p.team.d.stock, 1, "nicht mitten in der Welle")
	p.kaufen(1, "stockwerk")
	ist(ereignisse("geht_nicht").back()[1].contains("zwischen zwei Wellen"), "Kauf in der Welle wird erklärt")
	p.kommen.clear()
	p.brocken.clear()
	p.schritt(0.05)
	gleich([p.team.d.stock, p.phase], [2, "bau"], "gleich nach der Welle wird gebaut")
	ist(bis(p, "pause", Werte.BAU_DAUER + 0.2), "Bau fertig")
	nahe(p.mauer, 150.0, "neue Mauerkraft")

func test_abstimmung_und_glocke() -> void:
	# Offene Frage, jemand läutet, die Mehrheit kommt erst im Vorlauf: Die Welle kommt trotzdem, gebaut wird danach
	var p := partie(3, REICH.duplicate(true))
	p.kaufen(1, "stockwerk")
	p.glocke(3)
	ist(not p.abstimmung.is_empty(), "Läuten beendet die Frage nicht")
	p.stimme(2, true)
	gleich([p.phase, p.team.d.stock], ["vorlauf", 1], "im Vorlauf wird nicht mehr gebaut")
	p.kaufen(3, "stockwerk")
	ist(ereignisse("geht_nicht").back()[1].contains("schon geläutet"), "und das wird erklärt")
	ist(bis(p, "welle", 3.2), "die Welle kommt")
	p.kommen.clear()
	brocken(p, "laeufer") # tut nichts, hält aber die Welle am Laufen
	laufen(p, 60.0)
	gleich([p.phase, p.abstimmung.get("ja")], ["welle", [1, 2]], "beschlossen bleibt beschlossen, auch nach mehr als 30 Sekunden")
	p.kommen.clear()
	p.brocken.clear()
	p.schritt(0.05)
	gleich([p.team.d.stock, p.phase], [2, "bau"], "gleich nach der Welle wird gebaut")
	# Ohne Mehrheit läuft die Frage auch in der Welle ab
	p = partie(3, REICH.duplicate(true))
	p.kaufen(1, "stockwerk")
	p.glocke(1)
	laufen(p, 30.5)
	gleich(p.abstimmung, {}, "ohne Mehrheit ist nach 30 Sekunden Schluss")
	# Wer gefragt hat, kann auch Beschlossenes noch zurückziehen
	p = partie(3, REICH.duplicate(true))
	p.kaufen(1, "stockwerk")
	naechste_welle(p, 2)
	p.stimme(2, true)
	p.stimme(1, false)
	gleich(p.abstimmung, {}, "zurückgezogen")

func test_benommen() -> void:
	var p := partie(2)
	leere_welle(p)
	brocken(p, "laeufer", -100.0)
	p.spieler[1].ort = Vector3(0, 0, 2)
	p.spieler[2].ort = Vector3(2.2, 0, 2)
	for i in 3:
		p._wuerfe.append([0.01, Vector3(0, 0, 2), 0.0])
		laufen(p, 1.0)
	gleich(ereignisse("getroffen"), [[1, 1], [1, 2]], "zwei Treffer zählen")
	gleich(ereignisse("benommen"), [[1, Werte.BENOMMEN]], "der dritte macht benommen")
	nahe(p.spieler[1].benommen, 3.05, "Zeit läuft", 0.11)
	p.aufhelfen(1, 1)
	ist(p.spieler[1].benommen > 0.0, "sich selbst aufhelfen geht nicht")
	p.spieler[2].ort = Vector3(20, 0, 2)
	p.aufhelfen(2, 1)
	ist(p.spieler[1].benommen > 0.0, "nicht von weitem")
	p.spieler[2].ort = Vector3(2, 0, 2)
	p.aufhelfen(2, 1)
	gleich(p.spieler[1].benommen, 0.0, "aufgeholfen")
	gleich(ereignisse("aufgeholfen"), [[2, 1]], "gemeldet")
	p.aufhelfen(2, 7)
	p.aufhelfen(7, 1)
	gleich(ereignisse("aufgeholfen").size(), 1, "Unbekannte stören nicht")

func test_benommen_verjaehrt() -> void:
	var p := partie()
	leere_welle(p)
	brocken(p, "laeufer", -139.0).leben = 1e9
	for i in 4:
		p._wuerfe.append([0.01, p.spieler[1].ort, 0.0])
		laufen(p, 8.0)
	gleich(ereignisse("benommen").size(), 0, "alte Treffer verjähren nach %d s" % int(Werte.TREFFER_FENSTER))

func test_treffer() -> void:
	var p := partie()
	leere_welle(p)
	var b := brocken(p, "panzerling")
	for x: Array in [[true, false, 24.0, "schwach"], [false, false, 12.0, "treffer"], [false, true, 6.0, "front"]]:
		var vorher: float = b.leben
		p.treffer(1, b.id, "jagdbogen", 1.0, x[0], x[1], 40.0, b.mitte())
		nahe(vorher - b.leben, x[2], x[3], 0.01)
		gleich(ereignisse("schaden").back()[2], x[3], "Art gemeldet")
	p.treffer(1, b.id, "pistole", 1.0, false, false, 40.0, b.mitte())
	p.treffer(1, 999, "jagdbogen", 1.0, false, false, 40.0, b.mitte())
	gleich(ereignisse("schaden").size(), 3, "Waffe nicht im Besitz und unbekannter Brocken: nichts")
	p.team.d.waffen.append("pistole")
	nahe(p.treffer_schaden(b, "pistole", 1.0, false, false, 45.0), 7.0, "Pistole bis 45 m voll")
	nahe(p.treffer_schaden(b, "pistole", 1.0, false, false, 90.0), 2.1, "Pistole weit weg schwach")

func test_splitterknall_und_front_bricht() -> void:
	var p := partie()
	leere_welle(p)
	var b := brocken(p, "laeufer", -40.0)
	var neben := brocken(p, "laeufer", -40.0, 2.5)
	b.leben = 5.0
	p.treffer(1, b.id, "jagdbogen", 1.0, true, false, 40.0, b.schwachpunkt())
	gleich(ereignisse("besiegt").size(), 1, "besiegt")
	nahe(100000.0 - neben.leben, 6.0, "Splitterknall trifft den Nachbarn", 0.01)
	var a := brocken(p, "anfuehrer3", -60.0)
	p._verletzen(a, 50001.0, 1, "treffer")
	ist(a.front_weg, "Panzer bricht bei halbem Leben")
	gleich(ereignisse("panzer_bricht").size(), 1, "einmal gemeldet")
	nahe(p.treffer_schaden(a, "jagdbogen", 1.0, false, true, 40.0), 12.0, "danach zählt vorn voll")

func test_turm() -> void:
	var p := partie(4, {"stock": 2, "kampf_stock": 2, "tuerme": [{"art": "schuetzenturm", "platz": 0}]})
	leere_welle(p)
	brocken(p, "anfuehrer2", -80.0)
	laufen(p, 6.0)
	var s := ereignisse("schaden").filter(func(w: Array) -> bool: return w[2] == "turm")
	ist(not s.is_empty(), "Turm trifft")
	nahe(s[0][1], 3.7 * 3.4 * 0.5, "zu viert stärker, gegen Anführer halb", 0.01)

func test_beschluss_bleibt_wenn_der_fragende_geht() -> void:
	var p := partie(4, REICH.duplicate(true))
	p.kaufen(1, "stockwerk")
	leere_welle(p)
	p.stimme(2, true)
	p.stimme(3, true)
	ist(not p.abstimmung.is_empty(), "in der Welle wartet der Beschluss")
	p.verlassen(1)
	gleich([p.abstimmung.get("von"), p.abstimmung.get("ja")], [2, [2, 3]], "der Nächste übernimmt ihn")
	var q := partie(3, REICH.duplicate(true))
	q.kaufen(1, "stockwerk")
	q.verlassen(1)
	gleich(q.abstimmung, {}, "eine offene Frage verfällt")

func test_mitspieler_wissen_was_schlaegt() -> void:
	# Ohne den Schaden sähe man bei Mitspielern keinen Schlag auf die Mauer
	var p := partie(1)
	leere_welle(p)
	var b := brocken(p, "laeufer", -5.0)
	b.schaden = 2.5
	var c := Brocken.new()
	c.aus_liste(b.als_liste())
	nahe(c.schaden, 2.5, "der Schaden kommt beim Mitspieler an")

func test_langes_ganzes_spiel() -> void:
	# Ein Modell-Schütze spielt den ganzen Abschnitt durch: nichts hängt, alles geht auf
	var Modell: GDScript = load("res://tests/schuetze_modell.gd")
	var p := partie(1)
	var m: RefCounted = Modell.new(1, 0.7, 0.3, ["zwei_finger", "schnelle_finger", "splitterpfeil", "adleraugen"])
	var denken := 0.0
	while p.zeit < 2400.0 and not p.team.d.abschnitt_fertig:
		p.schritt(0.05)
		m.schritt(p, 0.05)
		denken -= 0.05
		if p.phase == "pause" and denken <= 0.0:
			denken = 1.0
			var k: String = m.einkaufen(p)
			if k != "":
				p.kaufen(1, k)
			else:
				p.glocke(1)
	ist(p.team.d.abschnitt_fertig, "Abschnitt geschafft")
	gleich(p.team.d.punkte, 9, "9 Skillpunkte")
	ist(p.team.punkte_frei() >= 0, "nie mehr Punkte ausgegeben als da")
	ist(p.team.d.muenzen >= 0.0, "nie Schulden")
	ist(naechste_welle(p), "danach geht es weiter")
