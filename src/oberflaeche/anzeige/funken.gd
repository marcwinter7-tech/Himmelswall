extends Control
## Alles, was über der Oberfläche fliegt und strahlt: Münzen, Sterne, Steinsplitter, Ringe, Strahlen, Glanz.
## Eine Fläche je Menü oder Anzeige, liegt ganz oben und fängt nie einen Klick ab. Orte sind Bildschirmpunkte dieser Ebene.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const HOECHSTENS := 170 ## Teilchen zugleich, danach weicht das älteste
const SCHWERE := 1500.0
const GOLD := [Color("#ffd35a"), Color("#fff0b0"), Color("#f0a93a")]
const STEIN := [Color("#a39a8d"), Color("#8f8a86"), Color("#c9bfae")]
const TUERKIS := [Color("#6fe8d8"), Color("#d6fff8"), Color("#3fb9c9")]

var _teile: Array[Dictionary] = []
var _formen: Array[Dictionary] = [] ## Ringe, Strahlen, Glanz: {art, ort, weite, farbe, alter, dauer, feld}

## Die Fläche, die zu diesem Bedienteil gehört. Legt sie beim ersten Mal an.
static func holen(c: Control) -> Control:
	var oben := c
	while oben.get_parent() is Control:
		oben = oben.get_parent()
	if oben.has_meta("_funken"):
		return oben.get_meta("_funken")
	var f := new()
	oben.set_meta("_funken", f)
	oben.add_child(f, false, Node.INTERNAL_MODE_BACK)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return f

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

