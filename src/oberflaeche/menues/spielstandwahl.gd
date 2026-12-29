extends "res://src/oberflaeche/menues/fenster.gd"
## Drei Spielstände: weiterspielen oder neu anfangen, allein oder mit Freunden, löschen mit Nachfrage.

signal gewaehlt(platz: int, mit_freunden: bool)

const Zahlen := preload("res://src/logik/zahlen.gd")
const Nachfrage := preload("res://src/oberflaeche/menues/nachfrage.gd")

var _speicher: Variant
var _plaetze: VBoxContainer
var _frage: Nachfrage
var _erster: Button
var _zurueck: Button

func einrichten(klang: Node, speicher: Variant) -> void:
	_speicher = speicher
	dunkel = 0.35
	_bauen(klang, "Welche Mauer?", 1240.0)
	_plaetze = Bauteile.spalte(14)
	inhalt.add_child(_plaetze)
	_zurueck = Bauteile.knopf("Zurück", klang)
	_zurueck.pressed.connect(schliessen)
	_zurueck.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	inhalt.add_child(_zurueck)
	_frage = Nachfrage.new()
	add_child(_frage)
	_frage.einrichten(klang)

func _erster_fokus() -> Control:
	return _erster if _erster else _zurueck

func _auffrischen() -> void:
	Bauteile.leeren(_plaetze)
	_erster = null
	var liste: Array = _speicher.uebersicht() if _speicher else []
	for i in 3:
		_platz(i, liste[i] if i < liste.size() else {"leer": true})

func _platz(i: int, p: Dictionary) -> void:
	var leer: bool = p.get("leer", true)
	var zu: bool = p.get("gesperrt", false)
	var name := Bauteile.titel("Neue Mauer" if leer else "Stockwerk %d" % int(p.stock), 36, Thema.MATT if leer else Thema.CREME)
	var unter := "Platz %d ist noch frei" % (i + 1)
	if not leer:
		unter = "Aus einer neueren Version. Starte das Spiel neu, dann passt es wieder." if zu else "%s gespielt, zuletzt %s" % [Zahlen.zeit(float(p.spielzeit)), str(p.datum)]
	var text := Bauteile.spalte(0, [name, Bauteile.text(unter, 23, Thema.MATT)])
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bild := Bauteile.bild("mauer", 84.0)
	if leer:
		bild.modulate = Color(0.4, 0.34, 0.4, 0.8)
	var r := Bauteile.reihe(18, [bild, text])
	if not zu:
		var allein := Bauteile.knopf("Allein" if leer else "Weiter", _klang, not leer)
		allein.pressed.connect(func() -> void: gewaehlt.emit(i, false))
		var zusammen := Bauteile.knopf("Mit Freunden", _klang)
		zusammen.pressed.connect(func() -> void: gewaehlt.emit(i, true))
		for b: Button in [allein, zusammen]:
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			r.add_child(b)
		if _erster == null:
			_erster = allein
	var weg := Bauteile.knopf("", _klang, false, "tonne")
	weg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	weg.custom_minimum_size.x = 74.0
	weg.tooltip_text = "Löschen"
	weg.modulate.a = 0.0 if leer or zu else 1.0
	weg.disabled = leer or zu
	weg.focus_mode = Control.FOCUS_NONE if weg.disabled else Control.FOCUS_ALL
	weg.pressed.connect(func() -> void:
		_frage.fragen("Mauer abreißen?", "Platz %d mit Stockwerk %d und %s Spielzeit wird für immer gelöscht." % [i + 1, int(p.stock), Zahlen.zeit(float(p.spielzeit))], "Ja, löschen", func() -> void:
			_speicher.loeschen(i)
			_auffrischen()))
	r.add_child(weg)
	_plaetze.add_child(Bauteile.kasten("Karte", r))
