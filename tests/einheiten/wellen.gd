extends "res://tests/pruefung.gd"
## Wellenplan nach Spielplan Kapitel 8 und 9, dazu der Ablauf mit Durchbruch, Rückweg und Stimmung

const Wellenplan := preload("res://src/logik/wellenplan.gd")
const LEBEN := [1.0, 1.8, 2.6, 3.4]
const ANZAHL := [1.0, 1.4, 1.8, 2.2]
const MUENZEN := [1.0, 1.1, 1.2, 1.3]
## Kapitel 9.3: [Leben, Münzen] auf Stockwerk 1 bis 3
const BROCKEN := {
	"laeufer": [[25, 5], [44, 8], [78, 11]], "panzerling": [null, [113, 20], [200, 30]], "werfer": [null, null, [160, 22]],
	"anfuehrer1": [[170, 52]], "anfuehrer2": [null, [340, 85]], "anfuehrer3": [null, null, [675, 145]],
}
## Kapitel 9.4: Läufer, Panzerlinge, Werfer, Anführer
const PLAN := {
	1: [[6, 0, 0, 0], [7, 0, 0, 0], [4, 0, 0, 1]],
	2: [[6, 0, 0, 0], [4, 1, 0, 0], [5, 1, 0, 0], [4, 0, 0, 1]],
	3: [[6, 0, 0, 0], [4, 1, 0, 0], [3, 0, 2, 0], [3, 1, 1, 0], [4, 0, 0, 1]],
}

func _zaehlen(w: Array) -> Array:
	var n := [0, 0, 0, 0]
	for b: Dictionary in w:
		n[3 if b.art.begins_with("anfuehrer") else ["laeufer", "panzerling", "werfer"].find(b.art)] += 1
	return n

func test_plan_allein() -> void:
	for stock: int in PLAN:
		gleich(Werte.WELLEN[stock].size(), PLAN[stock].size(), "Wellen auf Stockwerk %d" % stock)
		for i in PLAN[stock].size():
			var w := Wellenplan.bauen(stock, i, 1)
			gleich(_zaehlen(w), PLAN[stock][i], "Stockwerk %d Welle %d" % [stock, i + 1])
			for b: Dictionary in w:
				var soll: Array = BROCKEN[b.art][stock - 1]
				nahe(b.leben, soll[0], "Leben %s Stockwerk %d" % [b.art, stock], 0.51)
				nahe(b.muenzen, soll[1], "Münzen %s Stockwerk %d" % [b.art, stock], 0.51)

func test_summen_zu_mehreren() -> void:
	var summe := func(w: Array, was: String) -> float: return w.reduce(func(s: float, b: Dictionary) -> float: return s + b[was], 0.0)
	for stock: int in PLAN:
		for i in PLAN[stock].size():
			var eins := Wellenplan.bauen(stock, i, 1)
			for n in 4:
				var wo := "Stockwerk %d Welle %d zu %d" % [stock, i + 1, n + 1]
				var w := Wellenplan.bauen(stock, i, n + 1)
				nahe(summe.call(w, "leben") / summe.call(eins, "leben"), LEBEN[n], "Leben " + wo)
				nahe(summe.call(w, "muenzen") / summe.call(eins, "muenzen"), MUENZEN[n], "Münzen " + wo)
				var z := _zaehlen(w)
				gleich(z[3], PLAN[stock][i][3], "Anführer bleiben einzeln, " + wo)
				for a in 3:
					gleich(z[a], roundi(PLAN[stock][i][a] * ANZAHL[n]), "Anzahl Art %d, %s" % [a, wo])

func test_mitten_in_der_welle_gehen() -> void:
	var p := partie(1, {"welle": 2, "stock": 2, "kampf_stock": 2, "muenzen": 50.0, "schmiede": 3})
	p.aufgeben()
	gleich([p.team.d.welle, p.team.d.statistik.durchbrueche], [2, 0], "in der Ruhe kostet Gehen nichts")
	p.glocke(1)
	p.aufgeben()
	gleich([p.phase, p.team.d.statistik.durchbrueche], ["vorlauf", 0], "im Vorlauf auch nicht")
	ist(bis(p, "welle", 5.0), "Welle läuft")
	laufen(p, 6.0)
	ist(not p.brocken.is_empty(), "Brocken sind da")
	p.aufgeben()
	p.aufgeben()
	gleich([p.team.d.kampf_stock, p.team.d.welle, p.team.d.statistik.durchbrueche], [2, 1, 1], "genau eine Welle zurück, auch bei zweimal Gehen")
	nahe(p.team.d.stimmung, 1.0 - Werte.STIMMUNG_VERLUST, "Stimmung sinkt wie beim Durchbruch")
	gleich([p.team.d.muenzen, p.team.d.schmiede], [50.0, 3], "Gekauftes und Münzen bleiben")
	gleich([p.phase, p.brocken.size(), p.kommen.size(), p.mauer], ["pause", 0, 0, p.team.mauer_max()], "danach Ruhe und heile Mauer")
	p = partie()
	p.phase = "durchbruch"
	p.aufgeben()
	gleich(p.team.d.statistik.durchbrueche, 0, "ein echter Durchbruch zählt nicht doppelt")

