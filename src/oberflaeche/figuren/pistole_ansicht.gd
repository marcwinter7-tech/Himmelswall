extends Node3D
## Eine Trommelpistole samt Hand. Für die linke Hand wird alles gespiegelt.

const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")

const RUHE := [Vector3(0.142, -0.190, -0.45), Vector3(1.0, 11.0, 4.0)]
const GEZIELT := [Vector3(0.0, -0.147, -0.44), Vector3(0.0, 0.0, 0.0)]
const RUHE_ZWEI := [Vector3(0.175, -0.190, -0.46), Vector3(1.0, 9.0, 6.0)]
const GEZIELT_ZWEI := [Vector3(0.105, -0.160, -0.45), Vector3(0.0, 2.0, 4.0)]
const TROMMEL := Vector3(0.0, 0.066, -0.075)
const HAHN := Vector3(0.0, 0.070, -0.012)
const GELENK := Vector3(0.0155, -0.065, 0.120)
const ELLBOGEN := Vector3(0.30, -0.42, 0.02)

var _halter: Node3D
var _trommel: Node3D
var _hahn: Node3D
var _arm: Node3D
var _lader: Node3D ## linke Hand mit Schnelllader, nur an der rechten Pistole
var _dreh := 0.0
var _dreh_soll := 0.0
var _hahn_weg := 0.0
var _seite := 1.0

func bauen(farbe: Color, seite: float) -> void:
	_seite = seite
	scale = Vector3(seite, 1.0, 1.0)
	_halter = Node3D.new()
	add_child(_halter)
	Stoff.ding("pistole", _halter, true)
	_trommel = Stoff.ding("pistole_trommel", _halter, true, TROMMEL)
	_hahn = Stoff.ding("pistole_hahn", _halter, true, HAHN)
	Stoff.ding("hand_pistole", _halter, true)
	_arm = Stoff.ding("arm", _halter, true, GELENK, farbe)
	_lader = Node3D.new()
	add_child(_lader)
	Stoff.ding("schnelllader", _lader, true, Vector3(0.0, 0.0, -0.028))
	var hand := Node3D.new()
	hand.scale = Vector3(-1.0, 1.0, 1.0)
	_lader.add_child(hand)
	Stoff.ding("hand_zug", hand, true)
	var arm := Stoff.ding("arm", hand, true, Vector3(0.026, -0.018, 0.168), farbe)
	arm.basis = Basis.looking_at(-Vector3(0.25, -0.35, 0.45), Vector3.UP)
	_lader.visible = false

func geschossen() -> void:
	_dreh_soll += TAU / 8.0
	_hahn_weg = 1.0

## laedt: 0 = nein, sonst Fortschritt 0 bis 1. zielt 0 bis 1.
func stellen(delta: float, laedt: float, zielt: float, zwei: bool) -> void:
	var a: Array = RUHE_ZWEI if zwei else RUHE
	var b: Array = GEZIELT_ZWEI if zwei else GEZIELT
	var o: Vector3 = a[0].lerp(b[0], zielt)
	var d: Vector3 = a[1].lerp(b[1], zielt)
	# Nachladen: Waffe kippt auf, Trommel schwenkt heraus, Schnelllader rein, zuschnappen
	var auf := smoothstep(0.02, 0.20, laedt) * (1.0 - smoothstep(0.80, 0.97, laedt))
	var raus := smoothstep(0.12, 0.26, laedt) * (1.0 - smoothstep(0.72, 0.80, laedt))
	o += Vector3(-0.055, 0.045, 0.02) * auf
	d += Vector3(34.0, 26.0, 26.0) * auf
	d.x -= sin(smoothstep(0.76, 0.92, laedt) * PI) * 7.0 # kleiner Ruck beim Zuklappen
	position = Vector3(o.x * _seite, o.y, o.z)
	rotation_degrees = Vector3(d.x, d.y * _seite, d.z * _seite)
	if laedt > 0.0 and laedt < 0.45:
		_dreh_soll += delta * 26.0 * raus
	_dreh = lerpf(_dreh, _dreh_soll, 1.0 - exp(-26.0 * delta))
	_hahn_weg = maxf(0.0, _hahn_weg - delta * 7.0)
	_trommel.position = TROMMEL + Vector3(-0.058, -0.012, 0.0) * raus
	_trommel.rotation.z = _dreh
	# Der Hahn schnappt nach vorn und spannt sich wieder
	_hahn.rotation_degrees.x = lerpf(26.0, -14.0, clampf(_hahn_weg * 1.6 - 0.3, 0.0, 1.0))
	_lader.visible = not zwei and laedt > 0.22 and laedt < 0.78
	if _lader.visible:
		var kommt := smoothstep(0.22, 0.48, laedt) * (1.0 - smoothstep(0.60, 0.78, laedt))
		_lader.position = _trommel.position + Vector3(0.0, 0.0, 0.046) + Vector3(-0.10, -0.20, 0.16) * (1.0 - kommt)
		_lader.rotation_degrees = Vector3(0.0, -18.0 * (1.0 - kommt), 0.0)
	var zu_mir := transform.affine_inverse()
	var e := zu_mir * Vector3(ELLBOGEN.x * _seite, ELLBOGEN.y, ELLBOGEN.z) - GELENK
	_arm.basis = Basis.looking_at(-e, Vector3.UP)

func muendung() -> Vector3:
	return transform * Vector3(0.0, 0.066, -0.285)
