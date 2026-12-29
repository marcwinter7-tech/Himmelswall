extends HBoxContainer
## Ein Fach des Stands: links Schmiede oder Werkstatt und die angeschaute Ware, rechts das Regal mit allem, was es gibt und noch kommt.

signal will_kaufen(id: String)

const Werte := preload("res://src/daten/werte.gd")
const Skilltree := preload("res://src/daten/skilltree.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Kaufkarte := preload("res://src/oberflaeche/menues/kaufkarte.gd")
const Kachel := preload("res://src/oberflaeche/menues/kachel.gd")
const AUFGABE := {
	"boegen": "genau treffen", "kugeln": "schnell und direkt", "boeller": "Explosionen und Fallen", "faenger": "festhalten, ziehen, werfen",
	"elemente": "Feuer, Eis, Säure und Blitz", "risse": "Raum, Zeit und andere Dimensionen",
}

var _sitzung: Node
var _tuerme := false
var ausbau: Kaufkarte ## Schmiede oder Werkstatt
var _ware: Kaufkarte
var _kacheln := []
var _gewaehlt := ""
var _plaetze: Label

func einrichten(sitzung: Node, klang: Node, tuerme: bool) -> void:
	_sitzung = sitzung
	_tuerme = tuerme
	add_theme_constant_override("separation", 22)
	ausbau = Kaufkarte.new()
	_ware = Kaufkarte.new()
	for k: Kaufkarte in [ausbau, _ware]:
		k.einrichten(klang)
		k.will_kaufen.connect(func(id: String) -> void: will_kaufen.emit(id))
	_ware.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var links := Bauteile.spalte(14, [ausbau, _ware])
	links.custom_minimum_size.x = 452.0
	add_child(links)
	var regal := Bauteile.spalte(8)
	if tuerme:
		_plaetze = Bauteile.text("", 25, Thema.CREME, true)
		regal.add_child(Bauteile.reihe(12, [Bauteile.bild("tuerme", 44.0), _plaetze]))
		_plaetze.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_reihen(regal, klang, "tuerme", 3, Vector2(202, 206))
	else:
		for f: String in Skilltree.WAFFENAESTE:
			_reihen(regal, klang, f, 1, Vector2(174, 126))
	regal.alignment = BoxContainer.ALIGNMENT_CENTER
	var feld := Bauteile.kasten("Feld", regal)
	feld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(feld)

func _reihen(regal: VBoxContainer, klang: Node, bereich: String, zahl: int, groesse: Vector2) -> void:
	var waren := Skilltree.gruppen().values().filter(func(g: Dictionary) -> bool: return g.bereich == bereich)
	waren.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.ab_stock < b.ab_stock)
	for i in zahl:
		var r := Bauteile.reihe(8)
		if zahl == 1:
			var kopf := Bauteile.spalte(0, [Bauteile.bild(bereich, 58.0), Bauteile.text(Skilltree.BEREICHE[bereich], 23, Thema.BEREICH[bereich], true)])
			(kopf.get_child(1) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			kopf.custom_minimum_size.x = 98.0
			kopf.alignment = BoxContainer.ALIGNMENT_CENTER
			r.add_child(kopf)
		for g: Dictionary in waren.slice(i * 5, i * 5 + 5):
			var k := Kachel.new()
			k.einrichten(("turm:" if _tuerme else "waffe:") + str(g.id), g, klang, groesse)
			k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			k.pressed.connect(_gedrueckt.bind(k))
			k.mouse_entered.connect(_anschauen.bind(k.ware))
			k.focus_entered.connect(_anschauen.bind(k.ware))
			r.add_child(k)
			_kacheln.append(k)
		regal.add_child(r)

## Die Kachel zu einer Ware wie "waffe:pistole", sonst null
func kachel(ware: String) -> Kachel:
	for k: Kachel in _kacheln:
		if k.ware == ware:
			return k
	return null

## Die Karte, auf der diese Ware gerade zu kaufen ist, sonst null
func karte_zu(id: String) -> Kaufkarte:
	return ausbau if id in ["schmiede", "werkstatt"] else (_ware if id == _gewaehlt else null)

func _gibt_es(id: String) -> bool:
	return (Werte.TUERME if _tuerme else Werte.WAFFEN).has(id)

func _hat(id: String) -> bool:
	if not _tuerme:
		return id in _sitzung.team.d.waffen
	return _sitzung.team.d.tuerme.any(func(t: Dictionary) -> bool: return t.art == id)

func _gedrueckt(k: Kachel) -> void:
	_anschauen(k.ware)
	if _hat(k.gruppe.id) and _sitzung.team.sperre(k.ware) != "":
		return
	will_kaufen.emit(k.ware)

func _anschauen(ware: String) -> void:
	if ware != _gewaehlt:
		_gewaehlt = ware
		_ware_zeigen()

func auffrischen() -> void:
	var t: RefCounted = _sitzung.team
	for k: Kachel in _kacheln:
		var id: String = k.gruppe.id
		var spaeter: bool = k.gruppe.ab_stock > int(t.d.stock) or not _gibt_es(id)
		if spaeter:
			k.stellen("spaeter", "ab Stockwerk %d" % k.gruppe.ab_stock)
		elif _hat(id):
			k.stellen("da", "gebaut" if _tuerme else "gehört euch")
		else:
			k.stellen("kaufbar" if t.sperre(k.ware) == "" else "teuer", Zahlen.kurz(t.preis(k.ware)))
	if _gewaehlt == "" or t.sperre(_gewaehlt) != "":
		_gewaehlt = _vorschlag()
	if _plaetze:
		_plaetze.text = "%d von %d Turmplätzen besetzt" % [t.d.tuerme.size(), t.turm_plaetze()] if t.turm_plaetze() > 0 else "Der erste Turmplatz kommt mit Stockwerk %d" % Werte.TURM_PLAETZE.keys()[0]
	_ausbau_zeigen()
	_ware_zeigen()

## Zuerst Kaufbares, sonst das Beste, was man hat, sonst das Nächste, was kommt
func _vorschlag() -> String:
	var hat := ""
	for k: Kachel in _kacheln:
		if _gibt_es(k.gruppe.id):
			if not _hat(k.gruppe.id):
				return k.ware
			hat = k.ware
	return hat

func kaufbar() -> bool:
	var t: RefCounted = _sitzung.team
	if t.sperre("werkstatt" if _tuerme else "schmiede") == "":
		return true
	for id: String in (Werte.TUERME if _tuerme else Werte.WAFFEN):
		if t.sperre(("turm:" if _tuerme else "waffe:") + id) == "":
			return true
	return false

func _ausbau_zeigen() -> void:
	var t: RefCounted = _sitzung.team
	var id := "werkstatt" if _tuerme else "schmiede"
	var st: int = t.d[id]
	var zeilen := []
	if _tuerme:
		var arten := {}
		for turm: Dictionary in t.d.tuerme:
			arten[turm.art] = true
		if arten.is_empty():
			arten["schuetzenturm"] = true
		for a: String in arten:
			zeilen.append(["Schaden " + str(Werte.TUERME[a].name), Zahlen.fein(t.turm_schaden(a)), Zahlen.fein(t.turm_schaden(a, st + 1))])
	else:
		for w: String in t.d.waffen:
			zeilen.append(["Schaden " + str(Werte.WAFFEN[w].name), Zahlen.fein(t.schaden(w)), Zahlen.fein(t.schaden(w, st + 1))])
	ausbau.zeigen({"id": id, "bild": Thema.symbol("werkstatt" if _tuerme else "amboss"), "name": "Werkstatt" if _tuerme else "Schmiede",
		"unter": "Stufe %d → %d" % [st, st + 1], "text": "Macht alle Türme stärker." if _tuerme else "Macht alle Waffen für alle stärker.",
		"zeilen": zeilen, "preis": t.preis(id), "grund": t.sperre(id)})

func _ware_zeigen() -> void:
	if _gewaehlt == "":
		return
	var t: RefCounted = _sitzung.team
	var id := _gewaehlt.get_slice(":", 1)
	var g: Dictionary = Skilltree.gruppen()[id]
	if not _gibt_es(id) or g.ab_stock > int(t.d.stock):
		var unter: String = "Kommt mit Stockwerk %d" % g.ab_stock
		var dazu := "Ein neuer Turm für eure Mauer." if _tuerme else "%s: %s." % [Skilltree.BEREICHE[g.bereich], AUFGABE[g.bereich]]
		_ware.zeigen({"bild": Thema.umriss(g), "dunkel": true, "name": g.name, "unter": unter, "text": dazu + " Baut die Mauer höher, dann liegt das gute Stück am Stand."})
		return
	var w := {"bild": Thema.gruppen_symbol(g), "name": g.name, "text": (Werte.TUERME if _tuerme else Werte.WAFFEN)[id].kurz, "zeilen": _eckdaten(id)}
	if _hat(id) and (not _tuerme or t.sperre(_gewaehlt) != ""):
		w.unter = "Steht auf eurer Mauer" if _tuerme else "Gehört euch"
	else:
		w.unter = "Turm mit Helferin" if _tuerme else "Neue Waffe für alle"
		w.id = _gewaehlt
		w.preis = t.preis(_gewaehlt)
		w.grund = t.sperre(_gewaehlt)
	_ware.zeigen(w)

func _eckdaten(id: String) -> Array:
	var t: RefCounted = _sitzung.team
	if _tuerme:
		var trifft: float = 1.0 if t.hat("adleraugen") else Werte.TUERME[id].treffer
		return [["Schaden", "", Zahlen.fein(t.turm_schaden(id))], ["Schüsse je Sekunde", "", Zahlen.fein(1.0 / Werte.TUERME[id].takt)], ["Trifft", "", Zahlen.prozent(trifft)]]
	var w: Dictionary = Werte.WAFFEN[id]
	var z := [["Schaden", "", Zahlen.fein(t.schaden(id))]]
	if w.has("spannen"):
		z.append(["Voll gespannt nach", "", "%s s" % Zahlen.fein(w.spannen / t.eile())])
	else:
		z.append(["Schüsse je Sekunde", "", Zahlen.fein(1.0 / t.takt(id))])
		z.append(["Magazin", "", "%d Schuss" % t.magazin(id)])
	return z
