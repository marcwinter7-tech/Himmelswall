extends Node3D
## Staubwolken beim Hochbauen und beim Durchbruch. Vorgebaut, damit nichts ruckelt.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")

var _bau: MultiMeshInstance3D
var _fuss: MultiMeshInstance3D
var _loch: MultiMeshInstance3D

func bauen(unten: Node3D) -> void:
	_bau = _wolke(340, " bau", self, func(r: RandomNumberGenerator, i: int) -> Vector3: return Vector3(r.randf_range(-60, 60), r.randf_range(-3.2, -0.9), -1.6 if i % 2 else 13.6), 0.62, 1.9, "ballen_klein")
	_fuss = _wolke(110, " fuss", unten, func(r: RandomNumberGenerator, i: int) -> Vector3: return Vector3(r.randf_range(-70, 70), 0.0, -1.5 if i % 2 else 13.5), 2.6, 5.0)
	_loch = _wolke(90, " loch", unten, func(r: RandomNumberGenerator, i: int) -> Vector3: return Vector3(r.randf_range(-6, 6), r.randf_range(0, 7), -1.0 if i % 3 else 13.5), 2.4, 6.0)

func _wolke(zahl: int, name_: String, eltern: Node3D, wo: Callable, groesse: float, steigen: float, netz := "ballen") -> MultiMeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = zahl
	var orte: Array[Transform3D] = []
	var zusatz := PackedColorArray()
	for i in zahl:
		orte.append(Transform3D(Basis(), wo.call(r, i)))
		zusatz.append(Color(r.randf(), r.randf(), groesse * r.randf_range(0.4, 1.25), r.randf() * 0.5 + (0.5 if orte[-1].origin.z > 6.0 else 0.0)))
	var m := Netzbau.menge(Modelle.netz(netz), orte, eltern, Netzbau.stoff("dunst", {"farbe": Color("#bda98c"), "steigen": steigen, "lauf": 0.0}, name_), false, PackedColorArray(), zusatz)
	m.custom_aabb = AABB(Vector3(-90, -30, -30), Vector3(180, 80, 80))
	m.visible = false
	return m

func _abspielen(m: MultiMeshInstance3D, dauer: float) -> void:
	m.visible = true
	var s: ShaderMaterial = m.material_override
	var t := create_tween()
	t.tween_method(func(w: float) -> void: s.set_shader_parameter("lauf", w), 0.0, 1.0, dauer)
	t.tween_callback(m.hide)

func hochbau() -> void:
	_abspielen(_bau, 6.5)
	_abspielen(_fuss, 6.5)

func durchbruch(x: float) -> void:
	_loch.position.x = x
	_abspielen(_loch, 3.2)
