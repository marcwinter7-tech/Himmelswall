extends Control
## Fadenkreuz je Waffe: Spannkreis beim Bogen, Streuung und Nachladen bei der Pistole, dazu Zeichen für Treffer und Schwachstellen.

const Werte := preload("res://src/daten/werte.gd")
const Waffe := preload("res://src/logik/waffe.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")

var _sitzung: Node
var _spieler: Node
var _waffe: RefCounted
var _treffer := 0.0
var _schwach := 0.0
var _besiegt := 0.0
var _voll := 0.0 ## kurzer Blitz, wenn der Bogen voll gespannt ist
var _weite := 12.0
var _helfen := 0.0

func einrichten(sitzung: Node, spieler: Node) -> void:
	_sitzung = sitzung
	_spieler = spieler
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if spieler and spieler.has_signal("treffer_gelandet"):
		spieler.treffer_gelandet.connect(getroffen)
	sitzung.ereignis.connect(func(name: String, werte: Array) -> void:
		if name == "besiegt" and werte[3] == _sitzung.ich:
			_besiegt = 1.0)

func getroffen(schwach: bool) -> void:
	if schwach:
		_schwach = 1.0
	else:
		_treffer = 1.0

func zeigen(delta: float, w: RefCounted) -> void:
	var vorher: float = _waffe.ladung if _waffe else 0.0
	_waffe = w
	_treffer = maxf(0.0, _treffer - delta * 4.5)
	_schwach = maxf(0.0, _schwach - delta * 3.2)
	_besiegt = maxf(0.0, _besiegt - delta * 2.8)
	_voll = maxf(0.0, _voll - delta * 4.0)
	_helfen = float(_spieler.get("helfen")) if _spieler and "helfen" in _spieler else 0.0
	if w and w.art == "jagdbogen" and w.ladung >= 0.995 and vorher < 0.995:
		_voll = 1.0
	if w:
		var grad: float = _spieler.streuung() if _spieler and _spieler.has_method("streuung") else Waffe.streuung(w.art, w.ladung, false, _sitzung.team)
		_weite = lerpf(_weite, 7.0 + grad * 9.0, minf(1.0, delta * 14.0))
	queue_redraw()

func _draw() -> void:
	if _waffe == null:
		return
	var m := size * 0.5
	if Werte.WAFFEN[_waffe.art].has("spannen"):
		_bogen(m)
	else:
		_pistole(m)
	if _helfen > 0.0:
		_ring(m, 46.0, _helfen, Thema.gut(), 9.0)
	if _treffer > 0.0:
		_kreuz(m, 11.0 + 5.0 * _treffer, 11.0, Color(1, 1, 1, _treffer), 3.6)
	if _schwach > 0.0:
		var f := Thema.schwach()
		f.a = minf(1.0, _schwach * 1.6)
		_kreuz(m, 13.0 + 7.0 * _schwach, 16.0, f, 5.5)
		# Raute zusätzlich, damit es nicht nur an der Farbe hängt
		var r := 30.0 + 12.0 * (1.0 - _schwach)
		var p := PackedVector2Array([m + Vector2(0, -r), m + Vector2(r, 0), m + Vector2(0, r), m + Vector2(-r, 0), m + Vector2(0, -r)])
		draw_polyline(p, Color(Thema.UMRISS, f.a * 0.7), 6.0, true)
		draw_polyline(p, f, 3.0, true)
	if _besiegt > 0.0:
		draw_arc(m, 26.0 + 26.0 * (1.0 - _besiegt), 0.0, TAU, 40, Color(Thema.GOLD, _besiegt), 4.0 * _besiegt + 1.0, true)

func _punkt(m: Vector2) -> void:
	draw_circle(m, 4.6, Color(Thema.UMRISS, 0.8), true, -1.0, true)
	draw_circle(m, 2.6, Color.WHITE, true, -1.0, true)

func _strich(a: Vector2, b: Vector2, f: Color, dick := 3.0) -> void:
	var r := (b - a).normalized() * 1.6
	draw_line(a - r, b + r, Color(Thema.UMRISS, 0.75 * f.a), dick + 3.4, true)
	draw_line(a, b, f, dick, true)

func _kreuz(m: Vector2, ab: float, lang: float, f: Color, dick: float) -> void:
	for i in 4:
		var r := Vector2.from_angle(PI * 0.25 + PI * 0.5 * i)
		_strich(m + r * ab, m + r * (ab + lang), f, dick)

func _ring(m: Vector2, r: float, wie_viel: float, f: Color, dick := 6.0) -> void:
	draw_arc(m, r, 0.0, TAU, 56, Color(Thema.UMRISS, 0.45), dick + 3.0, true)
	if wie_viel > 0.0:
		draw_arc(m, r, -PI * 0.5, -PI * 0.5 + TAU * wie_viel, 56, f, dick - 1.0, true)

func _bogen(m: Vector2) -> void:
	var l: float = _waffe.ladung
	_punkt(m)
	var weit := lerpf(24.0, 13.0, l)
	for s: float in [-1.0, 1.0]:
		_strich(m + Vector2(s * weit, 0), m + Vector2(s * (weit + 10.0), 0), Color(1, 1, 1, 0.95))
	_strich(m + Vector2(0, weit * 0.8), m + Vector2(0, weit * 0.8 + 14.0), Color(1, 1, 1, 0.95))
	if l > 0.01:
		var reicht: bool = l >= Werte.WAFFEN[_waffe.art].ladung_min
		var f := Thema.GOLD if l >= 0.995 else (Thema.CREME if reicht else Color(1, 1, 1, 0.5))
		_ring(m, 40.0 + 5.0 * _voll, l, f, 6.0 + 3.0 * _voll)

func _pistole(m: Vector2) -> void:
	_punkt(m)
	var laedt: bool = _waffe.laden_rest > 0.0
	var f := Color(1, 1, 1, 0.35 if laedt else 0.95)
	for i in 4:
		var r := Vector2.from_angle(PI * 0.5 * i)
		_strich(m + r * _weite, m + r * (_weite + 11.0), f)
	if laedt:
		_ring(m, 38.0, 1.0 - _waffe.laden_rest / maxf(_waffe.laden_dauer, 0.01), Thema.MESSING, 6.0)
