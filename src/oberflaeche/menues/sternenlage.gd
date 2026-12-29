extends RefCounted
## Rechnet aus den Daten aus, wo auf der Sternenkarte was liegt. Kennt keinen einzelnen Skill mit Namen:
## Kommen Skills oder Gruppen dazu, bekommen sie von selbst einen Platz.
## In der Mitte das Dorf, darum elf Äste, jede Waffe, jeder Ruf und jeder Turm ist eine Kette nach außen.

const Skilltree := preload("res://src/daten/skilltree.gd")

## Reihenfolge der Äste im Uhrzeigersinn und wie viel Winkel (Grad) jeder bekommt. Die ersten sechs liegen oben.
const AESTE := [["baumeister", 34.0], ["tuerme", 51.0], ["schuetze", 34.0], ["boegen", 26.0], ["kugeln", 26.0], ["zerstoerer", 34.0],
	["boeller", 26.0], ["faenger", 26.0], ["elemente", 26.0], ["risse", 26.0], ["rufe", 51.0]]
const OBEN := 6
const SCHRITT := 142.0 ## Abstand zweier Knoten einer Kette
const SPALTE := 151.0 ## Mindestabstand zweier Ketten nebeneinander
const RING_HAUPT := 262.0
const RING_NABE := 326.0
const RING_ERSTE := 470.0
const RAND_AUSSEN := 420.0 ## so weit liegt der Ring der Verbindungen außerhalb von allem anderen

var knoten := {} ## Kennung: {id, art ("dorf","nabe","anker","skill"), ort, bereich, gruppe, breite}
var linien := [] ## [von, nach, eng]; eng = der Skill hängt wirklich davon ab
var bogen := [] ## Linien der Verbindungen: [Kennung, Bereich, PackedVector2Array]
var hoch := 0.0 ## halbe Höhe der Karte
var tief := {} ## Bereich: wie weit außen sein Ast endet
var _aussen := 0.0
var ring := 0.0
var mitte := {} ## Bereich: Winkel seines Astes

static var _fertig: RefCounted

static func holen() -> RefCounted:
	if _fertig == null:
		_fertig = new()
	return _fertig

func _init() -> void:
	_knoten("dorf", "dorf", Vector2.ZERO, "", "", 200.0)
	var summe := 0.0
	for i in OBEN:
		summe += AESTE[i][1]
	var w := -90.0 - summe * 0.5
	for a: Array in AESTE:
		var m := deg_to_rad(w + a[1] * 0.5)
		mitte[a[0]] = m
		if a[0] in Skilltree.HAUPTAESTE:
			_hauptast(a[0], m)
		else:
			_ketten(a[0], m, deg_to_rad(a[1]))
		w += a[1]
	_verbindungen()

## Äußere Ringe drehen sich leicht mit, dadurch sieht die Karte wie eine Galaxie aus
static func _dreh(r: float) -> float:
	return 0.26 * maxf(0.0, r - 920.0) / 1000.0

static func _ort(r: float, winkel: float) -> Vector2:
	return dehnen(Vector2.from_angle(winkel + _dreh(r)) * r)

## Weiter außen wird die Karte breiter als hoch, so füllt sie den Bildschirm
static func dehnen(p: Vector2) -> Vector2:
	return Vector2(p.x * (1.0 + 0.8 * smoothstep(900.0, 2400.0, p.length())), p.y)

func _knoten(id: String, art: String, ort: Vector2, bereich: String, gruppe: String, breite: float) -> void:
	knoten[id] = {"id": id, "art": art, "ort": ort, "bereich": bereich, "gruppe": gruppe, "breite": breite}
	hoch = maxf(hoch, absf(ort.y))

func _skills(gruppe: String) -> Array:
	var l := Skilltree.skills().values().filter(func(s: Dictionary) -> bool: return s.gruppe == gruppe)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.reihe < b.reihe)
	return l

## Hauptast: abwechselnd zwei Skills nebeneinander und einer in der Mitte, jede Reihe hat drei
func _hauptast(b: String, m: float) -> void:
	var nabe := "nabe:" + b
	_knoten(nabe, "nabe", _ort(RING_HAUPT, m), b, b, 170.0)
	linien.append(["dorf", nabe, false])
	var r := RING_HAUPT + SCHRITT
	var vorher := [nabe]
	var l := _skills(b)
	var i := 0
	while i < l.size():
		var zahl := mini(2 if vorher.size() == 1 else 1, l.size() - i)
		var neu := []
		for k in zahl:
			var quer := (k - (zahl - 1) * 0.5) * 166.0
			_knoten(l[i].id, "skill", _ort(r, m + quer / r), b, b, 158.0 if zahl == 1 else 146.0)
			neu.append(l[i].id)
			i += 1
		for a: String in vorher:
			for n: String in neu:
				linien.append([a, n, false])
		vorher = neu
		tief[b] = r
		r += SCHRITT + 4.0

