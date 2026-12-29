extends Node3D
## Bogen und Pistolen in den Händen einer Menschenfigur (Mitspieler, Helferin). Hängt als Kind an der Figur.

const Form := preload("res://src/oberflaeche/figuren/bogen_form.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const Mensch := preload("res://src/oberflaeche/figuren/mensch.gd")
const Feder := preload("res://src/oberflaeche/figuren/feder.gd")
const Feuer := preload("res://src/oberflaeche/figuren/muendungsfeuer.gd")
const GROESSE := 1.12 ## Waffen etwas kräftiger, damit man sie von weitem erkennt

var _mensch: Mensch
var _bogen: Node3D
var _holz: MeshInstance3D
var _sehnen: Array[MeshInstance3D] = []
var _pfeil: MeshInstance3D
var _pistolen: Array[Node3D] = []
var _trommeln: Array[Node3D] = []
var _feuer: Array[Feuer] = []
var _schnalzen := Feder.new(12.0, 0.14) ## x = Auszug der losgelassenen Sehne in Metern
var _dreh := Feder.new(8.0, 0.45) ## x = Winkel der Trommeln
var _dreh_soll := 0.0
var _links_dran := false
var _waffe_vorher := ""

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
			_trommeln.append(Stoff.ding("pistole_trommel", p, false, Vector3(0.0, 0.066, -0.075)))
			Stoff.ding("pistole_hahn", p, false, Vector3(0.0, 0.070, -0.012))
			var f := Feuer.new()
			f.position = Vector3(0.0, 0.066, -0.285)
			p.add_child(f)
			f.bauen(false, 1.7) # von weitem gut zu sehen
			_feuer.append(f)
			_pistolen.append(p)

## ladung 0 bis 1, wie weit der Bogen gespannt war
func geschossen(ladung := 1.0) -> void:
	_mensch.geschossen(0.3 + 0.7 * ladung)
	if _mensch.waffe == "jagdbogen":
		_schnalzen.wert = Vector3(0.34 * ladung, 0.0, 0.0)
		_schnalzen.tempo = Vector3.ZERO
	elif not _feuer.is_empty():
		_links_dran = not _links_dran and _mensch.beidhaendig
		_feuer[1 if _links_dran else 0].zuenden(1.0)
		_dreh_soll += TAU / 8.0

func stellen(delta: float) -> void:
	var m := _mensch
	var bogen := m.waffe == "jagdbogen"
	if m.waffe != _waffe_vorher:
		_waffe_vorher = m.waffe
		for f in _feuer:
			f.zuenden(0.02) # einmal winzig zeigen, damit beim ersten Schuss nichts stockt
	var schnalz := _schnalzen.schritt(delta).x
	var dreh := _dreh.schritt(delta, Vector3(_dreh_soll, 0.0, 0.0)).x
	for t in _trommeln:
		t.rotation.z = dreh
	_bogen.visible = bogen
	if bogen:
		_bogen_stellen(m, schnalz)
	for i in _pistolen.size():
		_pistolen[i].visible = not bogen and (i == 0 or m.beidhaendig)
		if _pistolen[i].visible:
			_an_hand(_pistolen[i], m.hand_rechts if i == 0 else m.hand_links, m, 1.0)
			_pistolen[i].basis = _pistolen[i].basis * Basis(Vector3.RIGHT, m.ruck.y * 5.0 * m.anschlag)

func _bogen_stellen(m: Mensch, schnalz: float) -> void:
	_an_hand(_bogen, m.hand_links, m, GROESSE)
	_bogen.basis = _bogen.basis * Basis(Vector3.RIGHT, m.ruck.x * 2.6 * m.anschlag) # kippt nach dem Schuss vor und zurück
	# Erst liegt der Pfeil auf, dann geht die Sehne mit der Hand mit. Dazwischen schnalzt sie frei.
	var liegt := m.aufgelegt >= 1.0
	var zug := 0.34 * m.ladung * m.anschlag if liegt else schnalz
	var k := Form.kruemmung(maxf(zug, 0.0)) + minf(zug, 0.0) * 2.4
	if zug < 0.0:
		zug *= 0.3
	_holz.set_instance_shader_parameter("kruemmung", k)
	var ort := Form.PFEIL + Vector3(0.0, 0.0, zug)
	_pfeil.visible = m.anschlag > 0.6 and liegt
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
