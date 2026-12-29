extends Control
## Große kurze Ansagen: Welle, Anführer, gehalten, Durchbruch, neues Stockwerk, Skillpunkte. Eine nach der anderen.

const Werte := preload("res://src/daten/werte.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const HOEHE := 150.0

var _sitzung: Node
var _reihe := [] ## [Titel, Unterzeile, Farbe, Symbol, Sekunden]
var _jetzt := []
var _zeit := 0.0
var _titel: Label
var _unten: Label
var _bild: TextureRect
var _kopf: HBoxContainer

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titel = Bauteile.titel("", 72)
	_bild = Bauteile.bild("anfuehrer", 88.0)
	_unten = Bauteile.text("", 30, Thema.CREME, true)
	Bauteile.umranden(_unten, 9)
	_unten.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kopf = Bauteile.reihe(18, [_bild, _titel])
	_kopf.alignment = BoxContainer.ALIGNMENT_CENTER
	var s := Bauteile.spalte(-6, [_kopf, _unten])
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(s)
	visible = false
	sitzung.ereignis.connect(_ereignis)

func ansagen(titel: String, unten := "", farbe := Thema.CREME, symbol := "", dauer := 2.4) -> void:
	_reihe.append([titel, unten, farbe, symbol, dauer])

func _ereignis(name: String, werte: Array) -> void:
	var t: RefCounted = _sitzung.team
	match name:
		"welle":
			if werte[1] < t.wellen_zahl(werte[0]) - 1:
				ansagen("Welle %d" % (werte[1] + 1), "%d Brocken im Anmarsch" % werte[2], Thema.CREME, "", 1.8)
			else:
				ansagen("Letzte Welle", "Der Anführer führt sie an", Thema.gefahr(), "", 2.2)
		"erscheint":
			var art: String = werte[0][1]
			if Werte.BROCKEN[art].has("anfuehrer"):
				ansagen(Werte.BROCKEN[art].name, "Der Anführer ist da. Zielt auf das Glühen!", Thema.gefahr(), "anfuehrer", 3.0)
		"gehalten":
			ansagen("Gehalten!", "Ohne einen Kratzer!" if werte[0] else "Die Mauer wird geflickt", Thema.gut(), "", 2.0)
		"durchbruch":
			_reihe.clear()
			_jetzt = []
			ansagen("Durchbruch!", "Alle in den Keller! Ihr fallt eine Welle zurück", Thema.gefahr(), "", 4.0)
		"hochbau":
			ansagen("Stockwerk %d" % werte[0], "Eure Mauer wächst", Thema.GOLD, "mauer", 4.0)
		"skillpunkte":
			ansagen("%d Skillpunkte" % werte[0], "Der Skilltree wartet am Stand", Thema.TUERKIS, "skillpunkt", 3.0)

func zeigen(delta: float) -> void:
	if _jetzt.is_empty():
		if _reihe.is_empty():
			return
		_jetzt = _reihe.pop_front()
		_zeit = 0.0
		_titel.text = _jetzt[0]
		_titel.add_theme_color_override("font_color", _jetzt[2])
		_unten.text = _jetzt[1]
		_bild.visible = _jetzt[3] != ""
		if _bild.visible:
			_bild.texture = Thema.symbol(_jetzt[3])
		visible = true
	_zeit += delta
	var dauer: float = _jetzt[4] * (0.7 if _reihe.size() > 1 else 1.0)
	if _zeit >= dauer:
		_jetzt = []
		visible = not _reihe.is_empty()
		return
	var rein := clampf(_zeit / 0.28, 0.0, 1.0)
	var raus := clampf((dauer - _zeit) / 0.35, 0.0, 1.0)
	modulate.a = minf(rein * 1.4, raus)
	pivot_offset = size * 0.5
	var s := 1.0 - rein
	scale = Vector2.ONE * (1.0 + 0.35 * s * s * s - 0.05 * sin(rein * PI))
	queue_redraw()

func _draw() -> void:
	if _jetzt.is_empty():
		return
	var auf := 1.0 - pow(1.0 - clampf(_zeit / 0.4, 0.0, 1.0), 3.0)
	var b := size.x * 0.5 * auf
	var m := size.x * 0.5
	var dunkel := Color(Thema.UMRISS, 0.72)
	var weg := Color(Thema.UMRISS, 0.0)
	var f: Color = _jetzt[2]
	for s: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([Vector2(m, 0), Vector2(m + s * b, 0), Vector2(m + s * b, size.y), Vector2(m, size.y)]), PackedColorArray([dunkel, weg, weg, dunkel]))
		for y: float in [0.0, size.y - 3.0]:
			draw_polygon(PackedVector2Array([Vector2(m, y), Vector2(m + s * b, y), Vector2(m + s * b, y + 3.0), Vector2(m, y + 3.0)]), PackedColorArray([f, Color(f, 0.0), Color(f, 0.0), f]))