## Alle anderen Äste: Ketten aus Waffe, Ruf oder Turm und den Skills dahinter, in so vielen Etagen wie nötig
func _ketten(b: String, m: float, breit: float) -> void:
	var nabe := "nabe:" + b
	_knoten(nabe, "nabe", _ort(RING_NABE, m), b, "", 150.0)
	linien.append(["dorf", nabe, false])
	var g := Skilltree.gruppen().values().filter(func(x: Dictionary) -> bool: return x.bereich == b)
	g.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.ab_stock < y.ab_stock)
	var r := RING_ERSTE
	var vorher := [nabe]
	var i := 0
	while i < g.size():
		var platz := maxi(1, int(r * breit / SPALTE))
		if platz == 3 and g.size() - i == 4:
			platz = 2 # zwei und zwei sieht ruhiger aus als drei und eins
		var zahl := mini(platz, g.size() - i)
		var enden := []
		var ende := r
		for k in zahl:
			var w := m + breit * ((k + 0.5) / zahl - 0.5)
			var spalte := breit * r / zahl
			var letzter := "gruppe:" + str(g[i].id)
			_knoten(letzter, "anker", _ort(r, w), b, g[i].id, minf(spalte - 12.0, 190.0))
			linien.append([vorher[mini(vorher.size() - 1, k * vorher.size() / zahl)], letzter, false])
			var rr := r
			for s: Dictionary in _skills(g[i].id):
				rr += SCHRITT
				_knoten(s.id, "skill", _ort(rr, w), b, g[i].id, minf(spalte - 12.0, 160.0))
				linien.append([letzter, s.id, true])
				letzter = s.id
			enden.append(letzter)
			ende = maxf(ende, rr)
			i += 1
		vorher = enden
		tief[b] = ende
		_aussen = maxf(_aussen, ende)
		r = ende + SCHRITT + 22.0

## Verbindungen liegen auf einem Ring ganz außen, jede möglichst zwischen ihren beiden Bereichen
func _verbindungen() -> void:
	ring = _aussen + RAND_AUSSEN
	var liste := []
	for s: Dictionary in _skills("verbindungen"):
		var richtung := Vector2.ZERO
		var bereiche: Array = s.verbindet.filter(func(x: String) -> bool: return mitte.has(x))
		if bereiche.is_empty():
			bereiche = Skilltree.WAFFENAESTE
		for b: String in bereiche:
			richtung += Vector2.from_angle(mitte[b])
		liste.append([richtung.angle() if richtung.length() > 0.05 else mitte[bereiche[0]] + PI * 0.5, s, bereiche])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var ab := 0.21
	for runde in 200:
		for i in liste.size():
			var a: Array = liste[i]
			var n: Array = liste[(i + 1) % liste.size()]
			var luecke := wrapf(n[0] - a[0], -PI, PI)
			if absf(luecke) < ab:
				var schub := (ab - absf(luecke)) * 0.5 + 0.0005
				a[0] -= schub
				n[0] += schub
	for l: Array in liste:
		var id: String = l[1].id
		_knoten(id, "skill", dehnen(Vector2.from_angle(l[0]) * ring), "verbindungen", "verbindungen", 230.0)
		if l[2].size() > 2:
			continue
		for b: String in l[2]:
			bogen.append([id, b, _bogen(l[0], b)])

## Vom Ring entlang bis über den Ast und dann hinein zu seinem äußersten Knoten
func _bogen(von: float, b: String) -> PackedVector2Array:
	var weg := wrapf(mitte[b] + _dreh(tief[b]) - von, -PI, PI)
	var p := PackedVector2Array()
	var r0 := ring - 70.0
	for i in 41:
		var t := i / 40.0
		p.append(dehnen(Vector2.from_angle(von + weg * smoothstep(0.0, 0.85, t)) * lerpf(r0, tief[b] + 200.0, smoothstep(0.55, 1.0, t))))
	return p
