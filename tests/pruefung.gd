extends RefCounted
## Grundlage der Einheitentests: sammelt Fehler, statt beim ersten abzubrechen.

const Werte := preload("res://src/daten/werte.gd")
const Partie := preload("res://src/logik/partie.gd")
const Team := preload("res://src/logik/team.gd")

var baum: SceneTree
var fehler := []
var zahl := 0

func ist(bedingung: bool, text: String) -> void:
	zahl += 1
	if not bedingung:
		fehler.append(text)

func gleich(ist_wert: Variant, soll: Variant, text: String) -> void:
	ist(ist_wert == soll, "%s: ist %s, soll %s" % [text, ist_wert, soll])

func nahe(ist_wert: float, soll: float, text: String, spiel := 0.001) -> void:
	ist(absf(ist_wert - soll) <= spiel, "%s: ist %s, soll %s" % [text, ist_wert, soll])

## Eine Partie mit festem Zufall, die alle Ereignisse in "mitschrift" sammelt
var mitschrift := []

func partie(spieler := 1, aenderung := {}) -> Partie:
	var d := Team.neu()
	d.merge(aenderung, true)
	var p := Partie.new(d)
	p.zufall.seed = 7
	for i in spieler:
		p.beitreten(i + 1, "S%d" % (i + 1))
	p.ereignis.connect(func(name: String, w: Array) -> void: mitschrift.append([name, w]))
	return p

func ereignisse(name: String) -> Array:
	return mitschrift.filter(func(e: Array) -> bool: return e[0] == name).map(func(e: Array) -> Array: return e[1])

func laufen(p: Partie, sekunden: float, schritt := 0.05) -> void:
	for i in roundi(sekunden / schritt):
		p.schritt(schritt)

## Lässt die Zeit laufen, bis die Phase erreicht ist. false nach höchstens "sekunden".
## Von allein läutet niemand: Wer auf die nächste Welle wartet, nimmt naechste_welle().
func bis(p: Partie, phase: String, sekunden := 120.0) -> bool:
	for i in int(sekunden / 0.05):
		if p.phase == phase:
			return true
		p.schritt(0.05)
	return p.phase == phase

## Läutet und wartet den Vorlauf ab
func naechste_welle(p: Partie, wer := 1) -> bool:
	p.glocke(wer)
	return bis(p, "welle", Werte.VORLAUF + 0.2)

## Setzt einen einzelnen Brocken aufs Feld, alles andere verschwindet
func brocken(p: Partie, art: String, z := -40.0, x := 0.0) -> RefCounted:
	p._erscheinen({"art": art, "leben": 100000.0, "muenzen": 10.0, "schaden": 0.0, "wurf": 0.0})
	var b: RefCounted = p.brocken.back()
	b.start_x = x
	b.ziel_x = x
	b.phase = 0.0
	b.z = z
	b.einordnen(p.hoehe())
	return b

## In eine laufende Welle springen, aus der noch nichts gekommen ist
func leere_welle(p: Partie) -> void:
	p.welle_starten()
	p.kommen.clear()
	p.brocken.clear()
