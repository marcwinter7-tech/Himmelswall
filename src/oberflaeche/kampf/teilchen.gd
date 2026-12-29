extends Node3D
## Alle kleinen fliegenden Dinge. Ein fester Vorrat, nichts wird während des Spiels neu angelegt.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")
const SHADER := preload("res://assets/shader/teilchen.gdshader")
const SORTEN := {"stein": ["stueck0", 220], "fetzen": ["stueck2", 160], "staub": ["ballen", 150], "funke": ["stueck1", 200]}
const NULL := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -500, 0))

class Teil:
	var ort: Vector3
	var tempo: Vector3
	var achse: Vector3
	var winkel := 0.0
	var dreh := 0.0
	var groesse := 1.0
	var alter := 0.0
	var dauer := 1.0
	var fall := 16.0
	var bremse := 0.0
	var waechst := 0.0 ## Staub quillt auf

var menge := 1.0 ## nach Grafikstufe
var hoehe := 17.0
var _sorten := {}

func _init() -> void:
	var stoff := ShaderMaterial.new()
	stoff.shader = SHADER
	for s: String in SORTEN:
		var orte: Array[Transform3D] = []
		var farben := PackedColorArray()
		for i: int in SORTEN[s][1]:
			orte.append(NULL)
			farben.append(Color.WHITE)
		var m := Modelle.menge(SORTEN[s][0], orte, self, stoff, 0.0, s == "stein", farben)
		m.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
		var teile: Array[Teil] = []
		teile.resize(orte.size())
		_sorten[s] = {"mm": m.multimesh, "teile": teile, "naechstes": 0}

## glut 0 bis 1
func neu(sorte: String, ort: Vector3, tempo: Vector3, groesse: float, dauer: float, farbe: Color, glut := 0.0, fall := 16.0, bremse := 0.0, waechst := 0.0) -> void:
	var s: Dictionary = _sorten[sorte]
	var i: int = s.naechstes
	s.naechstes = (i + 1) % s.teile.size()
	var t := Teil.new()
	t.ort = ort
	t.tempo = tempo
	t.achse = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
	if t.achse.length_squared() < 0.5:
		t.achse = Vector3.UP
	t.dreh = randf_range(-9.0, 9.0) if sorte != "staub" else randf_range(-0.8, 0.8)
	t.winkel = randf() * TAU
	t.groesse = groesse
	t.dauer = dauer
	t.fall = fall
	t.bremse = bremse
	t.waechst = waechst
	s.teile[i] = t
	s.mm.set_instance_color(i, Color(farbe.r, farbe.g, farbe.b, 1.0 - glut))

func wolke(sorte: String, zahl: int, ort: Vector3, streuung: float, wucht: float, groesse: float, dauer: float, farben: Array, glut := 0.0) -> void:
	for i in maxi(1, roundi(zahl * menge)):
		var r := Vector3(randf_range(-1, 1), randf_range(-0.2, 1.0), randf_range(-1, 1))
		if sorte == "staub":
			neu(sorte, ort + r * streuung, r * wucht * 0.6 + Vector3(0, wucht * 0.15, 0), groesse * randf_range(0.5, 1.0), dauer * randf_range(0.7, 1.2), farben.pick_random(), glut, -0.4, 2.2, 1.0)
		else:
			neu(sorte, ort + r * streuung, r * wucht + Vector3(0, wucht * 0.55, 0), groesse * randf_range(0.45, 1.15), dauer * randf_range(0.7, 1.3), farben.pick_random(), glut)

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	for s: Dictionary in _sorten.values():
		var mm: MultiMesh = s.mm
		for i: int in s.teile.size():
			var t: Teil = s.teile[i]
			if t == null:
				continue
			t.alter += delta
			if t.alter >= t.dauer:
				s.teile[i] = null
				mm.set_instance_transform(i, NULL)
				continue
			t.tempo.y -= t.fall * delta
			t.tempo *= maxf(0.0, 1.0 - t.bremse * delta)
			t.ort += t.tempo * delta
			t.winkel += t.dreh * delta
			# Auf Boden und Mauerkrone hüpft es noch einmal
			if t.fall > 0.0:
				var b := 0.05 if t.ort.z > 0.0 and t.ort.y > -3.0 else Gelaende.boden(t.ort.x, minf(t.ort.z, 0.0), hoehe)
				if t.ort.y < b and t.tempo.y < 0.0 and t.ort.z < 12.0:
					t.ort.y = b
					t.tempo = Vector3(t.tempo.x * 0.5, -t.tempo.y * 0.35, t.tempo.z * 0.5)
					t.dreh *= 0.5
			var a := t.alter / t.dauer
			var g := t.groesse * (smoothstep(0.0, 0.12, a) * (0.6 + 0.8 * a) * smoothstep(1.0, 0.55, a) if t.waechst > 0.0 else minf(1.0, (1.0 - a) * 4.0))
			mm.set_instance_transform(i, Transform3D(Basis(t.achse, t.winkel).scaled(Vector3.ONE * maxf(g, 0.001)), t.ort))
