extends Control
## Der große Moment, wenn dem Team eine neue Waffe oder ein neuer Turm gehört: Das Stück springt groß aus dem Regal,
## strahlt kurz und fliegt an seinen Platz zurück. Hält niemanden auf: Klicks gehen durch, und jeder Klick schickt es sofort heim.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Funken := preload("res://src/oberflaeche/anzeige/funken.gd")
const HERAUS := 0.24
const BLEIBT := 1.75 ## ab hier fliegt es heim
const HEIM := 0.30
const GROESSE := 250.0

var _zeit := -1.0
var _bild: TextureRect
var _name: Label
var _unter: Label
var _platz: Control ## Kachel, aus der es kommt und in die es zurückfliegt
var _von := Vector2.ZERO
var _gelandet := false

func einrichten() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bild = Bauteile.bild("stern", GROESSE)
	_name = Bauteile.titel("", 74, Thema.GOLD)
	_unter = Bauteile.titel("", 36)
	for c: Control in [_bild, _name, _unter]:
		add_child(c)
	for l: Label in [_name, _unter]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visible = false

func zeigen(bild: Texture2D, name: String, unter: String, platz: Control) -> void:
	if _zeit >= 0.0:
		_ankommen() # das vorige Stück ist sofort zu Hause
	_platz = platz
	_von = Funken.mitte(platz) if platz.is_visible_in_tree() else size * 0.5
	_bild.texture = bild
	_name.text = name
	_unter.text = unter
	_zeit = 0.0
	_gelandet = false
	visible = true
	_stellen()

func _input(e: InputEvent) -> void:
	if _zeit > HERAUS and _zeit < BLEIBT and (e is InputEventMouseButton or e is InputEventKey) and e.is_pressed():
		_zeit = BLEIBT

func _process(delta: float) -> void:
	if _zeit < 0.0:
		return
	_zeit += delta
	if _zeit >= BLEIBT + HEIM:
		_ankommen()
		return
	_stellen()
	queue_redraw()

func _stellen() -> void:
	var m := size * Vector2(0.5, 0.44)
	var a := clampf(_zeit / HERAUS, 0.0, 1.0)
	var heim := clampf((_zeit - BLEIBT) / HEIM, 0.0, 1.0)
	heim = heim * heim * (3.0 - 2.0 * heim)
	if a >= 1.0 and not _gelandet:
		_gelandet = true
		_strahlen(m)
	var hin := 1.0 - pow(1.0 - a, 3.0)
	var ort := _von.lerp(m, hin).lerp(_von, heim)
	ort.y -= sin(hin * PI) * 60.0 + (4.0 * sin(_zeit * 3.0) if a >= 1.0 else 0.0)
	_bild.size = Vector2(GROESSE, GROESSE)
	_bild.pivot_offset = _bild.size * 0.5
	_bild.position = ort - _bild.size * 0.5
	_bild.scale = Vector2.ONE * lerpf(lerpf(0.35, 1.0, hin), 0.3, heim)
	var text := clampf((_zeit - HERAUS) / 0.08, 0.0, 1.0) * (1.0 - clampf((_zeit - BLEIBT) / 0.12, 0.0, 1.0))
	for l: Array in [[_name, 128.0], [_unter, 212.0]]:
		var t: Label = l[0]
		t.modulate.a = text
		t.reset_size()
		t.position = m + Vector2(-t.size.x * 0.5, l[1])

func _strahlen(m: Vector2) -> void:
	Bewegung.quetschen(_bild, 0.17)
	Bewegung.kippen(_bild, 5.0)
	Bewegung.auftauchen(_name, 0.5)
	Bewegung.huepfen(_unter, 0.16, 0.1)
	var funken := Funken.holen(self)
	funken.schein(m, 430.0, Color(1.0, 0.93, 0.7, 0.8 * Bewegung.blitz()), 0.4)
	funken.ring(m, 380.0, Thema.GOLD, 0.55, 14.0)
	funken.spruehen("stern", 22, m, 70.0, 780.0, 32.0, 1.0)

func _ankommen() -> void:
	_zeit = -1.0
	visible = false
	if is_instance_valid(_platz) and _platz.is_visible_in_tree():
		var funken := Funken.holen(self)
		Bewegung.huepfen(_platz, 0.24)
		funken.ring(Funken.mitte(_platz), 130.0, Thema.gut(), 0.4, 9.0)
		funken.glanz(_platz.get_global_rect())

func _draw() -> void:
	var a := clampf(_zeit / HERAUS, 0.0, 1.0) * (1.0 - clampf((_zeit - BLEIBT) / HEIM, 0.0, 1.0))
	if a <= 0.0:
		return
	var m := size * Vector2(0.5, 0.44)
	var schein := Thema.bild("tafeln/schein")
	var g := Vector2(640.0, 430.0)
	draw_texture_rect(schein, Rect2(m + Vector2(0, 50) - g, g * 2.0), false, Color(Thema.UMRISS, 0.96 * a))
	draw_texture_rect(schein, Rect2(m + Vector2(0, 50) - g * 0.8, g * 1.6), false, Color(Thema.UMRISS, 0.7 * a))
	var band := Vector2(400.0, 120.0) # dichter hinter der Schrift
	draw_texture_rect(schein, Rect2(m + Vector2(0, 185) - band, band * 2.0), false, Color(Thema.UMRISS, 0.9 * a))
	var hell := (0.42 if Bewegung.blitze else 0.2) * a
	for i in 12:
		var w := TAU * i / 12.0 + _zeit * 0.5
		var b := 0.10 + 0.04 * sin(i * 2.1)
		var lang := 330.0 + 40.0 * sin(i * 1.7 + _zeit * 2.0)
		var f := Color(Thema.GOLD, hell)
		draw_polygon(PackedVector2Array([m, m + Vector2.from_angle(w - b) * lang * a, m + Vector2.from_angle(w + b) * lang * a]), PackedColorArray([f, Color(f, 0.0), Color(f, 0.0)]))
