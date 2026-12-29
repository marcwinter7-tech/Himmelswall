extends Camera3D
## Die Augen des Spielers: Sichtfeld und Zoom, Kopfnicken, Landung, Wackeln, Vorbeugen über die Brüstung, Benommenheit.

const Orte := preload("res://src/daten/orte.gd")
const Feder := preload("res://src/oberflaeche/figuren/feder.gd")
const ZOOM := {"jagdbogen": 0.62, "pistole": 0.80}

var wackeln_an := true
var kopfnicken := 1.0
var _zoom := 1.0
var _beugen := 0.0
var _seitlich := 0.0
var _landung := 0.0
var _staerke := 0.0
var _dauer := 0.0
var _rest := 0.0
var _zeit := 0.0
var _schubs := Vector3.ZERO ## kurzer Stoß als Drehung in Radiant
var grund_fov := 66.0 ## Sichtfeld ohne Spannung und Rückstoß, danach richtet sich das Maustempo
var _ruck := Feder.new(4.6, 0.45) ## x = Sichtfeld in Grad, z = Rollen in Radiant. Beides ändert die Blickrichtung nicht.
var _spannung := 0.0
var _benommen := 0.0
var _sprung_weich := 0.0

func _init() -> void:
	near = 0.05
	far = 4000.0

func wackeln(staerke: float, dauer: float) -> void:
	if not wackeln_an:
		return
	if staerke >= _staerke * (_rest / maxf(_dauer, 0.01)):
		_staerke = staerke
		_dauer = dauer
		_rest = dauer

func schubs(drehung: Vector3) -> void:
	_schubs += drehung * (1.0 if wackeln_an else 0.35)

## Rückstoß, der das Zielen nicht stört: Die Bildmitte bleibt genau, wo sie ist
func rueckstoss(sichtfeld: float, rollen: float) -> void:
	if wackeln_an:
		_ruck.stoss(Vector3(sichtfeld, 0.0, rollen), 0.3)

func landung(wucht: float) -> void:
	_landung = minf(_landung + wucht * 0.018, 0.14)

## spannung = wie weit der Bogen gezogen ist. Alles Weitere zieht spieler.gd zusammen und ruft das hier einmal je Bild
func stellen(delta: float, ort: Vector3, gier: float, nick: float, zielt: float, waffe: String, sichtfeld: float, gang: float, phase: float, benommen: bool, bebt: bool, spannung := 0.0) -> void:
	_zeit += delta
	grund_fov = clampf(sichtfeld, 40.0, 110.0) * lerpf(1.0, ZOOM.get(waffe, 0.8), smoothstep(0.0, 1.0, zielt))
	# Unter Spannung zieht sich der Blick ein wenig zusammen, beim Schuss springt er auf
	_spannung = lerpf(_spannung, spannung if wackeln_an else 0.0, 1.0 - exp(-14.0 * delta))
	_ruck.schritt(delta)
	fov = grund_fov * (1.0 - 0.035 * _spannung * _spannung) + _ruck.wert.x
	_benommen = lerpf(_benommen, 1.0 if benommen else 0.0, 1.0 - exp(-(4.0 if benommen else 5.5) * delta))
	_landung = lerpf(_landung, 0.0, 1.0 - exp(-9.0 * delta))
	_schubs = _schubs.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * delta))
	# Vorbeugen: nah an der Brüstung und Blick steil nach unten
	var nah := 1.0 - smoothstep(1.75, 2.35, ort.z)
	var steil := smoothstep(deg_to_rad(18.0), deg_to_rad(48.0), -nick)
	var soll := nah * steil * (1.0 - _benommen) * smoothstep(0.35, 0.8, cos(gier))
	_beugen = lerpf(_beugen, soll, 1.0 - exp(-7.0 * delta))
	# Steht eine Zinne davor, schiebt sich der Kopf zuerst zur nächsten Lücke
	var luecke := roundf(ort.x / Orte.ZINNEN_ABSTAND) * Orte.ZINNEN_ABSTAND
	var frei := (Orte.ZINNEN_ABSTAND - Orte.ZINNE_BREITE) * 0.5 - 0.3
	var quer := clampf(ort.x, luecke - frei, luecke + frei) - ort.x
	_seitlich = lerpf(_seitlich, quer, 1.0 - exp(-9.0 * delta))
	var vor := maxf(ort.z + 0.22, 0.0) * smoothstep(0.25, 1.0, _beugen)
	var p := ort + Vector3(_seitlich * smoothstep(0.0, 0.45, _beugen), Orte.AUGEN + 0.16 * _beugen, -vor)
	# Kopfnicken
	var g := gang * kopfnicken * (1.0 - 0.6 * zielt)
	var rechts := Vector3(cos(gier), 0.0, -sin(gier))
	p += rechts * cos(phase) * 0.022 * g
	p.y += (absf(sin(phase)) - 0.6) * 0.045 * g - _landung
	# Benommen: man sinkt in die Knie und alles schwankt
	p.y -= 0.85 * _benommen
	p += rechts * sin(_zeit * 1.9) * 0.10 * _benommen
	var d := Vector3(nick, gier, _ruck.wert.z) + _schubs
	d.x += (sin(_zeit * 2.3) * 0.07 - 0.16) * _benommen
	d.z += sin(_zeit * 1.7) * 0.16 * _benommen - cos(phase) * 0.0035 * g
	if _rest > 0.0:
		_rest -= delta
		var s := _staerke * clampf(_rest / _dauer, 0.0, 1.0)
		d += Vector3(sin(_zeit * 47.0) + sin(_zeit * 31.0), sin(_zeit * 41.0) + cos(_zeit * 29.0), sin(_zeit * 37.0)) * s * 0.011
		p += Vector3(sin(_zeit * 43.0), cos(_zeit * 53.0), 0.0) * s * 0.02
	if bebt and wackeln_an:
		d += Vector3(sin(_zeit * 23.0), sin(_zeit * 19.0), sin(_zeit * 27.0)) * 0.0022
		p.y += sin(_zeit * 33.0) * 0.012
	d.x = clampf(d.x, -1.565, 1.565)
	position = p
	rotation = d
