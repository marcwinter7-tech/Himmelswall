extends Control
## Roter Rand bei Treffern und das verschwommene Bild, wenn man benommen ist.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const HOCH := 0.64 ## unter dem Fadenkreuz, über den Hinweisen, weg von den Ansagen

var _sitzung: Node
var _einstellungen: RefCounted
var _rot := 0.0
var _zeit := 0.0
var _text: Label

func einrichten(sitzung: Node, einstellungen: RefCounted) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text = Bauteile.titel("Benommen!", 54, Color("#d9c2ff"))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.anchor_left = 0.5
	_text.anchor_right = 0.5
	_text.anchor_top = HOCH
	_text.anchor_bottom = HOCH
	_text.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_text)
	sitzung.ereignis.connect(func(name: String, werte: Array) -> void:
		if name == "getroffen" and werte[0] == _sitzung.ich:
			_rot = 0.55 + 0.25 * werte[1])

func zeigen(delta: float) -> void:
	_zeit += delta
	_rot = maxf(0.0, _rot - delta * 0.9)
	var b: float = _sitzung.spieler.get(_sitzung.ich, {}).get("benommen", 0.0)
	_text.visible = b > 0.0
	if b > 0.0:
		_text.text = "Benommen!  %d" % ceili(b)
	queue_redraw()

func _draw() -> void:
	var rand := Thema.bild("tafeln/rand")
	var ganz := Rect2(Vector2.ZERO, size)
	if _rot > 0.0:
		draw_texture_rect(rand, ganz, false, Color(Thema.gefahr(), clampf(_rot, 0.0, 0.9)))
	var b: float = _sitzung.spieler.get(_sitzung.ich, {}).get("benommen", 0.0)
	if b <= 0.0:
		return
	var st := clampf(b / 0.6, 0.0, 1.0)
	draw_rect(ganz, Color(0.10, 0.05, 0.20, 0.34 * st))
	# Zwei gegeneinander schwankende Ränder lassen das Bild taumeln
	for i in 2:
		var w := _zeit * (1.7 if i == 0 else -1.3)
		var r := ganz.grow(60.0)
		r.position += Vector2(cos(w), sin(w * 1.3)) * 48.0
		draw_texture_rect(rand, r, false, Color(0.42, 0.26, 0.72, 0.62 * st))
	var stern := Thema.symbol("stern")
	for i in 6:
		var w := _zeit * 2.4 + TAU * i / 6.0
		var p := Vector2(size.x * 0.5 + cos(w) * 220.0, size.y * HOCH - 34.0 + sin(w) * 34.0)
		var g := 40.0 + 12.0 * sin(w)
		draw_texture_rect(stern, Rect2(p - Vector2(g, g) * 0.5, Vector2(g, g)), false, Color(1, 1, 1, st * (0.65 + 0.35 * sin(w))))