static func mitte(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

# --- Aufrufe ---

## sorte: "muenze", "stern", "skillpunkt", "stein", "licht". weite: Größe der Quelle, wucht: Tempo in Punkten je Sekunde
func spruehen(sorte: String, zahl: int, ort: Vector2, weite: float, wucht: float, groesse: float, dauer: float, farben: Array = GOLD, schwere := SCHWERE) -> void:
	if Bewegung.sparsam:
		zahl = ceili(zahl * 0.5)
	for i in zahl:
		var r := Vector2.from_angle(randf() * TAU)
		var t := r * wucht * randf_range(0.35, 1.0) + Vector2(0.0, -wucht * 0.35 * signf(schwere))
		_neu({"sorte": sorte, "ort": ort + r * weite * randf(), "tempo": t, "schwere": schwere, "groesse": groesse * randf_range(0.65, 1.25), "dauer": dauer * randf_range(0.7, 1.15),
			"farbe": farben.pick_random()})

## Etwas fliegt im Bogen von a nach b und ruft bei jeder Ankunft "da" mit der laufenden Nummer auf
func fliegen(sorte: String, zahl: int, von: Vector2, nach: Vector2, groesse: float, dauer := 0.42, abstand := 0.035, da := Callable()) -> void:
	for i in zahl:
		var quer := (nach - von).orthogonal().normalized() * randf_range(-1.0, 1.0) * minf(150.0, von.distance_to(nach) * 0.28)
		_neu({"sorte": sorte, "ort": von, "von": von, "nach": nach, "bogen": (von + nach) * 0.5 + quer + Vector2(0.0, -46.0), "verzug": abstand * i, "groesse": groesse, "dauer": dauer * randf_range(0.92, 1.08),
			"farbe": Color.WHITE, "da": da.bind(i) if da.is_valid() else Callable()})

## Scherben eines Balkens oder Schilds: Das Feld zerbricht in Stücke, die herunterfallen
func zerbrechen(feld: Rect2, stuecke: int, farbe: Color) -> void:
	var b := feld.size.x / stuecke
	for i in stuecke:
		var schief := [randf_range(-0.3, 0.3) * b, randf_range(-0.3, 0.3) * b]
		var h := feld.size.y * 0.5
		var form := PackedVector2Array([Vector2(-b * 0.5 + schief[0], -h), Vector2(b * 0.5 + schief[1], -h), Vector2(b * 0.5 - schief[1], h), Vector2(-b * 0.5 - schief[0], h)])
		var seite := (i + 0.5) / stuecke - 0.5
		_neu({"sorte": "scherbe", "form": form, "ort": feld.position + Vector2(b * (i + 0.5), h), "tempo": Vector2(seite * 1150.0 + randf_range(-80, 80), randf_range(-520, -260)), "schwere": 1700.0,
			"groesse": 1.0, "dauer": randf_range(0.38, 0.52), "farbe": farbe.lerp(Thema.MESSING, randf() * 0.35), "drehtempo": randf_range(-7, 7), "dreh": 0.0})

func ring(ort: Vector2, weite: float, farbe: Color, dauer := 0.5, dick := 10.0) -> void:
	_form({"art": "ring", "ort": ort, "weite": weite, "farbe": farbe, "dauer": dauer, "dick": dick})

## Weiches Licht, das aufgeht und verlischt
func schein(ort: Vector2, weite: float, farbe: Color, dauer := 0.6) -> void:
	if Bewegung.blitze:
		_form({"art": "schein", "ort": ort, "weite": weite, "farbe": farbe, "dauer": dauer})

## Ein heller Streifen zieht schräg über ein Feld
func glanz(feld: Rect2, dauer := 0.42, staerke := 0.42) -> void:
	if Bewegung.blitze:
		_form({"art": "glanz", "feld": feld, "farbe": Color(1.0, 0.96, 0.82, staerke), "dauer": dauer})

func leeren() -> void:
	_teile.clear()
	_formen.clear()
	queue_redraw()

# --- Rechnen und Malen ---

func _neu(t: Dictionary) -> void:
	t.alter = -float(t.get("verzug", 0.0))
	if not t.has("dreh"):
		t.dreh = randf() * TAU
		t.drehtempo = randf_range(-9.0, 9.0)
	if _teile.size() >= HOECHSTENS:
		var weg: Dictionary = _teile.pop_front()
		if weg.has("da") and (weg.da as Callable).is_valid():
			weg.da.call()
	_teile.append(t)
	set_process(true)

func _form(f: Dictionary) -> void:
	f.alter = 0.0
	if _formen.size() > 14:
		_formen.pop_front()
	_formen.append(f)
	set_process(true)

func _process(delta: float) -> void:
	var angekommen: Array[Callable] = []
	for i in range(_teile.size() - 1, -1, -1):
		var t := _teile[i]
		t.alter += delta
		if t.alter >= t.dauer:
			_teile.remove_at(i)
			if t.has("da") and (t.da as Callable).is_valid():
				angekommen.append(t.da)
			continue
		if t.alter < 0.0:
			continue
		t.dreh += t.drehtempo * delta
		if t.has("nach"):
			var a: float = t.alter / t.dauer
			a = a * a * (1.6 - 0.6 * a) # erst zögern, dann hineinschießen
			t.ort = (t.von as Vector2).lerp(t.bogen, a).lerp((t.bogen as Vector2).lerp(t.nach, a), a)
		else:
			t.tempo.y += t.schwere * delta
			t.tempo *= 1.0 - minf(1.0, 1.1 * delta)
			t.ort += t.tempo * delta
	for i in range(_formen.size() - 1, -1, -1):
		_formen[i].alter += delta
		if _formen[i].alter >= _formen[i].dauer:
			_formen.remove_at(i)
	for a in angekommen:
		a.call()
	queue_redraw()
	if _teile.is_empty() and _formen.is_empty():
		set_process(false)

func _draw() -> void:
	for f in _formen:
		_form_malen(f)
	for t in _teile:
		if t.alter >= 0.0:
			_teil_malen(t)
	draw_set_transform(Vector2.ZERO)

func _form_malen(f: Dictionary) -> void:
	var a: float = f.alter / f.dauer
	var auf := 1.0 - pow(1.0 - a, 3.0)
	var farbe: Color = f.farbe
	match f.art:
		"ring": draw_arc(f.ort, f.weite * (0.15 + 0.85 * auf), 0.0, TAU, 72, Color(farbe, farbe.a * (1.0 - a)), f.dick * (1.0 - a) + 1.0, true)
		"schein":
			var r: float = f.weite * (0.5 + 0.5 * auf)
			draw_texture_rect(Thema.bild("tafeln/schein"), Rect2(f.ort - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(farbe, farbe.a * sin(minf(1.0, a * 1.15 + 0.12) * PI)))
		"glanz":
			var feld: Rect2 = f.feld
			var b := minf(90.0, feld.size.x * 0.3)
			var schraeg := feld.size.y * 0.35
			var x := lerpf(feld.position.x - b - schraeg, feld.end.x + schraeg, a * a * (3.0 - 2.0 * a))
			var band := PackedVector2Array([Vector2(x + schraeg, feld.position.y), Vector2(x + schraeg + b, feld.position.y), Vector2(x + b - schraeg, feld.end.y), Vector2(x - schraeg, feld.end.y)])
			var rand := PackedVector2Array([feld.position, Vector2(feld.end.x, feld.position.y), feld.end, Vector2(feld.position.x, feld.end.y)])
			for p in Geometry2D.intersect_polygons(band, rand):
				if _flaeche(p) > 6.0: # hauchdünne Reste kann Godot nicht füllen
					draw_colored_polygon(p, farbe)

static func _flaeche(p: PackedVector2Array) -> float:
	var f := 0.0
	for i in p.size():
		f += p[i].cross(p[(i + 1) % p.size()])
	return absf(f) * 0.5

func _teil_malen(t: Dictionary) -> void:
	var a: float = t.alter / t.dauer
	var g: float = t.groesse
	var farbe: Color = t.farbe
	if t.has("nach"):
		g *= minf(1.0, a * 6.0) * (1.0 - 0.35 * a)
	else:
		farbe.a *= clampf((1.0 - a) * 3.0, 0.0, 1.0)
		g *= minf(1.0, 0.4 + a * 8.0)
	match t.sorte:
		"muenze": # dreht sich um die eigene Achse, deshalb wird sie schmal und wieder breit
			draw_set_transform(t.ort, 0.25 * sin(t.dreh), Vector2(maxf(0.18, absf(cos(t.dreh * 1.4))), 1.0))
			draw_texture_rect(Thema.symbol("muenze"), Rect2(Vector2(-g, -g) * 0.5, Vector2(g, g)), false, Color(1, 1, 1, farbe.a))
		"stern", "skillpunkt":
			draw_set_transform(t.ort, t.dreh * (0.35 if t.sorte == "stern" else 0.0))
			draw_texture_rect(Thema.symbol(t.sorte), Rect2(Vector2(-g, -g) * 0.5, Vector2(g, g)), false, Color(1, 1, 1, farbe.a) if t.sorte == "skillpunkt" else farbe)
		"licht":
			draw_set_transform(t.ort)
			draw_texture_rect(Thema.bild("tafeln/schein"), Rect2(Vector2(-g, -g), Vector2(g, g) * 2.0), false, farbe)
		"stein", "scherbe":
			draw_set_transform(t.ort, t.dreh)
			var form: PackedVector2Array = t.get("form", PackedVector2Array())
			if form.is_empty():
				form = PackedVector2Array([Vector2(-g, -g * 0.4), Vector2(-g * 0.1, -g * 0.8), Vector2(g * 0.9, -g * 0.3), Vector2(g * 0.6, g * 0.7), Vector2(-g * 0.6, g * 0.6)])
			draw_colored_polygon(form, farbe)
			var rand := form.duplicate() # sonst bekäme die gemerkte Form jedes Bild eine Ecke dazu
			rand.append(form[0])
			draw_polyline(rand, Color(Thema.UMRISS, farbe.a), 3.0, true)
