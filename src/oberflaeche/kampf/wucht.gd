extends Node3D
## Wie Treffer, Tod und Einschläge aussehen: Stein splittert, Schiefer zerspringt in Platten, Lehm klatscht in Klumpen.
## Kleines bleibt klein, Großes wird groß und langsam. Entscheidet nichts, bekommt Ort, Richtung und Stärke gesagt.

signal beben(staerke: float, dauer: float)

const Teilchen := preload("res://src/oberflaeche/kampf/teilchen.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")
const KNALL := preload("res://assets/shader/knall.gdshader")

const STEIN := [Color("#a39a8d"), Color("#8f8a86"), Color("#6d6872")]
const MOOS := [Color("#6fae3a"), Color("#a5cf4d"), Color("#3f7a34")]
const LEHM := [Color("#b07150"), Color("#8a4f3d"), Color("#c08a4a")]
const SCHIEFER := [Color("#4e5468"), Color("#5f667c"), Color("#767e98")]
const MESSING := [Color("#d9a441"), Color("#c98f3c")]
const STAUB := [Color("#e8dcc2"), Color("#d6c6a4"), Color("#cbb994")]
const STAUB_LEHM := [Color("#d8b797"), Color("#c49c7c"), Color("#e2cbb0")]
const STAUB_SCHIEFER := [Color("#b9bccb"), Color("#a3a7ba"), Color("#cfd0d8")]
const RAUCH := [Color("#6a5a5e"), Color("#7d6a66"), Color("#574a55")]
const GLUT := [Color("#ff7208"), Color("#ffb02e"), Color("#ffdf7a")]
const KRISTALL := [Color("#ff7208"), Color("#ff8a14"), Color("#ffae2b")]
const KALT := [Color("#cfd6ea"), Color("#9fb0dc"), Color("#ffffff")]
const ORANGE := Color("#ff9a1f")
const HELL := Color("#ffe9b0")

## stein, staub: Farben. pelz: was sonst wegfliegt. platt: Dicke der Stücke. schwer: Fall
const STOFF := {
	"stein": {"stein": STEIN, "staub": STAUB, "pelz": MOOS, "platt": 0.8, "schwer": 17.0},
	"schiefer": {"stein": SCHIEFER, "staub": STAUB_SCHIEFER, "pelz": MOOS, "platt": 0.3, "schwer": 19.0},
	"lehm": {"stein": LEHM, "staub": STAUB_LEHM, "pelz": LEHM, "platt": 0.9, "schwer": 21.0},
}
const MATERIAL := {"laeufer": "stein", "panzerling": "schiefer", "werfer": "lehm", "anfuehrer1": "stein", "anfuehrer2": "stein", "anfuehrer3": "stein"}
const GROESSE := {"laeufer": 1.0, "panzerling": 1.45, "werfer": 1.6, "anfuehrer1": 3.0, "anfuehrer2": 3.6, "anfuehrer3": 4.4}
const KNALLE := 16

var teilchen: Teilchen
var blitze := true
var auge := Vector3(0, 1.7, 2.6) ## Kamera: Fernes wird etwas gröber gezeichnet, dafür mit weniger Teilen
var _knalle: Array[Dictionary] = []
var _spaeter: Array = [] ## [Zeit, Callable]
var _beben_ruhe := 0.0

func _init() -> void:
	teilchen = Teilchen.new()
	teilchen.gelandet.connect(_gelandet)
	add_child(teilchen)
	var kugel := SphereMesh.new()
	kugel.radius = 0.5
	kugel.height = 1.0
	kugel.radial_segments = 24
	kugel.rings = 12
	var stoff := ShaderMaterial.new()
	stoff.shader = KNALL
	for i in KNALLE:
		var m := MeshInstance3D.new()
		m.mesh = kugel
		m.material_override = stoff
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_knalle.append({"knoten": m, "alter": 9.0, "dauer": 1.0, "groesse": 1.0})

