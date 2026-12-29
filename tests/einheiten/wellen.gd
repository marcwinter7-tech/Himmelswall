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

func test_durchbruch_kette_und_rueckweg() -> void:
	var p := partie(1, {"stock": 2, "kampf_stock": 2, "anfuehrer": [1], "muenzen": 77.0})
	var weg := []
	for i in 4:
		ist(bis(p, "welle"), "Welle beginnt")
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
		ist(bis(p, "welle"), "Welle beginnt")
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

func test_abstand_und_glocke() -> void:
	nahe(Partie.new().rest, Werte.PAUSE_ERSTE, "ein neues Spiel beginnt bald")
	var p := partie()
	nahe(p.rest, Werte.PAUSE, "ein geladenes lässt Zeit zum Einkaufen")
	p.glocke(1)
	nahe(p.rest, 1.0, "Glocke kürzt ab")
	p.glocke(1)
	gleich(ereignisse("glocke").size(), 1, "zweites Läuten zählt nicht")
	bis(p, "welle")
	laufen(p, 15.2)
	gleich(ereignisse("erscheint").size(), 6, "alle 3 Sekunden einer")
	p.glocke(1)
	gleich(p.phase, "welle", "Glocke in der Welle tut nichts")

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
