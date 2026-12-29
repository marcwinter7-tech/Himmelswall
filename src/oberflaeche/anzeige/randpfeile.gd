extends Control
## Pfeile am Rand: Brocken an der Mauer und benommene Mitspieler, die gerade nicht im Bild sind.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")

var _sitzung: Node
var _einstellungen: RefCounted
var _zeiger := [] ## [Ort auf dem Schirm, Richtung, Farbe, Symbol, Text]
var _zeit := 0.0

func einrichten(sitzung: Node, einstellungen: RefCounted) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func zeigen(delta: float) -> void:
	_zeit += delta
	var gab := not _zeiger.is_empty()
	_zeiger.clear()
	var k := get_viewport().get_camera_3d()
	if k:
		var summe := Vector3.ZERO
		var n := 0
		for b: RefCounted in _sitzung.brocken.values():
			if b.steht and b.wurf <= 0.0:
				summe += b.mitte()
				n += 1
		if n > 0:
			_zeiger_dazu(k, summe / n, Thema.gefahr(), "brocken", str(n))
		for nr: int in _sitzung.spieler:
			if nr != _sitzung.ich and _sitzung.spieler[nr].benommen > 0.0:
				_zeiger_dazu(k, _sitzung.spieler[nr].ort + Vector3(0, 1.0, 0), Bauteile.spielerfarbe(_einstellungen, nr, _sitzung), "benommen", Bauteile.spielername(nr, _sitzung))
	if gab or not _zeiger.is_empty():
		queue_redraw()

func _zeiger_dazu(k: Camera3D, ort: Vector3, farbe: Color, symbol: String, text: String) -> void:
	var l := k.global_transform.affine_inverse() * ort
	var mitte := size * 0.5
	if l.z < -0.2:
		var p := k.unproject_position(ort)
		if Rect2(Vector2.ZERO, size).grow(-70.0).has_point(p):
			return
	var r := Vector2(l.x, -l.y)
	if l.z > 0.0:
		r.y = absf(r.y) + 0.3 * absf(r.x)
	r = r.normalized() if r.length() > 0.01 else Vector2.DOWN
	# Oben ist Platz für Wellentafel und Ansage, unten bleiben die Hinweise frei
	var rand := size * 0.5 - Vector2(150.0, 160.0 if r.y > 0.0 else 300.0)
	var t := minf(rand.x / maxf(absf(r.x), 0.001), rand.y / maxf(absf(r.y), 0.001))
	_zeiger.append([mitte + r * t, r, farbe, symbol, text])

func _draw() -> void:
	for z: Array in _zeiger:
		var p: Vector2 = z[0]
		var r: Vector2 = z[1]
		var q := r.orthogonal()
		var v := 5.0 * sin(_zeit * 7.0)
		var s := p + r * (62.0 + v)
		var form := PackedVector2Array([s + r * 26.0, s + q * 24.0 - r * 8.0, s - r * 1.0, s - q * 24.0 - r * 8.0])
		var rund := form.duplicate()
		rund.append(form[0])
		draw_polyline(rund, Thema.UMRISS, 9.0, true)
		draw_colored_polygon(form, z[2])
		draw_circle(p, 40.0, Thema.UMRISS, true, -1.0, true)
		draw_circle(p, 36.0, z[2], true, -1.0, true)
		draw_circle(p, 31.0, Color("#33211c"), true, -1.0, true)
		draw_texture_rect(Thema.symbol(z[3]), Rect2(p - Vector2(24, 24), Vector2(48, 48)), false)
		var b := Thema.schrift_fett.get_string_size(z[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var o := p + Vector2(-b * 0.5, 64.0) if r.y < 0.75 else p + Vector2(48.0, 8.0)
		draw_string_outline(Thema.schrift_fett, o, z[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Thema.UMRISS)
		draw_string(Thema.schrift_fett, o, z[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Thema.CREME)