func schritt(delta: float) -> void:
	_beben_ruhe -= delta
	teilchen.schritt(delta)
	for i in range(_spaeter.size() - 1, -1, -1):
		_spaeter[i][0] -= delta
		if _spaeter[i][0] <= 0.0:
			var was: Callable = _spaeter[i][1]
			_spaeter.remove_at(i)
			was.call()
	for k in _knalle:
		if k.alter < k.dauer:
			k.alter += delta
			var t: float = clampf(k.alter / k.dauer, 0.0, 1.0)
			k.knoten.visible = t < 1.0
			k.knoten.set_instance_shader_parameter("t", t)
			k.knoten.scale = Vector3.ONE * k.groesse * (0.35 + 0.65 * (1.0 - pow(1.0 - t, 3.0)))

## Läuft mit der Spielzeit, steht also in der Pause still
func spaeter(sekunden: float, was: Callable) -> void:
	_spaeter.append([sekunden, was])

func alles_weg() -> void:
	_spaeter.clear()
	teilchen.alles_weg()

func knall(ort: Vector3, groesse: float, dauer: float, farbe: Color) -> void:
	var k: Dictionary = _knalle[0]
	for x in _knalle:
		if x.alter - x.dauer > k.alter - k.dauer:
			k = x
	k.alter = 0.0
	k.dauer = dauer
	k.groesse = groesse
	k.knoten.position = ort
	k.knoten.rotation = Vector3(randf(), randf(), randf()) * TAU
	k.knoten.set_instance_shader_parameter("farbe", Vector3(farbe.r, farbe.g, farbe.b))
	k.knoten.set_instance_shader_parameter("hell", 1.0 if blitze else 0.12)

## Weit weg: Stücke größer, damit man sie noch sieht
func _fern(ort: Vector3) -> float:
	return clampf(ort.distance_to(auge) / 55.0, 1.0, 2.2)

## Eine zufällige Richtung in einem Kegel um r. weit 0 = genau r, 1 = Halbkugel
func _kegel(r: Vector3, weit: float) -> Vector3:
	return (r + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * weit).normalized()

func _stueck(s: Dictionary, g: float) -> Vector3:
	return Vector3(g * randf_range(0.75, 1.25), g * s.platt * randf_range(0.7, 1.2), g * randf_range(0.75, 1.25))

func _boden(ort: Vector3) -> Vector3:
	return Vector3(ort.x, Gelaende.boden(ort.x, minf(ort.z, 0.0), teilchen.hoehe), ort.z)

# --- Treffer ---

