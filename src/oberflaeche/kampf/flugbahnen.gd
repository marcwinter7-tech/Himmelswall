extends Node3D
## Sichtbare Geschosse: Pfeile, Kugelspuren, Turmpfeile und geworfene Felsstücke. Alles aus festen Vorräten.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Werte := preload("res://src/daten/werte.gd")
const PFEILE := 60
const KUGELN := 40
const FELSEN := 24
const HERAUS := 0.52 ## so viel eines steckenden Pfeils schaut heraus

class Flug:
	var knoten: MeshInstance3D
	var ort: Vector3
	var tempo: Vector3
	var fall := 0.0
	var rest := 0.0
	var steckt := false
	var alter := 0.0
	var groesse := 1.0
	var spur: MeshInstance3D ## Windstrich hinter Pfeilen
	var ende := Callable()

var _frei := {"pfeil": [], "kugel": [], "felsen": []}
var _fliegt: Array = [] ## [Sorte, Flug]
var _nummer := {} ## Nummer des eigenen Geschosses: Flug

func _init() -> void:
	# Windstrich: läuft nach hinten spitz zu, Länge 1, Anfang im Ursprung
	var strich := CylinderMesh.new()
	strich.top_radius = 0.011
	strich.bottom_radius = 0.0
	strich.height = 1.0
	strich.radial_segments = 5
	strich.rings = 0
	var hell := StandardMaterial3D.new()
	hell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hell.albedo_color = Color("#fff4dc")
	for i in PFEILE:
		var p := Modelle.ding("pfeil", null, Vector3.ZERO, 0.0, 1.0, Modelle.stoff(Color.WHITE, false))
		_vorrat("pfeil", p)
		var s := MeshInstance3D.new()
		s.mesh = strich
		s.material_override = hell
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		p.add_child(s)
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
	f.spur = f.knoten.get_child(0) if sorte == "pfeil" else null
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
		f.alter = 0.0
		f.rest = 5.0
		if f.spur:
			f.spur.visible = false
			_stecken(f)
		else:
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
		f.alter += delta
		if f.rest <= 0.0:
			_zurueck(i)
			if f.ende.is_valid():
				f.ende.call()
			continue
		if not f.steckt:
			f.tempo.y -= f.fall * delta
			f.ort += f.tempo * delta
			_stellen(sorte, f, delta)
		elif f.spur:
			_stecken(f)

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
		f.groesse = clampf(weit / 22.0, 1.0, 4.0)
		# Frisch von der Sehne flattert der Pfeil noch kurz, dabei dreht er sich um sich selbst
		var flattern := 0.07 * exp(-7.0 * f.alter) * sin(f.alter * 75.0)
		var schlingern := Basis(Vector3.UP, flattern) * Basis(Vector3.BACK, f.alter * 14.0)
		b = b * schlingern
		b = b.scaled(Vector3.ONE * f.groesse)
		var lang := minf(f.alter * 0.8, 0.055) * f.tempo.length() / f.groesse
		f.spur.visible = lang > 0.6
		if f.spur.visible:
			f.spur.transform = Transform3D(schlingern.inverse()) * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1.0, lang, 1.0)), Vector3(0.0, 0.0, lang * 0.5)) # liegt immer genau auf der Bahn
	f.knoten.basis = b

## Im Boden: Der Schaft schaut heraus, zittert aus und verschwindet am Ende sanft. Er steht steiler, als er flog,
## sonst sähe man ihn von der Mauer aus nur genau von hinten.
func _stecken(f: Flug) -> void:
	var hin := (f.tempo.normalized() + Vector3.DOWN * 0.8).normalized()
	var oben := Vector3.UP if absf(hin.y) < 0.98 else Vector3.RIGHT
	var zittern := 0.16 * exp(-4.5 * f.alter) * sin(f.alter * 62.0)
	var b := Basis.looking_at(hin, oben) * Basis(Vector3.RIGHT, zittern)
	var g := lerpf(f.groesse, maxf(1.0, f.groesse * 0.85), minf(1.0, f.alter * 8.0)) * smoothstep(0.0, 0.35, f.rest)
	f.knoten.transform = Transform3D(b.scaled(Vector3.ONE * maxf(g, 0.001)), f.ort + b.z * HERAUS * g)