func test_durchbruch_kette_und_rueckweg() -> void:
	var p := partie(1, {"stock": 2, "kampf_stock": 2, "anfuehrer": [1], "muenzen": 77.0})
	var weg := []
	for i in 4:
		ist(naechste_welle(p), "Welle beginnt")
		ist(bis(p, "durchbruch", 200.0), "ohne Gegenwehr kommt ein Durchbruch")
		gleich(p.mauer, 0.0, "Mauer leer")
		ist(bis(p, "pause", 20.0), "danach Pause")
		nahe(p.mauer, p.team.mauer_max(), "Mauer wieder ganz")
		ist(p.brocken.is_empty(), "Feld leer")
		weg.append([p.team.d.kampf_stock, p.team.d.welle])
	gleich(weg, [[1, 1], [1, 0], [1, 0], [1, 0]], "eine Welle zurück, dann unten bleiben")
	gleich([p.team.d.stock, p.team.d.muenzen], [2, 77.0], "nichts Gekauftes geht verloren")
	weg.clear()
	for i in 6:
		ist(naechste_welle(p), "Welle beginnt")
		while p.phase == "welle":
			p.schritt(0.05)
			for b in p.brocken.duplicate():
				p._verletzen(b, 1e9, 1, "treffer")
		weg.append([p.team.d.kampf_stock, p.team.d.welle])
	gleich(weg, [[1, 1], [2, 0], [2, 1], [2, 2], [2, 3], [2, 2]], "Rückweg nach oben, nach dem Anführer wiederholen sich die letzten Wellen")
	gleich(p.team.d.anfuehrer, [1, 2], "Anführer 2 vermerkt")
	gleich(p.team.d.punkte, 3, "3 Punkte für ihn")
	gleich(ereignisse("gehalten").size(), 6, "gehalten gemeldet")
	ist(ereignisse("gehalten").all(func(w: Array) -> bool: return w[0]), "ohne Kratzer")

func test_anfuehrer_gibt_nur_einmal_punkte() -> void:
	var p := partie(1, {"welle": 2})
	for i in 3:
		p.team.d.welle = 2
		p.welle_starten()
		while p.phase == "welle":
			p.schritt(0.05)
			for b in p.brocken.duplicate():
				p._verletzen(b, 1e9, 1, "treffer")
	gleich([p.team.d.punkte, p.team.d.anfuehrer], [3, [1]], "Punkte und Anführer")

func test_stimmung() -> void:
	var p := partie()
	leere_welle(p)
	for soll: float in [0.9, 0.8, 0.7, 0.7, 0.7]:
		p.team.welle_verloren()
		nahe(p.team.d.stimmung, soll, "sinkt höchstens auf 70 %")
	var b := brocken(p, "laeufer")
	p._verletzen(b, 1e9, 1, "treffer")
	nahe(p.team.d.muenzen, 7.0, "10 Münzen bei 70 %")
	for i in 8:
		p.team.welle_gehalten()
	nahe(p.team.d.stimmung, 1.0, "erholt sich bis 100 %")

func _alle_besiegen(p: Partie) -> void:
	while p.phase == "welle":
		p.schritt(0.05)
		for b in p.brocken.duplicate():
			p._verletzen(b, 1e9, 1, "treffer")

func test_abstand_und_glocke() -> void:
	var p := partie(3)
	p.glocke(9)
	gleich(p.phase, "pause", "Unbekannte läuten nicht")
	p.glocke(2)
	gleich([p.phase, p.laeuter], ["vorlauf", 2], "jeder darf läuten")
	nahe(p.rest, 3.0, "3 Sekunden Vorlauf")
	laufen(p, 1.5)
	p.glocke(1)
	p.glocke(2)
	gleich([p.laeuter, ereignisse("glocke")], [2, [[2]]], "weiteres Läuten zählt nicht")
	nahe(p.rest, 1.5, "und verlängert nichts")
	laufen(p, 1.4)
	gleich(p.phase, "vorlauf", "kurz davor")
	laufen(p, 0.2)
	gleich(p.phase, "welle", "nach 3 Sekunden geht es los")
	p.glocke(1)
	gleich([p.phase, ereignisse("glocke").size()], ["welle", 1], "Glocke in der Welle tut nichts")