## hin: vom Schützen in den Körper hinein. kraft: 1 = guter Bogenschuss
func treffer(art: String, wie: String, ort: Vector3, hin: Vector3, kraft: float) -> void:
	var stoff: String = MATERIAL[art]
	var s: Dictionary = STOFF[stoff]
	var f := _fern(ort)
	var viel := kraft / f # fern: weniger, aber größere Teile
	var gr := sqrt(float(GROESSE[art]))
	var raus := (-hin + Vector3(0, 0.45, 0)).normalized() # zurück zum Schützen und etwas nach oben
	match wie:
		"schwach":
			teilchen.zeichen(0, ort, 2.5 * gr * f * lerpf(0.8, 1.0, kraft), 0.17, ORANGE)
			teilchen.zeichen(1, ort, 3.6 * gr * f, 0.30, HELL)
			for i in teilchen.zahl(6.0 * viel):
				var r := _kegel(raus, 0.9)
				teilchen.neu("kristall", ort + r * 0.2, r * randf_range(5.0, 10.0), Vector3(0.7, 0.8, 0.7) * randf_range(0.5, 1.0) * gr * f, randf_range(1.0, 1.6), KRISTALL.pick_random(), 0.9, 17.0, 14.0)
			for i in teilchen.zahl(8.0 * viel):
				var r := _kegel(raus, 1.1)
				teilchen.neu("funke", ort, r * randf_range(9.0, 17.0), Vector3.ONE * 0.34 * f, randf_range(0.25, 0.5), GLUT.pick_random(), 1.0, 9.0, 0.0)
		"front":
			# Abgeprallt: kaltes Klirren, die Funken spritzen zur Seite, vom Stein löst sich nichts
			teilchen.zeichen(0, ort, 0.8 * f, 0.10, KALT[1])
			for i in teilchen.zahl(6.0 * viel):
				var r := (_kegel(raus, 0.5) + hin.cross(Vector3.UP).normalized() * randf_range(-1.4, 1.4)).normalized()
				teilchen.neu("funke", ort, r * randf_range(7.0, 14.0), Vector3.ONE * 0.24 * f, randf_range(0.15, 0.32), KALT.pick_random(), 1.0, 12.0, 0.0)
		"explosion":
			for i in teilchen.zahl(4.0 * viel):
				var r := _kegel(Vector3.UP, 0.9)
				teilchen.neu("splitter", ort + r * 0.6, r * randf_range(5.0, 9.0), _stueck(s, 0.42 * f), 1.4, s.stein.pick_random(), 0.0, s.schwer, 11.0)
		_:
			var klein := 0.7 if wie == "turm" else 1.0
			if stoff == "lehm":
				# Klatscht: dicke Klumpen, die schnell fallen, und feuchter Staub statt Funken
				teilchen.zeichen(1, ort, 1.3 * klein * f, 0.16, STAUB_LEHM[2])
			else:
				teilchen.zeichen(0, ort, 1.25 * klein * f * lerpf(0.7, 1.0, kraft), 0.10, HELL if stoff == "stein" else KALT[0])
			for i in teilchen.zahl(6.0 * viel * klein):
				var r := _kegel(raus, 0.7 if stoff != "lehm" else 0.95)
				teilchen.neu("splitter", ort + r * 0.15, r * randf_range(3.5, 9.0) * (0.75 if stoff == "lehm" else 1.0), _stueck(s, randf_range(0.18, 0.42) * (1.35 if stoff == "lehm" else 1.0) * f * klein), randf_range(1.2, 1.9), s.stein.pick_random(), 0.0, s.schwer, 12.0)
			if stoff == "schiefer":
				for i in teilchen.zahl(3.0 * viel):
					teilchen.neu("funke", ort, _kegel(raus, 0.8) * randf_range(7.0, 12.0), Vector3.ONE * 0.22 * f, 0.25, KALT.pick_random(), 1.0, 9.0, 0.0)
			elif stoff == "stein":
				for i in teilchen.zahl(4.0 * viel * klein):
					var r := _kegel(raus, 0.9)
					teilchen.neu("blatt", ort + r * 0.2, r * randf_range(4.0, 8.0), Vector3.ONE * randf_range(0.3, 0.6) * f, randf_range(1.0, 1.9), MOOS.pick_random(), 0.0, 5.0, 9.0)
			teilchen.staub(ort + raus * 0.2, raus * 2.6, 0.55 * klein * f * lerpf(0.7, 1.0, kraft), 0.5, s.staub.pick_random())

# --- Tod ---

## Bis der Körper platzt: Risse leuchten, Krümel rieseln. anteil 0..1, wie weit er schon ist
func stirbt(art: String, mitte: Vector3, anteil: float) -> void:
	var g: float = GROESSE[art]
	if g < 2.5:
		return
	var r := _kegel(Vector3(0, 0.2, 0), 1.0)
	var ort := mitte + r * g * 0.75
	teilchen.neu("funke", ort, r * lerpf(5.0, 16.0, anteil), Vector3.ONE * lerpf(0.4, 0.9, anteil), 0.45, GLUT.pick_random(), 1.0, 4.0, 0.0)
	if randf() < 0.45 * teilchen.menge:
		teilchen.neu("splitter", ort, r * 3.0, _stueck(STOFF.stein, randf_range(0.4, 0.8)), 1.6, STEIN.pick_random(), 0.0, 13.0, 7.0)
	if blitze and randf() < 0.10 + 0.25 * anteil:
		teilchen.zeichen(0, ort, g * lerpf(0.4, 0.8, anteil), 0.12, ORANGE)

