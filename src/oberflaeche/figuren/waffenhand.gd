extends Node3D
## Hält die Waffen vor die Kamera: Wechsel, Schwung beim Umsehen und Laufen, Rückstoß, Absenken.

const Werte := preload("res://src/daten/werte.gd")
const Waffe := preload("res://src/logik/waffe.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const BogenAnsicht := preload("res://src/oberflaeche/figuren/bogen_ansicht.gd")
const PistoleAnsicht := preload("res://src/oberflaeche/figuren/pistole_ansicht.gd")
const WECHSEL := 0.42 ## Sekunden für weg und wieder hoch

var art := "jagdbogen"
var _soll := "jagdbogen"
var _wechsel := 1.0 ## 0..0.5 senken, 0.5..1 heben
var _bogen: BogenAnsicht
var _rechts: PistoleAnsicht
var _links: PistoleAnsicht
var _schwung := Vector2.ZERO
var _rueck := 0.0 ## Rückstoß nach hinten
var _hoch := 0.0 ## Hochschlagen
var _hub := 0.0
var _senken := 0.0

func bauen(farbe: Color) -> void:
	_bogen = BogenAnsicht.new()
	_rechts = PistoleAnsicht.new()
	_links = PistoleAnsicht.new()
	for x: Node3D in [_bogen, _rechts, _links]:
		add_child(x)
	_bogen.bauen(farbe)
	_rechts.bauen(farbe, 1.0)
	_links.bauen(farbe, -1.0)
	_zeigen(false)

func wechseln(neu: String) -> void:
	if neu == _soll:
		return
	_soll = neu
	_wechsel = 1.0 - _wechsel if _wechsel > 0.5 else _wechsel

## Während des Wechsels wird nicht geschossen
func bereit() -> bool:
	return art == _soll and _wechsel > 0.85

func geschossen(waffe: Waffe, ladung: float, pause: float) -> void:
	if waffe.art == "jagdbogen":
		_bogen.losgelassen(ladung, pause)
		_rueck = 0.35 + ladung * 0.5
		_hoch = ladung * 0.35
	else:
		(_links if waffe.linke_hand else _rechts).geschossen()
		_rueck = 1.0
		_hoch = minf(_hoch + 0.8, 1.6)

## gang 0..1 wie stark man läuft, schritt = Schrittphase, blick = Drehung dieses Bildes in Radiant, fall = Tempo nach oben
func stellen(delta: float, waffe: Waffe, team: RefCounted, zielt: float, gang: float, schritt: float, blick: Vector2, fall: float, weg: bool) -> void:
	var vorher := _wechsel
	_wechsel = minf(1.0, _wechsel + delta / WECHSEL)
	if vorher < 0.5 and _wechsel >= 0.5:
		art = _soll
	var zwei: bool = art == "pistole" and team.hat("beidhaendig")
	_zeigen(zwei)
	if waffe.art == art:
		if art == "jagdbogen":
			_bogen.stellen(delta, waffe.ladung, zielt, team.hat("zwei_finger"))
		else:
			var laedt := clampf(1.0 - waffe.laden_rest / waffe.laden_dauer, 0.001, 1.0) if waffe.laden_rest > 0.0 else 0.0
			_rechts.stellen(delta, laedt, zielt, zwei)
			if zwei:
				_links.stellen(delta, laedt, zielt, true)
	# Die Waffe hinkt dem Blick etwas hinterher
	var ruhig := 1.0 - zielt * 0.7
	var tempo := blick / maxf(delta, 0.001)
	_schwung = _schwung.lerp(Vector2(clampf(tempo.x, -5.0, 5.0), clampf(tempo.y, -5.0, 5.0)), 1.0 - exp(-9.0 * delta))
	_rueck = move_toward(_rueck, 0.0, delta * (0.6 + _rueck * 9.0))
	_hoch = move_toward(_hoch, 0.0, delta * (0.5 + _hoch * 7.0))
	_hub = lerpf(_hub, clampf(fall * 0.006, -0.05, 0.05), 1.0 - exp(-10.0 * delta))
	_senken = lerpf(_senken, 1.0 if weg else 0.0, 1.0 - exp(-7.0 * delta))
	var g := gang * ruhig
	var o := Vector3(cos(schritt) * 0.010 * g, -absf(sin(schritt)) * 0.011 * g, 0.0)
	o += Vector3(_schwung.x * 0.0055, -_schwung.y * 0.0045, 0.0) * ruhig
	o.y -= _hub * ruhig
	var pistole := art == "pistole"
	o += Vector3(0.0, 0.006 if pistole else 0.0, 0.052 if pistole else 0.018) * _rueck
	var unten := sin(clampf(_wechsel, 0.0, 1.0) * PI)
	o += Vector3(0.05, -0.42, 0.05) * unten + Vector3(0.0, -0.55, 0.0) * _senken
	position = o
	rotation = Vector3(_hoch * (0.17 if pistole else 0.03) - _schwung.y * 0.006 - unten * 0.6, _schwung.x * 0.012, _schwung.x * 0.008 + cos(schritt) * 0.008 * g)

func _zeigen(zwei: bool) -> void:
	_bogen.visible = art == "jagdbogen"
	_rechts.visible = art == "pistole"
	_links.visible = zwei

## Wo der Schuss sichtbar die Waffe verlässt, in der Welt. Rechnet vom Sichtfeld der Waffe auf das der Kamera um.
func muendung(kamera: Camera3D, links: bool) -> Vector3:
	var p: Vector3 = _bogen.muendung() if art == "jagdbogen" else (_links if links else _rechts).muendung()
	p = transform * p
	var f := tan(deg_to_rad(kamera.fov * 0.5)) / Stoff.sicht()
	return kamera.global_transform * Vector3(p.x * f, p.y * f, p.z)
