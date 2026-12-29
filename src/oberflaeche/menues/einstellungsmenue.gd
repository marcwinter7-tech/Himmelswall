extends "res://src/oberflaeche/menues/fenster.gd"
## Alle Einstellungen in Gruppen, jede Änderung gilt sofort.

const Zahlen := preload("res://src/logik/zahlen.gd")
const Spielerwahl := preload("res://src/oberflaeche/menues/spielerwahl.gd")
const BLEIBT := ["name", "farbe", "adresse"] ## "Auf Vorgabe zurück" lässt das in Ruhe

var _einstellungen: RefCounted
var _spieler: Spielerwahl
var _leser: Array[Callable] = [] ## holen den Wert in ihren Regler
var _erster: Control

func einrichten(einstellungen: RefCounted, klang: Node) -> void:
	_einstellungen = einstellungen
	_bauen(klang, "Einstellungen", 1500.0)
	inhalt.add_theme_constant_override("separation", 14)
	_spieler = Spielerwahl.new()
	_spieler.einrichten(einstellungen, klang)
	var links := Bauteile.spalte(14, [
		_gruppe("Spieler", [_spieler]),
		_gruppe("Steuerung", [
			_regler("Mausempfindlichkeit", "maus", 0.2, 3.0, 0.05, func(w: float) -> String: return ("%.2f" % w).replace(".", ",")),
			_regler("Sichtfeld", "fov", 60.0, 100.0, 1.0, func(w: float) -> String: return "%d°" % roundi(w)),
			_schalter("Maus hoch und runter umkehren", "maus_umkehren")]),
		_gruppe("Ton", [
			_regler("Gesamt", "laut_gesamt", 0.0, 1.0, 0.05, Zahlen.prozent),
			_regler("Effekte", "laut_effekte", 0.0, 1.0, 0.05, Zahlen.prozent),
			_regler("Musik", "laut_musik", 0.0, 1.0, 0.05, Zahlen.prozent)])])
	var rechts := Bauteile.spalte(14, [
		_gruppe("Bild", [
			_auswahl("Grafik", "grafik", ["Schnell", "Mittel", "Schön"]),
			_schalter("Vollbild", "vollbild"),
			_schalter("Bildrate an den Monitor anpassen", "vsync")]),
		_gruppe("Effekte", [
			_schalter("Kamera wackelt bei Treffern", "wackeln"),
			_schalter("Helle Blitze", "blitze"),
			_schalter("Schadenszahlen", "schadenszahlen")]),
		_gruppe("Lesbarkeit", [
			_schalter("Farben für Farbenblinde", "farbenblind"),
			_schalter("Große Zahlen kurz: 5,67e9", "wissenschaftlich")])])
	for s: Control in [links, rechts]:
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inhalt.add_child(Bauteile.reihe(20, [links, rechts]))
	var zurueck := Bauteile.knopf("Auf Vorgabe zurück", klang)
	zurueck.pressed.connect(_vorgabe)
	var fertig := Bauteile.knopf("Fertig", klang, true)
	fertig.custom_minimum_size.x = 240.0
	fertig.pressed.connect(schliessen)
	_erster = fertig
	inhalt.add_child(Bauteile.reihe(20, [zurueck, Bauteile.dehner(), fertig]))

func _erster_fokus() -> Control:
	return _erster

func _auffrischen() -> void:
	_spieler.lesen()
	for l in _leser:
		l.call()

func _setzen(name: String, wert: Variant) -> void:
	if name == "farbenblind":
		Thema.farbenblind = wert
	elif name == "wissenschaftlich":
		Zahlen.wissenschaftlich = wert
	_einstellungen.setzen(name, wert)

func _vorgabe() -> void:
	for k: String in _einstellungen.VORGABE:
		if not k in BLEIBT and _einstellungen.werte[k] != _einstellungen.VORGABE[k]:
			_setzen(k, _einstellungen.VORGABE[k])
	_auffrischen()

# --- Bausteine ---

func _gruppe(name: String, zeilen: Array) -> Control:
	var s := Bauteile.spalte(6, [Bauteile.titel(name, 28, Thema.MESSING)])
	for z: Control in zeilen:
		s.add_child(z)
	return Bauteile.kasten("Feld", s)

func _zeile(name: String, ding: Control) -> HBoxContainer:
	var l := Bauteile.text(name, 25)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var r := Bauteile.reihe(16, [l, ding])
	r.custom_minimum_size.y = 50.0
	return r

func _regler(name: String, wert: String, von: float, bis: float, schritt: float, als_text: Callable) -> Control:
	var h := HSlider.new()
	h.min_value = von
	h.max_value = bis
	h.step = schritt
	h.custom_minimum_size = Vector2(280, 44)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var zahl := Bauteile.text("", 25, Thema.GOLD, true)
	zahl.custom_minimum_size.x = 78.0
	zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zahl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.value_changed.connect(func(w: float) -> void:
		zahl.text = als_text.call(w)
		_setzen(wert, w))
	_leser.append(func() -> void:
		h.set_value_no_signal(_einstellungen.werte[wert])
		zahl.text = als_text.call(h.value))
	var r := _zeile(name, h)
	r.add_child(zahl)
	return r

func _schalter(name: String, wert: String) -> Control:
	var b := CheckButton.new()
	b.text = name
	b.add_theme_font_override("font", Thema.schrift)
	b.add_theme_font_size_override("font_size", 25)
	b.add_theme_constant_override("outline_size", 0)
	b.custom_minimum_size.y = 50.0
	Bauteile.vertonen(b, _klang)
	b.toggled.connect(func(an: bool) -> void: _setzen(wert, an))
	_leser.append(func() -> void: b.set_pressed_no_signal(_einstellungen.werte[wert]))
	return b

func _auswahl(name: String, wert: String, namen: Array) -> Control:
	var r := Bauteile.reihe(6)
	var knoepfe: Array[Button] = []
	var malen := func() -> void:
		for i in knoepfe.size():
			var an: bool = i == int(_einstellungen.werte[wert])
			knoepfe[i].theme_type_variation = "Haupt" if an else ""
	for i in namen.size():
		var b := Bauteile.knopf(namen[i], _klang)
		b.add_theme_font_size_override("font_size", 23)
		b.custom_minimum_size.y = 54.0
		b.pressed.connect(func() -> void:
			_setzen(wert, i)
			malen.call())
		knoepfe.append(b)
		r.add_child(b)
	_leser.append(malen)
	return _zeile(name, r)
