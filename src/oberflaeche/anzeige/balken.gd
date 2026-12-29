extends Control
## Balken im Messingrahmen: Mauerkraft, Anführer, Ziel. Verlorenes läuft hell hinterher.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")

var anteil := 1.0: ## 0 bis 1
	set(w):
		w = clampf(w, 0.0, 1.0)
		if absf(w - anteil) > 0.0004:
			anteil = w
			queue_redraw()
var farbe := Thema.MESSING:
	set(f):
		if f != farbe:
			farbe = f
			queue_redraw()
var klein := false
var nachlauf := true
var _hinten := 1.0
var _fuellung: StyleBoxTexture
var _spur: StyleBoxTexture

func _init(breite := 300.0, hoehe := 34.0, schmal := false) -> void:
	klein = schmal
	custom_minimum_size = Vector2(breite, hoehe)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuellung = Thema.rahmen("fuellung_klein" if schmal else "fuellung").duplicate()
	_spur = _fuellung.duplicate()

func _process(delta: float) -> void:
	if not nachlauf or _hinten < anteil:
		_hinten = anteil
	elif _hinten > anteil:
		_hinten = maxf(anteil, _hinten - delta * maxf(0.12, (_hinten - anteil) * 2.5))
		queue_redraw()

func _draw() -> void:
	draw_style_box(Thema.rahmen("balken_klein" if klein else "balken"), Rect2(Vector2.ZERO, size))
	var r := 3.0 if klein else 9.0
	var innen := Rect2(Vector2(r, r), size - Vector2(r, r) * 2.0)
	if nachlauf and _hinten > anteil + 0.001:
		_spur.modulate_color = Color("#fff3d8")
		_streifen(innen, _hinten, _spur)
	_fuellung.modulate_color = farbe
	_streifen(innen, anteil, _fuellung)

func _streifen(innen: Rect2, w: float, stil: StyleBoxTexture) -> void:
	if w <= 0.0:
		return
	var b := maxf(innen.size.x * w, stil.texture_margin_left * 2.0)
	draw_style_box(stil, Rect2(innen.position, Vector2(b, innen.size.y)))
