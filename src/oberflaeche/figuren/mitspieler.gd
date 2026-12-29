extends Node3D
## Zeigt einen anderen Spieler: Figur in seiner Farbe, Waffe in der Hand, Namensschild. Bewegt sich weich zwischen den gemeldeten Lagen.

const Mensch := preload("res://src/oberflaeche/figuren/mensch.gd")
const Waffen := preload("res://src/oberflaeche/figuren/mensch_waffen.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Einstellungen := preload("res://src/speichern/einstellungen.gd")

var nr := 0
var _sitzung: Node
var _mensch: Mensch
var _waffen: Waffen
var _schild: Label3D
var _sterne: Node3D
var _tempo := Vector3.ZERO
var _gier := 0.0
var _anschlag_rest := 0.0
var _erstes := true

func einrichten(sitzung: Node, nummer: int) -> void:
	_sitzung = sitzung
	nr = nummer
	var s: Dictionary = sitzung.spieler[nr]
	var farbe: Color = Einstellungen.FARBEN[int(s.farbe) % Einstellungen.FARBEN.size()]
	_mensch = Mensch.new()
	add_child(_mensch)
	_mensch.bauen("mensch", farbe)
	_waffen = Waffen.new()
	_waffen.bauen(_mensch)
	_schild = Label3D.new()
	_schild.text = s.name
	_schild.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_schild.font_size = 56
	_schild.pixel_size = 0.0042
	_schild.outline_size = 18
	_schild.outline_modulate = Color("#1a1221")
	_schild.modulate = farbe.lightened(0.45)
	add_child(_schild)
	_sterne = Node3D.new()
	add_child(_sterne)
	for i in 4:
		var a := TAU * i / 4.0
		Modelle.ding("stern", _sterne, Vector3(cos(a), 0.0, sin(a)) * 0.30, -a)
	_sterne.visible = false
	sitzung.schuss.connect(_schuss)
	sitzung.ereignis.connect(_ereignis)
	_process(0.0)

func _schuss(von: int, waffe: String, _ort: Vector3, _t: Vector3, _fall: float, ladung: float) -> void:
	if von == nr:
		_mensch.waffe = waffe # der Schuss kann schneller da sein als die gemeldete Lage
		_waffen.geschossen(ladung)
		_anschlag_rest = 1.4

func _ereignis(name: String, werte: Array) -> void:
	if name == "aufgeholfen" and werte[0] == nr:
		_mensch.geschossen(0.4)

func _process(delta: float) -> void:
	if _sitzung == null or not _sitzung.spieler.has(nr):
		return
	var s: Dictionary = _sitzung.spieler[nr]
	var ziel: Vector3 = s.ort
	if _erstes or position.distance_to(ziel) > 6.0:
		position = ziel
		_gier = s.gier
		_erstes = false
	var vorher := position
	position = position.lerp(ziel, 1.0 - exp(-14.0 * delta))
	if delta > 0.0:
		_tempo = _tempo.lerp((position - vorher) / delta, 1.0 - exp(-12.0 * delta))
	_gier = lerp_angle(_gier, s.gier, 1.0 - exp(-16.0 * delta))
	rotation.y = _gier + PI # die Figur schaut nach +z, ein Spieler mit Gier 0 nach -z
	var hier := Basis(Vector3.UP, rotation.y).inverse() * _tempo
	_anschlag_rest = maxf(0.0, _anschlag_rest - delta)
	var benommen: bool = s.benommen > 0.0
	_mensch.waffe = s.waffe
	_mensch.beidhaendig = _sitzung.team.hat("beidhaendig")
	_mensch.ladung = lerpf(_mensch.ladung, s.ladung if s.waffe == "jagdbogen" else 0.0, 1.0 - exp(-20.0 * delta))
	_mensch.zielt = not benommen and (s.ladung > 0.02 or _anschlag_rest > 0.0)
	_mensch.nick = lerpf(_mensch.nick, s.nick, 1.0 - exp(-16.0 * delta))
	_mensch.sitzen = move_toward(_mensch.sitzen, 1.0 if benommen else 0.0, delta * 3.5)
	_mensch.hoch = position.y
	_mensch.lauf = Vector2(hier.x, hier.z)
	_mensch.stellen(delta)
	_mensch.position.y = -position.y # die Höhe steckt schon in der Haltung
	_waffen.stellen(delta)
	_schild.position.y = _mensch.scheitel() - position.y + 0.30
	_sterne.visible = _mensch.sitzen > 0.4
	if _sterne.visible:
		_sterne.position.y = _mensch.scheitel() - position.y + 0.06
		_sterne.rotation.y = fmod(Time.get_ticks_msec() * 0.0032, TAU)
