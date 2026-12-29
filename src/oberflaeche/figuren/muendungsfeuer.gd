extends Node3D
## Comic-Stern und zwei Rauchbällchen vor der Mündung einer Pistole. Ohne "Helle Blitze" bleibt nur der Rauch.

const SHADER := preload("res://assets/shader/muendungsfeuer.gdshader")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const DAUER := 0.075
const RAUCH := 0.42
const GROESSE := 0.30

static var blitze_an := true ## Einstellung "Helle Blitze", setzt spieler.gd
static var _stoffe := {}
static var _flaeche: QuadMesh

var _stern: MeshInstance3D
var _rauch: Array[MeshInstance3D] = []
var _wege: Array[Vector3] = []
var _alter := 9.0
var _staerke := 1.0
var _groesse := 1.0

func bauen(ich: bool, groesse := 1.0) -> void:
	scale = Vector3.ONE * groesse
	_groesse = groesse
	if _flaeche == null:
		_flaeche = QuadMesh.new()
	if not _stoffe.has(ich):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("ich", ich)
		m.set_shader_parameter("sicht", Stoff.sicht())
		_stoffe[ich] = m
	_stern = MeshInstance3D.new()
	_stern.mesh = _flaeche
	_stern.material_override = _stoffe[ich]
	_stern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stern.extra_cull_margin = 2.0
	add_child(_stern)
	for i in 2:
		_rauch.append(Stoff.ding("ballen", self, ich, Vector3.ZERO))
		_rauch[i].material_override = Stoff.stoff(ich, Color.WHITE, false) # ohne dunklen Rand, sonst lenkt er ab
		_rauch[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rauch[i].visible = false
		_wege.append(Vector3.ZERO)
	_stern.visible = false

func zuenden(staerke: float) -> void:
	_alter = 0.0
	_staerke = staerke
	_stern.visible = blitze_an
	_stern.set_instance_shader_parameter("saat", randf() * 100.0)
	for i in 2:
		_wege[i] = Vector3(randf_range(0.07, 0.10) + 0.05 * i, randf_range(0.01, 0.05), -0.14 - 0.08 * i) # zur Seite weg, nicht vors Ziel
	_process(0.0)

func _process(delta: float) -> void:
	if _alter > RAUCH:
		return
	_alter += delta
	var t := _alter / DAUER
	if t >= 1.0:
		_stern.visible = false
	_stern.set_instance_shader_parameter("t", clampf(t, 0.0, 1.0))
	_stern.set_instance_shader_parameter("groesse", GROESSE * _staerke * _groesse)
	var r := clampf(_alter / RAUCH, 0.0, 1.0)
	for i in 2:
		var weit := 1.0 - pow(1.0 - r, 3.0)
		_rauch[i].visible = r < 1.0 and _alter > 0.02 * i
		_rauch[i].position = _wege[i] * weit * _staerke
		# quillt schnell auf und schrumpft weg, statt durchsichtig zu werden
		_rauch[i].scale = Vector3.ONE * maxf(0.001, 0.027 * _staerke * (1.0 - 0.3 * i) * minf(1.0, r * 7.0) * (1.0 - r * r))
