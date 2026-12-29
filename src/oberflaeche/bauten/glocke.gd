extends Node3D
## Die Glocke im Holzrahmen. Beim Läuten schwingt sie aus, der Klöppel hinkt hinterher.

const Orte := preload("res://src/daten/orte.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const AUFHAENGUNG := Vector3(0.0, 1.86, 0.0)

var _glocke: Node3D
var _kloeppel: Node3D
var _schwung := 0.0
var _zeit := 0.0

func bauen() -> void:
	position = Orte.GLOCKE
	Stoff.ding("glocke_rahmen", self, false)
	_glocke = Stoff.ding("glocke", self, false, AUFHAENGUNG)
	_kloeppel = Stoff.ding("glocke_kloeppel", self, false, AUFHAENGUNG)

func laeuten() -> void:
	_schwung = 1.0
	_zeit = 0.0

func _process(delta: float) -> void:
	_zeit += delta
	_schwung = maxf(0.0, _schwung - delta * (0.10 + 0.32 * _schwung))
	var wind := sin(Time.get_ticks_msec() * 0.0011) * 0.012
	var staerke := smoothstep(0.0, 1.0, _schwung)
	_glocke.rotation.x = sin(_zeit * 6.2) * 0.72 * staerke + wind
	_kloeppel.rotation.x = sin(_zeit * 6.2 - 0.9) * 0.50 * staerke + wind * 2.0
