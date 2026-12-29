extends Node3D
## Ein sichtbarer Brocken: läuft, haut, wirft, blitzt bei Treffern und trägt einen kleinen Lebensbalken.

signal stampft(ort: Vector3, wucht: float)

const Werte := preload("res://src/daten/werte.gd")
const Bau := preload("res://src/oberflaeche/figuren/brocken_bau.gd")
const BALKEN := preload("res://assets/shader/lebensbalken.gdshader")
## Schritte je Meter
const TAKT := {"laeufer": 1.7, "panzerling": 1.5, "werfer": 1.35, "anfuehrer1": 0.72, "anfuehrer2": 0.66, "anfuehrer3": 0.55}
const HOCH := {"laeufer": 3.5, "panzerling": 4.0, "werfer": 5.9, "anfuehrer1": 0.0, "anfuehrer2": 0.0, "anfuehrer3": 0.0}

static var _balkenstoff: ShaderMaterial

var brocken: RefCounted
var figur: MeshInstance3D
var _balken: MeshInstance3D
var _takt := randf() * TAU
var _gang := 0.0
var _hieb := 0.0
var _hieb_zeit := randf()
var _blitz := 0.0
var _wurf := 9.0
var _alter := 0.0
var _zuletzt := Vector3.ZERO
var _dreh := 0.0
var _platte := 1.0
var _feuer := 0.0
var _gezeigt := 0.0

func einrichten(b: RefCounted, frisch: bool) -> void:
	brocken = b
	_alter = 0.0 if frisch else 5.0
	figur = Bau.bauen(b.art)
	figur.set_instance_shader_parameter("wachsen", 0.02 if frisch else 1.0)
	figur.scale = Vector3.ONE * float(Werte.BROCKEN[b.art].get("groesse", 1.0))
	add_child(figur)
	if HOCH[b.art] > 0.0:
		if _balkenstoff == null:
			_balkenstoff = ShaderMaterial.new()
			_balkenstoff.shader = BALKEN
			_balkenstoff.render_priority = 5
		_balken = MeshInstance3D.new()
		_balken.mesh = QuadMesh.new()
		_balken.mesh.size = Vector2(1.9, 0.26)
		_balken.material_override = _balkenstoff
		_balken.position.y = HOCH[b.art]
		_balken.extra_cull_margin = 6.0
		_balken.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_balken)
	_platte = 0.0 if b.front_weg else 1.0
	_zuletzt = b.ort
	_dreh = b.dreh
	position = b.ort

func blitzen(stark: bool) -> void:
	_blitz = 1.0 if stark else 0.65

func werfen() -> void:
	_wurf = 0.0

func platte_weg() -> void:
	_platte = 0.0

func _process(delta: float) -> void:
	if brocken == null:
		return
	_alter += delta
	var weg: float = Vector2(brocken.ort.x - _zuletzt.x, brocken.ort.z - _zuletzt.z).length()
	var vor: bool = brocken.ort.z >= _zuletzt.z
	_zuletzt = brocken.ort
	position = brocken.ort
	_dreh = lerp_angle(_dreh, brocken.dreh, 1.0 - exp(-delta * 6.0))
	rotation.y = _dreh
	var laeuft := weg > delta * 0.4 and vor
	_gang = move_toward(_gang, 1.0 if laeuft else 0.0, delta * 4.0)
	var alt := _takt
	_takt += (minf(weg, 1.0) if vor else -weg * 0.4) * TAKT[brocken.art]
	if brocken.ist_anfuehrer() and _gang > 0.5 and floori(alt / PI) != floori(_takt / PI):
		stampft.emit(position, 1.0)
	# An der Mauer: gleichmäßig zuschlagen
	if brocken.steht and brocken.schaden > 0.0:
		var vorher := _hieb_zeit
		_hieb_zeit = fmod(_hieb_zeit + delta * (0.7 if brocken.ist_anfuehrer() else 1.1), 1.0)
		var s := _hieb_zeit
		_hieb = smoothstep(0.0, 0.55, s) * (1.0 - smoothstep(0.55, 0.68, s))
		if vorher < 0.62 and s >= 0.62:
			stampft.emit(position + Vector3(0, 1.2, 1.2), 0.45 if not brocken.ist_anfuehrer() else 1.2)
	else:
		_hieb = move_toward(_hieb, 0.0, delta * 3.0)
	_wurf += delta
	var arm := smoothstep(0.0, 0.12, _wurf) * (1.0 - smoothstep(0.25, 0.8, _wurf))
	_blitz = move_toward(_blitz, 0.0, delta * 6.5)
	_feuer = move_toward(_feuer, 1.0 if brocken.brennt > 0.0 else 0.0, delta * 3.0)
	for p: Array in [["takt", _takt], ["gang", _gang], ["hieb", _hieb], ["wurf_arm", arm], ["stein", smoothstep(1.2, 2.4, _wurf)], ["platte", _platte], ["blitz", _blitz], ["feuer", _feuer]]:
		figur.set_instance_shader_parameter(p[0], p[1])
	if _alter < 1.2:
		var w := clampf(_alter / 0.8, 0.02, 1.0)
		figur.set_instance_shader_parameter("wachsen", w * (1.0 + 0.35 * sin(w * PI)))
	if _balken:
		var anteil: float = brocken.leben / brocken.leben_max
		_gezeigt = move_toward(_gezeigt, 1.0 if anteil < 0.995 else 0.0, delta * 6.0)
		_balken.visible = _gezeigt > 0.01
		_balken.set_instance_shader_parameter("anteil", anteil)
		_balken.set_instance_shader_parameter("zeigen", _gezeigt)