## Der Körper zerplatzt. hin: Richtung des letzten Schusses, die Trümmer fliegen vor allem dorthin
func platzt(art: String, m: Vector3, wie: String, hin: Vector3) -> void:
	var g: float = GROESSE[art]
	var s: Dictionary = STOFF[MATERIAL[art]]
	var riese := g > 2.5
	var f := _fern(m) if not riese else 1.0
	var viel := 1.0 / sqrt(f)
	var schwer: float = s.schwer if not riese else 11.5 # Großes fällt scheinbar langsamer
	var schub := Vector3(hin.x, 0.0, hin.z) * 0.55 + Vector3(0, 0.55, 0)
	match wie:
		"schwach": schub = Vector3(hin.x, 0.0, hin.z) * 0.25 + Vector3(0, 0.9, 0) # von oben aufgesprengt
		"explosion": schub = Vector3(0, 1.0, 0)
	var wucht := 6.0 + 1.9 * g
	# Große Stücke mit Umrisslinie, die auf der Wiese liegen bleiben
	for i in teilchen.zahl((11.0 if not riese else 16.0) * viel):
		var r := _kegel(schub, 0.85)
		var gross := randf_range(0.55, 1.0) * (1.0 if i > 1 else 1.35)
		var farbe: Color = s.stein.pick_random() if i % 4 != 3 else s.pelz.pick_random()
		teilchen.neu("brocken", m + r * g * 0.45, r * wucht * lerpf(1.15, 0.75, gross - 0.4), _stueck(s, gross * (1.25 if not riese else 1.05) * g * lerpf(1.0, f, 0.5)), randf_range(2.4, 3.4) + (1.4 if riese else 0.0), farbe, 0.0, schwer, 7.0 / sqrt(g))
	# Kleinkram: schnell, weit gestreut
	for i in teilchen.zahl((12.0 if not riese else 34.0) * viel):
		var r := _kegel(schub, 1.2)
		teilchen.neu("splitter", m + r * g * 0.5, r * wucht * randf_range(0.7, 1.5), _stueck(s, randf_range(0.18, 0.42) * sqrt(g) * f), randf_range(1.6, 2.6), s.stein.pick_random(), 0.0, schwer, 13.0)
	if MATERIAL[art] != "lehm":
		for i in teilchen.zahl((9.0 if not riese else 40.0) * viel):
			var r := _kegel(schub, 1.3)
			teilchen.neu("blatt", m + r * g * 0.6, r * randf_range(5.0, 11.0) * sqrt(g), Vector3.ONE * randf_range(0.4, 0.8) * sqrt(g) * f, randf_range(1.6, 3.0), MOOS.pick_random(), 0.0, 5.0, 9.0)
	# Der Himmelssplitter zerspringt immer mit, bei Treffern auf ihn ist er die Hauptsache
	for i in teilchen.zahl((3.0 if wie != "schwach" else 9.0) * (1.0 if not riese else 1.8) * viel):
		var r := _kegel(Vector3(0, 1, 0), 0.75)
		teilchen.neu("kristall", m + Vector3(0, g * 0.6, 0), r * randf_range(6.0, 12.0) * sqrt(g), Vector3(0.8, 0.95, 0.8) * randf_range(0.6, 1.1) * sqrt(g) * f, randf_range(1.6, 2.6), KRISTALL.pick_random(), 0.9, schwer, 12.0)
	# Staub: ein Stoß aus der Mitte und ein flacher Kranz am Boden
	for i in teilchen.zahl(5.0 if not riese else 6.0):
		var r := _kegel(schub, 1.0)
		teilchen.staub(m + r * g * 0.4, r * (4.6 if not riese else 3.2) * sqrt(g), (1.35 if not riese else 1.15) * g * randf_range(0.6, 1.0), randf_range(0.6, 0.95) * sqrt(g), s.staub.pick_random())
	bodenwelle(m, 8.0 if not riese else 16.0, 5.0 * sqrt(g), (0.8 if not riese else 0.62) * g, 0.75 * sqrt(g), s.staub)
	var farbe := ORANGE if wie == "schwach" else HELL
	teilchen.zeichen(0, m, 3.4 * g * f, 0.16 if not riese else 0.26, farbe)
	teilchen.zeichen(1, m, 5.0 * g * f, 0.32 if not riese else 0.6, HELL)
	knall(m, 2.3 * g, 0.22 if not riese else 0.3, farbe)
	for i in teilchen.zahl((5.0 if wie != "schwach" else 10.0) * (1.0 if not riese else 3.0) * viel):
		var r := _kegel(schub, 1.2)
		teilchen.neu("funke", m, r * randf_range(9.0, 19.0) * sqrt(g), Vector3.ONE * 0.36 * sqrt(g) * f, randf_range(0.3, 0.6) * sqrt(g), GLUT.pick_random(), 1.0, 8.0, 0.0)
	if riese:
		_finale(m, g)

