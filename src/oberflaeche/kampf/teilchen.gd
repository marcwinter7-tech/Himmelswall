extends Node3D
## Alle kleinen fliegenden Dinge aus festen Vorräten: Brocken, Splitter, Kristalle, Moos, Funken, Staub, Sterne und Ringe.
## Hier wird nur der Start festgelegt. Flug, Aufprall, Liegenbleiben und Vergehen rechnet die Grafikkarte
## (assets/shader/teilchenflug.gdshaderinc), so kosten auch viele Teilchen kaum Rechenzeit.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Formen := preload("res://src/oberflaeche/kampf/teilchenformen.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")
const STEIN := preload("res://assets/shader/teilchen.gdshader")
const UMRISS := preload("res://assets/shader/teilchen_umriss.gdshader")
const BLATT := preload("res://assets/shader/blatt.gdshader")
const FUNKE := preload("res://assets/shader/funke.gdshader")
const STAUB := preload("res://assets/shader/staub.gdshader")
const STERN := preload("res://assets/shader/treffstern.gdshader")
const WEIT := AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
## Vorrat je Sorte. bremse: Luftwiderstand, liegt: schlägt auf und bleibt liegen
const SORTEN := {
	"brocken": {"zahl": 110, "stoff": STEIN, "bremse": 0.0, "liegt": true}, ## große Stücke mit Umrisslinie
	"splitter": {"zahl": 260, "stoff": STEIN, "bremse": 0.0, "liegt": true},
	"kristall": {"zahl": 80, "stoff": STEIN, "bremse": 0.0, "liegt": true},
	"blatt": {"zahl": 200, "stoff": BLATT, "bremse": 2.6, "liegt": false},
	"funke": {"zahl": 220, "stoff": FUNKE, "bremse": 1.8, "liegt": false},
	"staub": {"zahl": 170, "stoff": STAUB, "bremse": 2.4, "liegt": false},
	"stern": {"zahl": 48, "stoff": STERN, "bremse": 0.0, "liegt": false},
}

## Ein großes Stück schlägt gleich auf dem Boden auf
signal gelandet(ort: Vector3, groesse: float)

class Vorrat:
	var mm: MultiMesh
	var stoffe: Array[ShaderMaterial] = []
	var ende := PackedFloat32Array() ## wann jeder Platz wieder frei ist
	var zeiger := 0 ## alle Plätze davor sind in diesem Bild sicher belegt
	var reihe: Array = [] ## wenn alles belegt ist: Plätze danach geordnet, wer zuerst vergeht
	var sichtbar := 0
	var uhr := 0.0 ## geht auf 0 zurück, sobald nichts mehr fliegt: Auf älteren Grafikkarten ist sie sonst bald ungenau
	var liegt := false
	var schatten: MultiMeshInstance3D

var menge := 1.0 ## nach Grafikstufe
var hoehe := 17.0
var blitze := true ## Einstellung "Helle Blitze"
var _sorten := {}
var _landungen: Array = [] ## [Sekunden bis dahin, Ort, Größe]

func _init() -> void:
	for s: String in SORTEN:
		var w: Dictionary = SORTEN[s]
		var v := Vorrat.new()
		v.liegt = w.liegt
		v.mm = MultiMesh.new()
		v.mm.transform_format = MultiMesh.TRANSFORM_3D
		v.mm.use_colors = true
		v.mm.use_custom_data = true
		v.mm.mesh = _form(s)
		v.mm.instance_count = w.zahl
		v.mm.visible_instance_count = 0
		v.mm.custom_aabb = WEIT
		v.ende.resize(w.zahl)
		var stoff := _stoff(v, w.stoff, w.bremse)
		if s == "brocken":
			stoff.next_pass = _stoff(v, UMRISS, w.bremse)
		var m := MultiMeshInstance3D.new()
		m.multimesh = v.mm
		m.material_override = stoff
		m.custom_aabb = WEIT
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if s == "brocken" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if s == "stern":
			stoff.render_priority = 3
		v.schatten = m
		add_child(m)
		_sorten[s] = v

func _form(sorte: String) -> Mesh:
	match sorte:
		"brocken": return Modelle.netz("stueck0")
		"splitter": return Formen.splitter()
		"kristall": return Formen.kristall()
		"blatt": return Formen.blatt()
		"funke": return Formen.funke()
		"staub": return Modelle.netz("ballen_klein")
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	return q

