extends Node3D
## Eine Trommelpistole samt Hand. Für die linke Hand wird alles gespiegelt.

const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const Feder := preload("res://src/oberflaeche/figuren/feder.gd")
const Feuer := preload("res://src/oberflaeche/figuren/muendungsfeuer.gd")

const RUHE := [Vector3(0.142, -0.190, -0.45), Vector3(1.0, 11.0, 4.0)]
const GEZIELT := [Vector3(0.0, -0.147, -0.44), Vector3(0.0, 0.0, 0.0)]
const RUHE_ZWEI := [Vector3(0.175, -0.190, -0.46), Vector3(1.0, 9.0, 6.0)]
const GEZIELT_ZWEI := [Vector3(0.105, -0.160, -0.45), Vector3(0.0, 2.0, 4.0)]
const TROMMEL := Vector3(0.0, 0.066, -0.075)
const HAHN := Vector3(0.0, 0.070, -0.012)
const GELENK := Vector3(0.0155, -0.065, 0.120)
const ELLBOGEN := Vector3(0.30, -0.42, 0.02)
const MUENDUNG := Vector3(0.0, 0.066, -0.285)
const HANDBALLEN := Vector3(0.0, -0.055, 0.070) ## um diesen Punkt schlägt die Waffe hoch
# Nachladen, Anteil der Ladezeit. Die drei Rucke liegen auf den Klicks im Klang "pistole_laden".
const AUFGEKLAPPT := 0.10
const EINGESTECKT := 0.50
const ZUGESCHNAPPT := 0.85

var wucht := 1.0 ## kleiner, wenn "wackeln" aus ist
var _halter: Node3D
var _trommel: Node3D
var _hahn: Node3D
var _arm: Node3D
var _lader: Node3D ## linke Hand mit Schnelllader, nur an der rechten Pistole
var _feuer: Feuer
var _ort := Feder.new(5.6, 0.60, RUHE[0])
var _neigung := Feder.new(5.2, 0.56, RUHE[1])
var _ruck_ort := Feder.new(5.0, 0.42)
var _ruck_neigung := Feder.new(4.4, 0.40)
var _dreh := Feder.new(9.0, 0.42) ## x = Winkel der Trommel
var _dreh_soll := 0.0
var _hahn_weg := 0.0
var _seite := 1.0
var _zielt := 0.0
var _laedt_vorher := 0.0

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
	_feuer = Feuer.new()
	_feuer.position = MUENDUNG
	_halter.add_child(_feuer)
	_feuer.bauen(true)
	_lader = Node3D.new()
	_halter.add_child(_lader)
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
	# Beim Zielen schlägt sie mehr nach hinten als nach oben, damit man das Ziel im Blick behält
	var hoch := lerpf(1.0, 0.36, _zielt) * wucht * randf_range(0.9, 1.1)
	_ruck_ort.stoss(Vector3(0.0, 0.010 * hoch, lerpf(0.075, 0.062, _zielt) * wucht), 0.45)
	_ruck_neigung.stoss(Vector3(17.0, randf_range(-2.5, 1.0), randf_range(-5.0, -1.5)) * hoch, 0.35)
	_feuer.zuenden(lerpf(1.0, 0.55, _zielt))

## Alles, was erst beim Schuss erscheint, einmal winzig zeigen, damit dann nichts stockt
func vorwaermen() -> void:
	_feuer.zuenden(0.02)

