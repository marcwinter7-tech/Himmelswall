extends CanvasLayer
## Die große Zahl nach dem Hochbau ("Stockwerk 2") und der Hinweis zum Überspringen.

const SCHRIFT := preload("res://assets/schrift/Skranji-Bold.ttf")

var _titel := Label.new()
var _unten := Label.new()
var _hinweis := Label.new()
var _lauf: Tween

func _ready() -> void:
	layer = 1 # wie die Anzeige, also unter den Menüs. Die Welt steht im Baum vor der Anzeige, darum liegt die Anzeige darüber.
	for l: Label in [_titel, _unten, _hinweis]:
		l.add_theme_font_override("font", SCHRIFT)
		l.add_theme_color_override("font_outline_color", Color("#1a1221"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.visible = false
		add_child(l)
	_titel.add_theme_font_size_override("font_size", 150)
	_titel.add_theme_constant_override("outline_size", 26)
	_titel.add_theme_color_override("font_color", Color("#ffd35a"))
	_titel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_unten.add_theme_font_size_override("font_size", 40)
	_unten.add_theme_constant_override("outline_size", 12)
	_unten.add_theme_color_override("font_color", Color("#f9eed8"))
	_hinweis.add_theme_font_size_override("font_size", 24)
	_hinweis.add_theme_constant_override("outline_size", 8)
	_hinweis.add_theme_color_override("font_color", Color("#f9eed8"))
	_hinweis.text = "Leertaste: überspringen"

func _legen() -> void:
	var g := get_viewport().get_visible_rect().size
	_titel.size = Vector2(g.x, 190.0)
	_titel.position = Vector2(0.0, g.y * 0.16)
	_titel.pivot_offset = _titel.size / 2.0
	_unten.size = Vector2(g.x, 50.0)
	_unten.position = Vector2(0.0, g.y * 0.16 + 180.0)
	_hinweis.size = Vector2(360.0, 30.0)
	_hinweis.position = Vector2(g.x - 390.0, g.y - 60.0)

## Die Zahl schlägt groß ein, bleibt kurz stehen und verblasst
func zeigen(stock: int, dauer := 2.9) -> void:
	if not is_inside_tree():
		return
	_legen()
	_titel.text = "Stockwerk %d" % stock
	_unten.text = "Eure Mauer wächst"
	if _lauf:
		_lauf.kill()
	for l: Label in [_titel, _unten]:
		l.visible = true
		l.modulate.a = 0.0
	_titel.scale = Vector2.ONE * 1.9
	_lauf = create_tween()
	_lauf.set_parallel()
	_lauf.tween_property(_titel, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lauf.tween_property(_titel, "modulate:a", 1.0, 0.14)
	_lauf.tween_property(_unten, "modulate:a", 1.0, 0.4).set_delay(0.35)
	_lauf.tween_property(_titel, "modulate:a", 0.0, 0.6).set_delay(dauer - 0.6)
	_lauf.tween_property(_unten, "modulate:a", 0.0, 0.5).set_delay(dauer - 0.7)
	_lauf.chain().tween_callback(func() -> void:
		_titel.visible = false
		_unten.visible = false)

## Die Zahl ist noch zu sehen
func steht() -> bool:
	return _titel.visible

func hinweis(an: bool) -> void:
	if not is_inside_tree():
		return
	_legen()
	_hinweis.visible = an
