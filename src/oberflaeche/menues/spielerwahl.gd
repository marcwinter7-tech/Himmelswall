extends HBoxContainer
## Name und Farbe des eigenen Spielers. Steht in den Einstellungen, beim Mitspielen und beim ersten Start.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const LAENGE := 14

var feld: LineEdit
var _einstellungen: RefCounted
var _farben: Array[Button] = []

func einrichten(einstellungen: RefCounted, klang: Node) -> void:
	_einstellungen = einstellungen
	add_theme_constant_override("separation", 14)
	feld = LineEdit.new()
	feld.max_length = LAENGE
	feld.placeholder_text = "Dein Name"
	feld.custom_minimum_size = Vector2(270, 56)
	feld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feld.text_changed.connect(func(t: String) -> void:
		if t.strip_edges() != "":
			_einstellungen.setzen("name", t.strip_edges()))
	add_child(feld)
	for i in einstellungen.FARBEN.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(56, 56)
		b.toggle_mode = true
		Bauteile.vertonen(b, klang)
		for s: String in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.draw.connect(_malen.bind(b, i))
		b.pressed.connect(func() -> void:
			_einstellungen.setzen("farbe", i)
			lesen())
		_farben.append(b)
		add_child(b)
	lesen()

func lesen() -> void:
	if not feld.has_focus():
		feld.text = _einstellungen.werte.name
	for i in _farben.size():
		_farben[i].set_pressed_no_signal(i == int(_einstellungen.werte.farbe))
		_farben[i].queue_redraw()

func _malen(b: Button, i: int) -> void:
	var m := b.size * 0.5
	var an := b.button_pressed
	b.draw_circle(m, 25.0, Thema.UMRISS, true, -1.0, true)
	b.draw_circle(m, 22.0, Thema.MESSING if an else Color("#7a5a3a"), true, -1.0, true)
	b.draw_circle(m, 18.0, Thema.UMRISS, true, -1.0, true)
	b.draw_circle(m, 16.0, _einstellungen.FARBEN[i], true, -1.0, true)
	if an:
		b.draw_texture_rect(Thema.symbol("haken"), Rect2(m - Vector2(15, 15), Vector2(30, 30)), false)
