extends Node3D
## Stellt Kiosk, Glocke und Türme auf die Mauer und hält sie aktuell, auch nach dem Laden eines Spielstands.

const Stand := preload("res://src/oberflaeche/bauten/stand.gd")
const Glocke := preload("res://src/oberflaeche/bauten/glocke.gd")
const Schuetzenturm := preload("res://src/oberflaeche/bauten/schuetzenturm.gd")

var _sitzung: Node
var _klang: Node
var _stand: Stand
var _glocke: Glocke
var _tuerme := {} ## Platz: Turm
var _zahl := 0 ## welche Zahl des Vorlaufs zuletzt zu hören war

func einrichten(sitzung: Node, einstellungen: RefCounted, klang: Node) -> void:
	_sitzung = sitzung
	_klang = klang
	_stand = Stand.new()
	add_child(_stand)
	_stand.bauen(sitzung)
	_glocke = Glocke.new()
	add_child(_glocke)
	_glocke.bauen(sitzung, einstellungen)
	_glocke.summt.connect(func() -> void: _toenen("glocke_ruhe"))
	_tuerme_abgleichen(true)
	sitzung.team_geaendert.connect(_geaendert)
	sitzung.ereignis.connect(_ereignis)

func _process(_delta: float) -> void:
	var zahl := ceili(_sitzung.rest) if _sitzung and _sitzung.phase == "vorlauf" else 0
	if zahl != _zahl:
		_zahl = zahl
		if zahl > 0:
			_toenen("vorlauf", 1.12 if zahl == 1 else 1.0)

func _toenen(name: String, hoehe := 1.0) -> void:
	if _klang and _klang.TABELLE.has(name):
		_klang.spiele(name, _glocke.global_position + Vector3(0.0, 1.5, 0.0), 0.0, hoehe)

func _geaendert() -> void:
	_stand.pruefen()
	_tuerme_abgleichen(false)

func _tuerme_abgleichen(sofort: bool) -> void:
	var soll := {}
	for t: Dictionary in _sitzung.team.d.tuerme:
		soll[int(t.platz)] = t.art
	for p: int in _tuerme.keys():
		if not soll.has(p):
			_tuerme[p].queue_free()
			_tuerme.erase(p)
	for p: int in soll:
		if not _tuerme.has(p) and soll[p] == "schuetzenturm":
			var t := Schuetzenturm.new()
			add_child(t)
			t.bauen(_sitzung, _klang, p, sofort)
			_tuerme[p] = t

func _ereignis(name: String, werte: Array) -> void:
	match name:
		"glocke":
			_glocke.laeuten()
			_toenen("glocke")
		"turmschuss":
			if _tuerme.has(int(werte[0])):
				_tuerme[int(werte[0])].geschossen(int(werte[1]))

## Wo der Pfeil eines Turms losfliegt, für das Kampfbild
func pfeil_ort(platz: int) -> Vector3:
	return _tuerme[platz].pfeil_ort() if _tuerme.has(platz) else Vector3.ZERO