func _stoff(v: Vorrat, shader: Shader, bremse: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("bremse", bremse)
	v.stoffe.append(m)
	return m

## Grafikstufe 0 bis 2: weniger Stücke, keine Schatten und keine Linien auf niedrig
func grafik(stufe: int) -> void:
	menge = [0.5, 1.0, 1.25][clampi(stufe, 0, 2)]
	var b: Vorrat = _sorten.brocken
	b.schatten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if stufe > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.stoffe[0].next_pass = b.stoffe[1] if stufe > 0 else null

func zahl(n: float) -> int:
	return maxi(1, roundi(n * menge))

## Ein Stück losschicken. form: Größe je Richtung in Metern, dreh: Umdrehungen als Bogenmaß je Sekunde
func neu(sorte: String, ort: Vector3, tempo: Vector3, form: Vector3, dauer: float, farbe: Color, glut := 0.0, fall := 16.0, dreh := 8.0, warten := 0.0) -> void:
	if not blitze:
		glut *= 0.35
	var v: Vorrat = _sorten[sorte]
	var landung := 0.0
	if v.liegt:
		landung = _landung(ort, tempo, fall)
		if landung > 0.0:
			dauer = maxf(dauer, landung + 0.5)
			if sorte == "brocken" and form.length() > 0.9:
				var p := ort + tempo * landung - Vector3(0, 0.5 * fall * landung * landung, 0)
				if not _auf_krone(ort):
					p.z = minf(p.z, -0.5) # prallt am Mauerfuß ab wie im Shader
				_landungen.append([warten + landung, p, form.length() * 0.6])
	var achse := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() if dreh > 0.0 else Vector3.ZERO
	_setzen(v, Transform3D(Basis(tempo, form, achse * dreh * randf_range(0.4, 1.2)), ort), Color(farbe.r, farbe.g, farbe.b, 1.0 - glut),
		Color(v.uhr + warten, dauer, landung, fall), warten + dauer)

## Zeichen im Moment des Aufpralls. art 0 Stern, 1 Ring
func zeichen(art: int, ort: Vector3, groesse: float, dauer: float, farbe: Color, warten := 0.0) -> void:
	var v: Vorrat = _sorten.stern
	_setzen(v, Transform3D(Basis.IDENTITY, ort), Color(farbe.r, farbe.g, farbe.b, 1.0 if blitze else 0.15),
		Color(v.uhr + warten, dauer, art, groesse if blitze else groesse * 0.8), warten + dauer)

func _setzen(v: Vorrat, t: Transform3D, farbe: Color, eigen: Color, dauer: float) -> void:
	# Den vordersten freien Platz nehmen, damit die Grafikkarte nur so viele zeichnet wie nötig
	var n := v.ende.size()
	var i := v.zeiger
	while i < n and v.ende[i] > v.uhr:
		i += 1
	v.zeiger = i
	if i == n: # alles belegt: das ersetzen, was ohnehin als Nächstes vergeht
		if v.reihe.is_empty():
			v.reihe = range(n)
			v.reihe.sort_custom(func(a: int, b: int) -> bool: return v.ende[a] > v.ende[b])
		i = v.reihe.pop_back()
	v.ende[i] = v.uhr + dauer
	v.mm.set_instance_transform(i, t)
	v.mm.set_instance_color(i, farbe)
	v.mm.set_instance_custom_data(i, eigen)
	if i >= v.sichtbar:
		v.sichtbar = i + 1
		v.mm.visible_instance_count = v.sichtbar

## Sekunden bis zum ersten Aufschlag, 0 heißt: nie in absehbarer Zeit
func _landung(ort: Vector3, tempo: Vector3, fall: float) -> float:
	if fall <= 0.0:
		return 0.0
	if _auf_krone(ort):
		var auf := _faellt(ort.y - 0.03, tempo.y, fall)
		var z := ort.z + tempo.z * auf
		if z > 12.0:
			return 0.0 # über die Dorfseite hinaus: fällt außer Sicht
		if z > 0.0:
			return clampf(auf, 0.02, 6.0)
	var t := 1.0
	for i in 3:
		var p := ort + tempo * t
		var b := Gelaende.boden(p.x, minf(p.z, 0.0), hoehe)
		t = _faellt(ort.y - b, tempo.y, fall)
	return clampf(t, 0.02, 6.0)

func _faellt(tief: float, hoch: float, fall: float) -> float:
	return (hoch + sqrt(maxf(hoch * hoch + 2.0 * fall * maxf(tief, 0.0), 0.0))) / fall

func _auf_krone(ort: Vector3) -> bool:
	return ort.z > 0.0 and ort.y > -3.0

## Viele auf einmal, in alle Richtungen. Für Kleinigkeiten wie Schritte und Erde.
func wolke(sorte: String, wie_viele: float, ort: Vector3, streuung: float, wucht: float, groesse: float, dauer: float, farben: Array, glut := 0.0) -> void:
	for i in zahl(wie_viele):
		var r := Vector3(randf_range(-1, 1), randf_range(-0.2, 1.0), randf_range(-1, 1))
		if sorte == "staub":
			staub(ort + r * streuung, r * wucht * 0.6 + Vector3(0, wucht * 0.15, 0), groesse * randf_range(0.5, 1.0), dauer * randf_range(0.8, 1.3), farben.pick_random())
		else:
			neu(sorte, ort + r * streuung, r * wucht + Vector3(0, wucht * 0.55, 0), Vector3.ONE * groesse * randf_range(0.5, 1.15), dauer * randf_range(0.8, 1.3), farben.pick_random(), glut)

## Ein Staubballen. glut: glüht am Anfang wie der Rauch einer Explosion
func staub(ort: Vector3, tempo: Vector3, groesse: float, dauer: float, farbe: Color, glut := 0.0, warten := 0.0) -> void:
	neu("staub", ort, tempo, Vector3(groesse, glut if blitze else glut * 0.35, 1.0), dauer, farbe, 0.0, -0.5, 0.0, warten)

func schritt(delta: float) -> void:
	delta = minf(delta, 0.05)
	for v: Vorrat in _sorten.values():
		v.uhr += delta
		v.zeiger = 0
		v.reihe.clear()
		var alt := v.sichtbar
		while v.sichtbar > 0 and v.ende[v.sichtbar - 1] <= v.uhr:
			v.sichtbar -= 1
		if v.sichtbar != alt:
			v.mm.visible_instance_count = v.sichtbar
		if v.sichtbar == 0:
			v.uhr = 0.0
			v.ende.fill(0.0)
		for m in v.stoffe:
			m.set_shader_parameter("uhr", v.uhr)
			m.set_shader_parameter("hoehe", hoehe)
	for i in range(_landungen.size() - 1, -1, -1):
		_landungen[i][0] -= delta
		if _landungen[i][0] <= 0.0:
			var l: Array = _landungen[i]
			_landungen.remove_at(i)
			gelandet.emit(l[1], l[2])

func alles_weg() -> void:
	_landungen.clear()
	for v: Vorrat in _sorten.values():
		v.ende.fill(0.0)
		v.zeiger = 0
		v.reihe.clear()