## Nachspiel für Anführer: zweite Welle am Boden, eine Säule aus Licht und Glut, die langsam aufsteigt
func _finale(m: Vector3, g: float) -> void:
	beben.emit(1.0, 0.8)
	spaeter(0.12, func() -> void:
		teilchen.zeichen(1, m, 6.5 * g, 0.55, ORANGE)
		knall(m + Vector3(0, g * 0.5, 0), 3.2 * g, 0.3, Color(1.0, 0.5, 0.1)))
	spaeter(0.22, func() -> void: bodenwelle(m, 22.0, 13.0, 0.5 * g, 1.7, STAUB))
	for i in teilchen.zahl(26.0):
		var a := randf() * TAU
		var weit := randf_range(0.2, 1.3) * g
		teilchen.neu("funke", _boden(m) + Vector3(cos(a) * weit, randf_range(0.5, 1.6) * g, sin(a) * weit), Vector3(cos(a), randf_range(3.0, 7.0), sin(a)), Vector3.ONE * randf_range(0.4, 0.8), randf_range(1.4, 2.8), GLUT.pick_random(), 1.0, -5.0, 0.0, randf_range(0.1, 0.7))

## Flacher Kranz aus Staub, der über die Wiese nach außen läuft
func bodenwelle(m: Vector3, zahl: float, tempo: float, groesse: float, dauer: float, farben: Array) -> void:
	var n := teilchen.zahl(zahl)
	var start := randf() * TAU
	for i in n:
		var a := start + TAU * (i + randf_range(-0.25, 0.25)) / n
		var r := Vector3(cos(a), 0.0, sin(a))
		var p := _boden(m + r * groesse * 0.6) if m.z < 0.0 else Vector3(m.x + r.x * groesse * 0.6, 0.03, m.z + r.z * groesse * 0.6)
		teilchen.staub(p + Vector3(0, groesse * 0.35, 0), r * tempo * randf_range(0.85, 1.2) + Vector3(0, 0.4, 0), groesse * randf_range(0.75, 1.1), dauer * randf_range(0.8, 1.2), farben.pick_random())

## Ein großes Stück schlägt auf der Wiese auf
func _gelandet(ort: Vector3, groesse: float) -> void:
	var n := 1.0 if groesse < 1.6 else 3.0
	for i in teilchen.zahl(n):
		var a := randf() * TAU
		teilchen.staub(ort + Vector3(0, 0.2, 0), Vector3(cos(a), 0.5, sin(a)) * (1.0 + groesse), groesse * randf_range(0.5, 0.8), 0.45 + 0.15 * groesse, STAUB.pick_random())
	if groesse > 1.6:
		for i in teilchen.zahl(3.0):
			teilchen.neu("splitter", ort + Vector3(0, 0.2, 0), _kegel(Vector3.UP, 0.8) * randf_range(3.0, 6.0), Vector3.ONE * randf_range(0.2, 0.4), 1.2, STEIN.pick_random(), 0.0, 15.0)
	# Nur die größten Trümmer sind zu spüren, und nie mehrere dicht hintereinander
	if groesse > 2.8 and _beben_ruhe <= 0.0 and ort.distance_to(auge) < 70.0:
		_beben_ruhe = 0.9
		beben.emit(0.16, 0.18)

# --- Anderes ---

func explosion(ort: Vector3, radius: float) -> void:
	knall(ort, radius * 1.9, 0.34, Color(1.0, 0.45, 0.08))
	teilchen.zeichen(0, ort, radius * 1.7, 0.14, ORANGE)
	teilchen.zeichen(1, ort, radius * 2.5, 0.34, Color("#ffc45c"))
	for i in teilchen.zahl(5.0):
		var r := _kegel(Vector3.UP, 1.1)
		teilchen.staub(ort + r * radius * 0.25, r * 4.5, radius * randf_range(0.28, 0.42), randf_range(0.7, 1.1), RAUCH.pick_random(), 1.0)
	for i in teilchen.zahl(9.0):
		teilchen.neu("funke", ort, _kegel(Vector3.UP, 1.3) * randf_range(9.0, 19.0), Vector3.ONE * 0.4, randf_range(0.3, 0.6), GLUT.pick_random(), 1.0, 9.0, 0.0)