## laedt: 0 = nein, sonst Fortschritt 0 bis 1. zielt 0 bis 1.
func stellen(delta: float, laedt: float, zielt: float, zwei: bool) -> void:
	var ruhig := wucht < 1.0
	_zielt = zielt
	var a: Array = RUHE_ZWEI if zwei else RUHE
	var b: Array = GEZIELT_ZWEI if zwei else GEZIELT
	var o: Vector3 = a[0].lerp(b[0], zielt)
	var d: Vector3 = a[1].lerp(b[1], zielt)
	# Nachladen: Waffe kippt auf, Trommel schwenkt heraus, Schnelllader rein, aus dem Handgelenk zuschnappen
	var auf := smoothstep(0.0, 0.14, laedt) * (1.0 - smoothstep(0.82, 0.96, laedt))
	var zu := clampf((laedt - 0.74) / (ZUGESCHNAPPT - 0.74), 0.0, 1.0)
	var raus := ease(clampf(laedt / 0.20, 0.0, 1.0), 0.4) * (1.0 - zu * zu)
	o += Vector3(0.015 if zwei else -0.055, 0.045, 0.02) * auf # zu zweit bleibt jede auf ihrer Seite
	d += Vector3(34.0, 8.0 if zwei else 26.0, 26.0) * auf
	d += Vector3(8.0, -6.0, 9.0) * sin(smoothstep(0.62, ZUGESCHNAPPT, laedt) * PI) # ausholen
	_rucke(laedt)
	_ort.schritt(delta, o, ruhig)
	_neigung.schritt(delta, d, ruhig)
	position = Vector3(_ort.wert.x * _seite, _ort.wert.y, _ort.wert.z)
	rotation_degrees = Vector3(_neigung.wert.x, _neigung.wert.y * _seite, _neigung.wert.z * _seite)
	var kipp := _ruck_neigung.schritt(delta, Vector3.ZERO, ruhig) * (PI / 180.0)
	_halter.rotation = kipp
	_halter.position = _ruck_ort.schritt(delta, Vector3.ZERO, ruhig) + HANDBALLEN - _halter.basis * HANDBALLEN
	if laedt > 0.0 and laedt < 0.45:
		_dreh_soll += delta * 26.0 * raus
	_dreh.schritt(delta, Vector3(_dreh_soll, 0.0, 0.0), ruhig)
	_hahn_weg = maxf(0.0, _hahn_weg - delta * 6.0)
	_trommel.position = TROMMEL + Vector3(-0.058, -0.012, 0.0) * raus
	_trommel.rotation.z = _dreh.wert.x
	# Der Hahn schnappt nach vorn und spannt sich wieder
	_hahn.rotation_degrees.x = lerpf(26.0, -14.0, clampf(_hahn_weg * 1.8 - 0.4, 0.0, 1.0))
	_lader.visible = not zwei and laedt > 0.20 and laedt < 0.76
	if _lader.visible:
		# holt aus, stößt zu, lässt los und verschwindet nach unten
		var hin := clampf((laedt - 0.20) / (EINGESTECKT - 0.20), 0.0, 1.0)
		var fern := 1.0 - hin * hin * (3.0 - 2.0 * hin) if hin < 0.7 else (1.0 - 0.784) * (1.0 - pow((hin - 0.7) / 0.3, 2.0))
		var weg := smoothstep(0.58, 0.76, laedt)
		_lader.position = _trommel.position + Vector3(0.0, 0.0, 0.046) + Vector3(-0.10, -0.20, 0.16) * fern + Vector3(-0.12, -0.26, 0.12) * weg
		_lader.rotation_degrees = Vector3(0.0, -18.0 * maxf(fern, weg), 0.0)
	var zu_mir := (transform * _halter.transform).affine_inverse()
	var e := zu_mir * Vector3(ELLBOGEN.x * _seite, ELLBOGEN.y, ELLBOGEN.z) - GELENK
	_arm.basis = Basis.looking_at(-e, Vector3.UP)

func _rucke(laedt: float) -> void:
	if _laedt_vorher < AUFGEKLAPPT and laedt >= AUFGEKLAPPT:
		_ruck_neigung.stoss(Vector3(2.0, 2.0, 7.0) * wucht)
	if _laedt_vorher < EINGESTECKT and laedt >= EINGESTECKT:
		_ruck_ort.stoss(Vector3(0.0, -0.006, -0.026) * wucht, 0.3)
		_ruck_neigung.stoss(Vector3(-5.0, 0.0, -2.0) * wucht)
	if _laedt_vorher < ZUGESCHNAPPT and laedt >= ZUGESCHNAPPT:
		_ruck_ort.stoss(Vector3(0.012, 0.004, 0.0) * wucht, 0.3)
		_ruck_neigung.stoss(Vector3(3.0, 3.0, -13.0) * wucht, 0.2)
	_laedt_vorher = laedt

func muendung() -> Vector3:
	return transform * _halter.transform * MUENDUNG
