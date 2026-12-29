extends Node3D
## Bogen und Pistolen in den Händen einer Menschenfigur (Mitspieler, Helferin). Hängt als Kind an der Figur.

const Form := preload("res://src/oberflaeche/figuren/bogen_form.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const Mensch := preload("res://src/oberflaeche/figuren/mensch.gd")
const GROESSE := 1.12 ## Waffen etwas kräftiger, damit man sie von weitem erkennt

var _mensch: Mensch
var _bogen: Node3D
var _holz: MeshInstance3D
var _sehnen: Array[MeshInstance3D] = []
var _pfeil: MeshInstance3D
var _pistolen: Array[Node3D] = []
var _nachlegen := 0.0

func bauen(mensch: Mensch, mit_pistole := true) -> void:
	_mensch = mensch
	mensch.add_child(self)
	_bogen = Node3D.new()
	_bogen.scale = Vector3.ONE * GROESSE
	add_child(_bogen)
	_holz = Stoff.ding("bogen", _bogen, false)
	_sehnen = [Stoff.sehne(_bogen, false), Stoff.sehne(_bogen, false)]
	_pfeil = Stoff.ding("pfeil", _bogen, false)
	if mit_pistole:
		for i in 2:
			var p := Node3D.new()
			add_child(p)
			Stoff.ding("pistole", p, false)
			Stoff.ding("pistole_trommel", p, false, Vector3(0.0, 0.066, -0.075))
			Stoff.ding("pistole_hahn", p, false, Vector3(0.0, 0.070, -0.012))
			_pistolen.append(p)

func geschossen() -> void:
	_mensch.rueckstoss = 1.0
	_nachlegen = 0.45

func stellen(delta: float) -> void:
	_nachlegen = maxf(0.0, _nachlegen - delta)
	var m := _mensch
	var bogen := m.waffe == "jagdbogen"
	_bogen.visible = bogen
	if bogen:
		_bogen_stellen(m)
	for i in _pistolen.size():
		_pistolen[i].visible = not bogen and (i == 0 or m.beidhaendig)
		if _pistolen[i].visible:
			_an_hand(_pistolen[i], m.hand_rechts if i == 0 else m.hand_links, m, 1.0)

func _bogen_stellen(m: Mensch) -> void:
	_an_hand(_bogen, m.hand_links, m, GROESSE)
	var zug := 0.34 * m.ladung * m.anschlag
	var k := Form.kruemmung(zug)
	_holz.set_instance_shader_parameter("kruemmung", k)
	var ort := Form.PFEIL + Vector3(0.0, 0.0, zug)
	_pfeil.visible = m.anschlag > 0.6 and _nachlegen <= 0.0
	_pfeil.position = ort
	var sehne := ort if _pfeil.visible else Vector3(0.0, 0.0735, Form.KERBE.y + zug)
	Stoff.spannen_zwischen(_sehnen[0], sehne, Form.kerbe(k, 1.0))
	Stoff.spannen_zwischen(_sehnen[1], Form.kerbe(k, -1.0), sehne)

## Locker liegt die Waffe in der Faust, im Anschlag zeigt sie genau dorthin, wohin geschaut wird
func _an_hand(ding: Node3D, hand: Transform3D, m: Mensch, groesse: float) -> void:
	var locker := hand.basis.orthonormalized() * Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	var ziel := Vector3(0.0, sin(m.nick), cos(m.nick))
	var fest := Basis.looking_at(ziel, Vector3.UP) * Basis(Vector3.BACK, -0.14 if m.waffe == "jagdbogen" else 0.0)
	ding.transform = Transform3D(locker.slerp(fest, smoothstep(0.35, 1.0, m.anschlag)).scaled(Vector3.ONE * groesse), hand.origin)
