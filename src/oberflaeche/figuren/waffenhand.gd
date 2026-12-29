extends Node3D
## Hält die Waffen vor die Kamera: Wechsel, Schwung beim Umsehen, Laufen, Springen und Landen. Den Rückstoß macht jede Waffe selbst.

const Waffe := preload("res://src/logik/waffe.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const Feder := preload("res://src/oberflaeche/figuren/feder.gd")
const BogenAnsicht := preload("res://src/oberflaeche/figuren/bogen_ansicht.gd")
const PistoleAnsicht := preload("res://src/oberflaeche/figuren/pistole_ansicht.gd")
const WECHSEL := 0.42 ## Sekunden für weg und wieder hoch
const RUHIG := 0.35 ## so viel Wucht bleibt, wenn "wackeln" aus ist

var art := "jagdbogen"
var wackeln_an := true:
	set(an):
		wackeln_an = an
		for x: Node3D in [_bogen, _rechts, _links]:
			x.wucht = 1.0 if an else RUHIG
var _soll := "jagdbogen"
var _wechsel := 1.0 ## 0..0.5 senken, 0.5..1 heben
var _bogen := BogenAnsicht.new()
var _rechts := PistoleAnsicht.new()
var _links := PistoleAnsicht.new()
var _schwung := Feder.new(3.0, 0.50) ## x, y = Drehtempo, dem die Waffe nachhängt
var _traegheit := Feder.new(2.6, 0.48) ## Lauftempo zur Seite, nach oben, nach hinten
var _stoss_ort := Feder.new(3.2, 0.42)
var _stoss_neigung := Feder.new(3.0, 0.40)
var _senken := Feder.new(1.6, 0.75)
var _rennt := 0.0
var _geschossen := 9.0 ## Sekunden seit dem letzten Schuss
var _zeit := 0.0
var _schritt := 0

func bauen(farbe: Color) -> void:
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
	_geschossen = 0.0
	if waffe.art == "jagdbogen":
		_bogen.losgelassen(ladung, pause)
	else:
		(_links if waffe.linke_hand else _rechts).geschossen()

## Nach einem Sprung sackt die Waffe durch und federt zurück
func gelandet(aufprall: float) -> void:
	var f := minf(aufprall, 9.0) * (1.0 if wackeln_an else RUHIG)
	_stoss_ort.stoss(Vector3(0.0, -0.0085, 0.0) * f)
	_stoss_neigung.stoss(Vector3(-1.1, 0.0, 0.5) * f)

## gang 0..1.4 wie stark man läuft, schritt = Schrittphase, blick = Drehung dieses Bildes in Radiant,
## tempo = Bewegung aus Sicht des Spielers (rechts, oben, zurück) in m/s
func stellen(delta: float, waffe: Waffe, team: RefCounted, zielt: float, gang: float, schritt: float, blick: Vector2, tempo: Vector3, weg: bool) -> void:
	var stark := 1.0 if wackeln_an else RUHIG
	var ruhig := not wackeln_an
	_zeit += delta
	_geschossen += delta
	var vorher := _wechsel
	_wechsel = minf(1.0, _wechsel + delta / WECHSEL)
	if vorher < 0.5 and _wechsel >= 0.5:
		art = _soll
		if art == "pistole":
			_rechts.vorwaermen()
			_links.vorwaermen()
	if vorher < 0.80 and _wechsel >= 0.80:
		# Die neue Waffe schwingt über und setzt sich
		_stoss_ort.stoss(Vector3(0.0, 0.016, 0.0) * stark)
		_stoss_neigung.stoss(Vector3(4.0, 0.0, -3.0) * stark)
	var zwei: bool = art == "pistole" and team.hat("beidhaendig")
	_zeigen(zwei)
	if waffe.art == art:
		if art == "jagdbogen":
			_bogen.stellen(delta, waffe.ladung, zielt, team.hat("zwei_finger"))
		else:
			var laedt := clampf(1.0 - waffe.laden_rest / waffe.laden_dauer, 0.001, 1.0) if waffe.laden_rest > 0.0 else 0.0
			_rechts.stellen(delta, laedt, zielt, zwei)
			if zwei:
				_links.stellen(delta, pow(laedt, 1.15) if laedt > 0.0 else 0.0, zielt, true)
	var ruhe := 1.0 - zielt * 0.7
	# Die Waffe hängt dem Blick hinterher und schwingt über, wenn man anhält
	var dreh := blick / maxf(delta, 0.001)
	var s := _schwung.schritt(delta, Vector3(clampf(dreh.x, -5.0, 5.0), clampf(dreh.y, -5.0, 5.0), 0.0), ruhig) * ruhe
	var t := _traegheit.schritt(delta, Vector3(clampf(tempo.x, -9.0, 9.0), clampf(tempo.y, -7.0, 7.0), clampf(tempo.z, -9.0, 9.0)), ruhig) * ruhe * stark
	# Laufen: liegende Acht, beim Aufsetzen ein kleiner Schlag
	var g := gang * ruhe * (1.0 if wackeln_an else 0.6)
	var auf := absf(sin(schritt))
	var o := Vector3(cos(schritt) * 0.013 * g, -auf * 0.014 * g, 0.0)
	var d := Vector3(auf * 0.7, cos(schritt) * 0.5, cos(schritt) * 1.1) * g
	if int(schritt / PI) != _schritt:
		_schritt = int(schritt / PI)
		_stoss_ort.stoss(Vector3(0.0, -0.0035, 0.0) * g * stark)
	# Rennen: Waffe quer vor den Körper, sobald sie gebraucht wird wieder hoch
	var gebraucht := waffe.ladung > 0.0 or waffe.laden_rest > 0.0 or _geschossen < 0.6 or zielt > 0.0
	_rennt = lerpf(_rennt, 0.0 if gebraucht else smoothstep(1.05, 1.35, gang), 1.0 - exp(-(16.0 if gebraucht else 7.0) * delta))
	var pistole := art == "pistole"
	o += Vector3(-0.025, -0.030, 0.045) * _rennt
	d += (Vector3(16.0, 13.0, 9.0) if pistole else Vector3(-9.0, 7.0, -13.0)) * _rennt
	# Atmen
	o.y += sin(_zeit * 1.55) * 0.0022 * ruhe * stark
	d.x += sin(_zeit * 1.55 - 0.6) * 0.30 * ruhe * stark
	# Trägheit: zur Seite kippen, beim Springen und Fallen nachhängen
	o += Vector3(s.x * 0.0060 - t.x * 0.0016, -s.y * 0.0050 - t.y * 0.0052, -t.z * 0.0014)
	d += Vector3(-s.y * 0.45 + t.y * 0.45, s.x * 0.80, s.x * 0.60 - t.x * 0.42)
	o += _stoss_ort.schritt(delta, Vector3.ZERO, ruhig)
	d += _stoss_neigung.schritt(delta, Vector3.ZERO, ruhig)
	# Wechsel: fällt immer schneller weg, die neue kommt zügig hoch und setzt sich
	var unten := 1.0 - absf(_wechsel * 2.0 - 1.0)
	unten *= unten
	o += Vector3(0.05, -0.42, 0.05) * unten + Vector3(0.0, -0.55, 0.0) * _senken.schritt(delta, Vector3(1.0 if weg else 0.0, 0.0, 0.0), ruhig).x
	d += Vector3(-36.0, 0.0, 14.0) * unten
	position = o
	rotation_degrees = d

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
