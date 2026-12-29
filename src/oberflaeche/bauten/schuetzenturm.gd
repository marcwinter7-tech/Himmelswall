extends Node3D
## Ein Schützenturm mit seiner Helferin. Sie sucht sich Ziele, spannt, schießt mit "turmschuss" und winkt nach dem Aufbau.

const Orte := preload("res://src/daten/orte.gd")
const Werte := preload("res://src/daten/werte.gd")
const Geschosse := preload("res://src/logik/geschosse.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const Mensch := preload("res://src/oberflaeche/figuren/mensch.gd")
const Waffen := preload("res://src/oberflaeche/figuren/mensch_waffen.gd")
const Feder := preload("res://src/oberflaeche/figuren/feder.gd")
const PLATZ := Vector3(0.0, Orte.TURM_HOEHE, -0.30)
# Aufbau: Teil, Beginn, Dauer (Sekunden), Fallhöhe
const ABLAUF := [["turm_schuetze_unten", 0.0, 0.55, 0.0], ["turm_schuetze_oben", 0.45, 0.45, 5.0], ["turm_schuetze_dach", 0.85, 0.50, 7.0]]
const FERTIG := 1.55
const WINKEN := 3.2

var platz := 0
var _sitzung: Node
var _klang: Node
var _teile: Array[Node3D] = []
var _gelandet := [false, false, false]
var _wimpel: Node3D
var _figur: Mensch
var _waffen: Waffen
var _bau := 0.0
var _winken := 0.0
var _gier := 0.0
var _nick := -0.1
var _ladung := 0.0
var _pause := 0.0
var _ziel := 0
var _zeit := 0.0
var _ruck := Feder.new(3.4, 0.22) ## Dach und Wimpel zittern nach jedem Schuss leicht nach

func bauen(sitzung: Node, klang: Node, nr: int, sofort: bool) -> void:
	_sitzung = sitzung
	_klang = klang
	platz = nr
	position = Orte.TUERME[nr]
	for a: Array in ABLAUF:
		_teile.append(Stoff.ding(a[0], self, false))
	_wimpel = Stoff.ding("turm_wimpel", _teile[2], false, Vector3(0.0, Orte.TURM_HOEHE + 2.36 + 2.52, 0.0))
	_figur = Mensch.new()
	_figur.position = PLATZ
	add_child(_figur)
	_figur.bauen("mensch_b", Color("#3f8f6a") if nr % 2 == 0 else Color("#8a5aa8"))
	_waffen = Waffen.new()
	_waffen.bauen(_figur, false)
	_figur.nachlegen = minf(0.7, Werte.TUERME.schuetzenturm.takt * 0.55)
	# Eine kleine Lampe unterm Dach, sonst steht sie im Dunkeln
	var licht := OmniLight3D.new()
	licht.position = Vector3(0.0, Orte.TURM_HOEHE + 2.0, -0.7)
	licht.light_color = Color("#ffd9a0")
	licht.light_energy = 1.1
	licht.omni_range = 3.2
	_teile[1].add_child(licht)
	_bau = FERTIG + 1.0 if sofort else 0.0
	_winken = 0.0 if sofort else WINKEN
	if sofort:
		_gelandet = [true, true, true]
	_aufbau(0.0)
	_figur_stellen(0.0)

## Hier fliegt der Pfeil los
func pfeil_ort() -> Vector3:
	return to_global(PLATZ + Basis(Vector3.UP, _gier) * Vector3(0.0, 1.45, -0.6))

func geschossen(brocken_id: int) -> void:
	_ziel = brocken_id
	_zielen(1.0)
	_ladung = 0.0
	_pause = 0.22
	_waffen.geschossen()
	_ruck.stoss(Vector3(0.010, 0.16, 0.0), 0.2)
	if _klang:
		_klang.spiele("turm_schuss", global_position + PLATZ, -5.0)

func _process(delta: float) -> void:
	_zeit += delta
	if _bau < FERTIG + 1.0:
		_aufbau(delta)
	var r := _ruck.schritt(delta)
	_teile[2].rotation.x = r.x
	_wimpel.rotation.y = r.y + 0.5 + sin(_zeit * 0.7) * 0.35 + sin(_zeit * 2.3) * 0.08
	_figur_stellen(delta)

func _aufbau(delta: float) -> void:
	_bau += delta
	for i in ABLAUF.size():
		var a: Array = ABLAUF[i]
		var t := clampf((_bau - float(a[1])) / float(a[2]), 0.0, 1.0)
		var n := _teile[i]
		n.visible = t > 0.0
		if i == 0:
			# Das Gerüst schießt aus dem Boden und federt nach
			var f := 1.0 + 0.10 * sin(t * PI * 2.0) * (1.0 - t) if t >= 0.6 else smoothstep(0.0, 0.6, t)
			n.scale = Vector3(1.0, maxf(f, 0.02), 1.0)
		else:
			n.position.y = float(a[3]) * (1.0 - t * t)
			# beim Aufsetzen kurz zusammengedrückt
			var nach := clampf((_bau - float(a[1]) - float(a[2])) / 0.25, 0.0, 1.0)
			n.scale = Vector3.ONE + Vector3(0.05, 0.0, 0.05) * sin(nach * PI)
		if t >= 1.0 and not _gelandet[i]:
			_gelandet[i] = true
			if _klang:
				_klang.spiele("stein_setzen", global_position)
	var da := clampf((_bau - FERTIG) / 0.3, 0.0, 1.0)
	_figur.visible = da > 0.0
	_figur.scale = Vector3.ONE * maxf(0.01, da + 0.18 * sin(da * PI))

func _figur_stellen(delta: float) -> void:
	_pause = maxf(0.0, _pause - delta)
	var bereit := _bau >= FERTIG
	if bereit:
		_winken = maxf(0.0, _winken - delta)
	var winkt := _winken > 0.0 and bereit
	var kampf := false
	if winkt:
		# zum Kiosk und den Leuten auf der Mauer schauen
		var h := -position
		_gier = lerp_angle(_gier, atan2(-h.x, -(7.0 - position.z)), 1.0 - exp(-6.0 * delta))
		_nick = lerpf(_nick, -0.42, 1.0 - exp(-6.0 * delta))
	else:
		kampf = _sitzung.phase == "welle" and _suchen()
		if kampf:
			_zielen(1.0 - exp(-9.0 * delta))
			if _pause <= 0.0:
				_ladung = minf(1.0, _ladung + delta / (Werte.TUERME.schuetzenturm.takt * 0.72))
		else:
			_ladung = move_toward(_ladung, 0.0, delta * 3.0)
			_gier = lerp_angle(_gier, sin(_zeit * 0.35) * 0.7, 1.0 - exp(-2.0 * delta))
			_nick = lerpf(_nick, -0.18, 1.0 - exp(-2.0 * delta))
	# Zum Winken tritt sie an das Geländer zur Mauermitte
	var stelle := PLATZ + Vector3(-signf(position.x) * 0.80, 0.0, 0.55) * smoothstep(0.0, 1.0, _figur.winken)
	_figur.position = stelle
	_figur.rotation.y = _gier + PI
	_figur.zielt = kampf
	_figur.nick = _nick
	_figur.ladung = _ladung
	_figur.winken = move_toward(_figur.winken, 1.0 if winkt and _winken < WINKEN - 0.15 else 0.0, delta * 4.0)
	_figur.stellen(delta)
	_waffen.stellen(delta)

## Behält das Ziel, solange es lebt, sonst das nächste in Reichweite
func _suchen() -> bool:
	if _sitzung.brocken.has(_ziel) and _sitzung.brocken[_ziel].leben > 0.0:
		return true
	var nah: float = Werte.TUERME.schuetzenturm.reichweite
	_ziel = 0
	for b: RefCounted in _sitzung.brocken.values():
		var weit: float = b.ort.distance_to(position + PLATZ)
		if b.leben > 0.0 and weit < nah:
			nah = weit
			_ziel = b.id
	return _ziel > 0

func _zielen(anteil: float) -> void:
	if not _sitzung.brocken.has(_ziel):
		return
	var b: RefCounted = _sitzung.brocken[_ziel]
	var d := Geschosse.vorhalt(position + PLATZ + Vector3(0.0, 1.4, 0.0), b.mitte(), b.bewegung(), Werte.TUERME.schuetzenturm.pfeil_tempo, 9.0)
	_gier = lerp_angle(_gier, atan2(-d.x, -d.z), anteil)
	_nick = lerpf(_nick, asin(clampf(d.y, -1.0, 1.0)), anteil)