## Ein geworfener Lehmbrocken klatscht auf den Laufweg
func einschlag(ort: Vector3) -> void:
	var m := ort + Vector3(0, 0.3, 0)
	teilchen.zeichen(1, m, 3.4, 0.28, STAUB_LEHM[2])
	bodenwelle(ort, 9.0, 5.5, 0.62, 0.8, STAUB_LEHM)
	for i in teilchen.zahl(5.0):
		var r := _kegel(Vector3.UP, 0.8)
		teilchen.neu("brocken", m, r * randf_range(3.5, 6.0), _stueck(STOFF.lehm, randf_range(0.3, 0.55)), randf_range(1.6, 2.4), LEHM.pick_random(), 0.0, 18.0, 9.0)
	for i in teilchen.zahl(12.0):
		var r := _kegel(Vector3.UP, 1.1)
		teilchen.neu("splitter", m, r * randf_range(3.0, 8.5), _stueck(STOFF.lehm, randf_range(0.12, 0.28)), randf_range(1.2, 2.0), LEHM.pick_random(), 0.0, 18.0, 12.0)

## Die Felsplatte des Hügelkönigs oder ein Panzer zerspringt: große Platten kippen nach vorn weg
func platte_bricht(m: Vector3, vorn: Vector3) -> void:
	teilchen.zeichen(0, m, 9.0, 0.2, KALT[0])
	teilchen.zeichen(1, m, 13.0, 0.45, HELL)
	for i in teilchen.zahl(9.0):
		var r := _kegel(vorn + Vector3(0, 0.45, 0), 0.75)
		var g := randf_range(1.5, 2.9)
		teilchen.neu("brocken", m + r * 1.4, r * randf_range(6.0, 11.0), Vector3(g, g * 0.24, g * randf_range(0.7, 1.0)), randf_range(3.2, 4.4), SCHIEFER.pick_random(), 0.0, 12.5, 4.5)
	for i in teilchen.zahl(24.0):
		var r := _kegel(vorn + Vector3(0, 0.5, 0), 1.0)
		var g := randf_range(0.35, 0.9)
		teilchen.neu("splitter", m + r * 1.2, r * randf_range(7.0, 16.0), Vector3(g, g * 0.35, g), randf_range(1.8, 2.8), (SCHIEFER if i % 5 != 0 else MESSING).pick_random(), 0.0, 13.0, 11.0)
	for i in teilchen.zahl(14.0):
		teilchen.neu("funke", m, _kegel(vorn, 1.1) * randf_range(12.0, 24.0), Vector3.ONE * 0.6, randf_range(0.3, 0.6), KALT.pick_random(), 1.0, 8.0, 0.0)
	for i in teilchen.zahl(6.0):
		var r := _kegel(vorn, 1.0)
		teilchen.staub(m + r * 1.5, r * 6.0, randf_range(1.4, 2.2), randf_range(0.8, 1.2), STAUB_SCHIEFER.pick_random())

## Ein Brocken steht in Flammen: Funken steigen auf, ab und zu ein Rauchballen
func brennt(ort: Vector3) -> void:
	var p := ort + Vector3(randf_range(-1, 1), randf_range(-0.4, 1.0), randf_range(-0.5, 1)) * 0.9
	teilchen.neu("funke", p, Vector3(randf_range(-0.6, 0.6), randf_range(2.0, 3.5), 0), Vector3.ONE * randf_range(0.25, 0.45), randf_range(0.5, 0.9), GLUT.pick_random(), 1.0, -4.0, 0.0)
	if randf() < 0.3:
		teilchen.staub(p + Vector3(0, 0.8, 0), Vector3(0, 3.0, 0), 0.5, 0.9, RAUCH.pick_random(), 0.7)

## Pfeil oder Kugel im Boden
func boden(ort: Vector3) -> void:
	teilchen.wolke("staub", 1, ort, 0.15, 2.0, 0.7, 0.5, STAUB)
	for i in teilchen.zahl(3.0):
		teilchen.neu("splitter", ort, _kegel(Vector3.UP, 0.6) * randf_range(3.0, 5.5), Vector3.ONE * randf_range(0.12, 0.26), 1.1, [Color("#7a5a3c"), Color("#5f432c"), Color("#6fae3a")].pick_random(), 0.0, 17.0)
