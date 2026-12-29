extends Node3D
## Sichtbare Geschosse: Pfeile, Kugelspuren, Turmpfeile und geworfene Felsstücke. Alles aus festen Vorräten.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Werte := preload("res://src/daten/werte.gd")
const PFEILE := 60
const KUGELN := 40
const FELSEN := 24

class Flug:
	var knoten: MeshInstance3D
	var ort: Vector3
	var tempo: Vector3
	var fall := 0.0
	var rest := 0.0
	var steckt := false
	var ende := Callable()

var _frei := {"pfeil": [], "kugel": [], "felsen": []}
var _fliegt: Array = [] ## [Sorte, Flug]
var _nummer := {} ## Nummer des eigenen Geschosses: Flug

func _init() -> void:
	for i in PFEILE:
		_vorrat("pfeil", Modelle.ding("pfeil", null, Vector3.ZERO, 0.0, 1.0, Modelle.stoff(Color.WHITE, false)))
	var spur := CapsuleMesh.new()
	spur.radius = 0.035
	spur.height = 2.4
	spur.radial_segments = 6
	spur.rings = 1
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.albedo_color = Color("#ffd98a")
	for i in KUGELN:
		var m := MeshInstance3D.new()
		m.mesh = spur
		m.material_override = stoff
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vorrat("kugel", m)
	for i in FELSEN:
		_vorrat("felsen", Modelle.ding("stueck%d" % (i % 4), null, Vector3.ZERO, 0.0, 1.5, Modelle.stoff(Color("#8a7a70"), true)))

func _vorrat(sorte: String, m: MeshInstance3D) -> void:
	m.visible = false
	add_child(m)
	_frei[sorte].append(m)

func neu(sorte: String, ort: Vector3, tempo: Vector3, fall: float, dauer: float, nummer := 0, ende := Callable()) -> void:
	if _frei[sorte].is_empty():
		_zurueck(0)
	var f := Flug.new()
	f.knoten = _frei[sorte].pop_back()
	f.ort = ort
	f.tempo = tempo
	f.fall = fall
	f.rest = dauer
	f.ende = ende
	f.knoten.visible = true
	f.knoten.scale = Vector3.ONE * (1.5 if sorte == "felsen" else 1.0)
	_stellen(sorte, f, 0.0)
	_fliegt.append([sorte, f])
	if nummer > 0:
		_nummer[nummer] = f

## Eigenes Geschoss ist angekommen. Im Boden bleiben Pfeile kurz stecken.
func beenden(nummer: int, art: String, ort: Vector3) -> void:
	var f: Flug = _nummer.get(nummer)
	_nummer.erase(nummer)
	if f == null:
		return
	if art == "boden" and f.fall > 2.5 or art == "boden" and f.knoten.mesh != null and f.tempo.length() < 120.0:
		f.ort = ort
		f.steckt = true
		f.rest = 5.0
		f.knoten.position = ort
	else:
		f.rest = 0.0

func felsen(von: Vector3, nach: Vector3, dauer: float, ende: Callable) -> void:
	var fall := 14.0
	var tempo := (nach - von) / dauer + Vector3(0, 0.5 * fall * dauer, 0)
	neu("felsen", von, tempo, fall, dauer, 0, ende)

func alles_weg() -> void:
	while not _fliegt.is_empty():
		_zurueck(0)

func _zurueck(i: int) -> void:
	var e: Array = _fliegt[i]
	_fliegt.remove_at(i)
	e[1].knoten.visible = false
	_frei[e[0]].append(e[1].knoten)

func _process(delta: float) -> void:
	for i in range(_fliegt.size() - 1, -1, -1):
		var sorte: String = _fliegt[i][0]
		var f: Flug = _fliegt[i][1]
		f.rest -= delta
		if f.rest <= 0.0:
			_zurueck(i)
			if f.ende.is_valid():
				f.ende.call()
			continue
		if not f.steckt:
			f.tempo.y -= f.fall * delta
			f.ort += f.tempo * delta
			_stellen(sorte, f, delta)

func _stellen(sorte: String, f: Flug, delta: float) -> void:
	f.knoten.position = f.ort
	if sorte == "felsen":
		f.knoten.rotate_x(delta * 7.0)
		return
	var hin := f.tempo.normalized()
	var oben := Vector3.UP if absf(hin.y) < 0.98 else Vector3.RIGHT
	var b := Basis.looking_at(hin, oben)
	# In der Ferne etwas größer, damit man dem Geschoss nachschauen kann. Leuchtspuren sind dicht vor dem Auge dafür winzig.
	var k := get_viewport().get_camera_3d() if is_inside_tree() else null
	var weit := k.global_position.distance_to(f.ort) if k else 22.0
	if sorte == "kugel":
		var dick := clampf(weit / 25.0, 0.1, 2.5)
		b = b * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(dick, clampf(weit / 9.0, 0.05, 1.6), dick))
	else:
		b = b.scaled(Vector3.ONE * clampf(weit / 22.0, 1.0, 4.0))
	f.knoten.basis = b