func test_takt_der_brocken() -> void:
	var p := partie()
	naechste_welle(p)
	laufen(p, 15.2)
	gleich(ereignisse("erscheint").size(), 6, "alle 3 Sekunden einer")

## Marcs Regel: Ohne Läuten kommt nie eine Welle, egal was vorher war
func test_ruhe_ohne_zeitlimit() -> void:
	var ruhig := func(p: Partie, wann: String) -> void:
		gleich([p.phase, p.laeuter, p.brocken.size()], ["pause", 0, 0], "Ruhe " + wann)
		var vorher := ereignisse("welle").size()
		laufen(p, 1800.0, 0.5)
		gleich([p.phase, ereignisse("welle").size()], ["pause", vorher], "auch nach einer halben Stunde Ruhe " + wann)
	var neu := Partie.new()
	neu.beitreten(1, "Mia")
	ruhig.call(neu, "in einem neuen Spiel")
	var p := partie()
	ruhig.call(p, "nach dem Laden")
	naechste_welle(p)
	_alle_besiegen(p)
	ruhig.call(p, "nach einer gehaltenen Welle")
	naechste_welle(p)
	p.mauer = 0.0
	ist(bis(p, "durchbruch", 1.0) and bis(p, "pause", 20.0), "Durchbruch geht vorbei")
	ruhig.call(p, "nach dem Durchbruch")
	p.team.d.welle = 2
	ist(p.team.ist_anfuehrerwelle(), "als Nächstes der Anführer")
	ruhig.call(p, "vor dem Anführer")
	naechste_welle(p)
	_alle_besiegen(p)
	p.team.d.muenzen = 500.0
	p.kaufen(1, "stockwerk")
	gleich(p.phase, "bau", "gebaut")
	p.glocke(1)
	gleich(p.phase, "bau", "während des Baus läutet nichts")
	nahe(p.rest, Werte.BAU_DAUER, "Bau dauert so lange wie der Film")
	ist(bis(p, "pause", Werte.BAU_DAUER + 0.2), "Bau fertig")
	ruhig.call(p, "nach dem Hochbau")
	p.team.d.stock = 3; p.team.d.kampf_stock = 3; p.team.d.anfuehrer = [1, 2, 3]
	p.kaufen(1, "stockwerk")
	ist(p.team.d.abschnitt_fertig, "Abschnitt fertig")
	ruhig.call(p, "nach dem Schlussbild")

func test_vorlauf_kommen_und_gehen() -> void:
	var p := partie(2)
	p.glocke(2)
	laufen(p, 1.0)
	p.verlassen(2)
	gleich([p.phase, p.laeuter], ["vorlauf", 0], "wer läutete, ist weg, der Vorlauf läuft weiter")
	nahe(p.rest, 2.0, "ohne Sprung")
	p.beitreten(2, "Neu")
	gleich(p.laeuter, 0, "wer die Nummer erbt, hat nicht geläutet")
	p.beitreten(3, "Noch einer")
	ist(bis(p, "welle", 2.2), "die Welle kommt")
	gleich(p.staerke, 3, "gebaut für alle, die jetzt da sind")
	p = partie(2)
	p.verlassen(2)
	laufen(p, 60.0)
	p.beitreten(2, "Neu")
	laufen(p, 60.0)
	gleich(p.phase, "pause", "Kommen und Gehen in der Ruhe startet nichts")

func test_spieler_geht_mitten_in_der_welle() -> void:
	var p := partie(3)
	p.welle_starten()
	laufen(p, 3.0)
	var vorher: float = p.brocken[0].leben_max
	var danach: float = p.kommen[0].leben
	p.verlassen(3)
	nahe(p.brocken[0].leben_max, vorher * 1.8 / 2.6, "Brocken auf dem Feld leichter")
	nahe(p.kommen[0].leben, danach * 1.8 / 2.6, "kommende auch")
	p.beitreten(4, "Neu")
	p.verlassen(4)
	nahe(p.brocken[0].leben_max, vorher * 1.8 / 2.6, "wer mitten in der Welle kam, zählt beim Gehen nicht")
	p.verlassen(9)
	gleich(p.spieler.size(), 2, "Unbekannte gehen spurlos")
