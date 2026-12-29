extends Node3D
## Der Kiosk auf der Mauer. Laternen und Lichterkette leuchten auf, sobald etwas kaufbar ist, die Sternenkarte bei freien Skillpunkten.

const Orte := preload("res://src/daten/orte.gd")
const Werte := preload("res://src/daten/werte.gd")
const Skilltree := preload("res://src/daten/skilltree.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")

var _sitzung: Node
var _licht_stoff: ShaderMaterial
var _karte_stoff: ShaderMaterial
var _licht: OmniLight3D
var _stern: Node3D
var _hell := 0.0
var _karte_hell := 0.0
var _kaufbar := false
var _skills := false
var _pruefen := 0.0
var _zeit := 0.0

func bauen(sitzung: Node) -> void:
	_sitzung = sitzung
	position = Orte.STAND
	Stoff.ding("stand", self, false)
	_licht_stoff = Stoff.leuchtstoff(0.8)
	Stoff.ding("stand_licht", self, false).material_override = _licht_stoff
	_karte_stoff = Stoff.leuchtstoff(0.6)
	var karte := Stoff.ding("stand_karte", self, false, Vector3(0.0, 1.165, -0.78))
	karte.rotation = Vector3(-0.36, 0.10, 0.0) # lehnt schräg, damit man die Sterne von vorn sieht
	karte.material_override = _karte_stoff
	_licht = OmniLight3D.new()
	_licht.position = Vector3(0.0, 2.0, -1.5)
	_licht.light_color = Color("#ffc46a")
	_licht.omni_range = 6.5
	_licht.light_energy = 0.4
	add_child(_licht)
	# Goldener Stern über dem Dach: von überall auf der Mauer zu sehen
	_stern = Node3D.new()
	_stern.position = Vector3(0.0, 3.35, -0.6)
	add_child(_stern)
	Stoff.ding("stern", _stern, false).scale = Vector3.ONE * 3.2
	_stern.scale = Vector3.ZERO
	pruefen()

func pruefen() -> void:
	var t: RefCounted = _sitzung.team
	_skills = false
	if t.punkte_frei() > 0:
		for id: String in Skilltree.skills():
			if t.skill_sperre(id) == "":
				_skills = true
				break
	_kaufbar = _skills or t.sperre("schmiede") == "" or t.sperre("werkstatt") == "" or t.sperre("stockwerk") == ""
	for w: String in Werte.WAFFEN:
		_kaufbar = _kaufbar or t.sperre("waffe:" + w) == ""
	for w: String in Werte.TUERME:
		_kaufbar = _kaufbar or t.sperre("turm:" + w) == ""

func _process(delta: float) -> void:
	_zeit += delta
	_pruefen -= delta
	if _pruefen <= 0.0:
		_pruefen = 0.5
		pruefen()
	_hell = lerpf(_hell, 1.0 if _kaufbar else 0.0, 1.0 - exp(-4.0 * delta))
	_karte_hell = lerpf(_karte_hell, 1.0 if _skills else 0.0, 1.0 - exp(-4.0 * delta))
	var puls := 0.5 + 0.5 * sin(_zeit * 3.4)
	_licht_stoff.set_shader_parameter("glut", 0.75 + _hell * (0.9 + 0.7 * puls))
	_karte_stoff.set_shader_parameter("glut", 0.6 + _karte_hell * (1.2 + 1.2 * puls))
	_licht.light_energy = 0.4 + _hell * (1.5 + 0.7 * puls)
	_stern.scale = Vector3.ONE * _hell * (1.0 + 0.06 * puls)
	_stern.visible = _hell > 0.02
	_stern.position.y = 3.35 + sin(_zeit * 1.7) * 0.07
	_stern.rotation.y = _zeit * 1.1
