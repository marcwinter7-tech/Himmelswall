extends Node3D
## Eine Menschenfigur mit freier Haltung: laufen, zielen, winken, benommen sitzen. Blick nach +z.
## Die Bewegung rechnet assets/shader/mensch.gdshaderinc, hier stehen dieselben Gelenke, damit Waffen in den Händen sitzen.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Feder := preload("res://src/oberflaeche/figuren/feder.gd")
const FIGUR := preload("res://assets/shader/mensch.gdshader")
const UMRISS := preload("res://assets/shader/mensch_umriss.gdshader")

const SCHULTER := Vector3(0.285, 1.232, 0.0)
const OBERARM := Vector3(0.033, -0.212, -0.012) ## Schulter bis Ellbogen
const UNTERARM := Vector3(0.004, -0.285, 0.044) ## Ellbogen bis Faust
const HUEFTE := Vector3(0.0, 0.80, 0.0)
# Nach dem Bogenschuss, Anteile von nachlegen: Hand schwingt aus, greift zum Köcher, legt den Pfeil auf
const AUSGESCHWUNGEN := 0.24
const AM_KOECHER := 0.60

# Ziele, alles wird weich nachgeführt
var zielt := false ## Waffe im Anschlag
var waffe := "jagdbogen"
var beidhaendig := false
var ladung := 0.0
var nick := 0.0 ## Blick nach oben positiv
var kopf_dreh := 0.0
var winken := 0.0
var sitzen := 0.0
var lauf := Vector2.ZERO ## Tempo in Figurenrichtung: x seitlich (+x der Figur), y nach vorn, in m/s
var hoch := 0.0 ## Höhe über dem Boden beim Springen
var nachlegen := 0.7 ## Sekunden vom Schuss bis der nächste Pfeil auf der Sehne liegt

var hand_links := Transform3D() ## linke Hand (bei +x), im Raum der Figur
var hand_rechts := Transform3D()
var anschlag := 0.0 ## 0 locker, 1 im Anschlag
var ruck := Vector3.ZERO ## Rückstoß: x = Waffe zurück, y = Waffe hoch, z = Oberkörper zurück
var aufgelegt := 1.0 ## 0 = eben geschossen, 1 = der nächste Pfeil liegt auf

static var _stoffe := {}

var _bild: MeshInstance3D
var _phase := 0.0
var _gang := 0.0
var _zeit := 0.0
var _richtung := Vector2(0.0, 1.0)
var _blinzeln := 2.0
var _wehen := 0.0
var _ruck := Feder.new(4.0, 0.40)
var _lehnen := Feder.new(2.2, 0.42) ## x = Vorbeugen beim Laufen, y = in die Knie nach einem Sprung
var _hoch_vorher := 0.0
var _fall := 0.0
var _koecher := Vector3(-0.36, 0.98, -0.02) ## am Gürtel, bei der Helferin auf dem Rücken

static func stoff(toenung: Color) -> ShaderMaterial:
	if not _stoffe.has(toenung):
		var m := ShaderMaterial.new()
		m.shader = FIGUR
		m.set_shader_parameter("toenung", toenung)
		var u := ShaderMaterial.new()
		u.shader = UMRISS
		m.next_pass = u
		_stoffe[toenung] = m
	return _stoffe[toenung]

func bauen(art: String, toenung: Color) -> void:
	_bild = Modelle.ding(art, self, Vector3.ZERO, 0.0, 1.0, stoff(toenung))
	_bild.extra_cull_margin = 1.0
	if art == "mensch_b":
		_koecher = Vector3(-0.20, 1.60, -0.16)
	_zeit = randf() * 20.0
	stellen(0.0)

## Rückstoß eines Schusses, kraft 0 bis 1
func geschossen(kraft: float) -> void:
	aufgelegt = 0.0
	if waffe == "jagdbogen":
		_ruck.stoss(Vector3(-0.055, 0.02, 0.07) * kraft, 0.3)
	else:
		_ruck.stoss(Vector3(0.10, 0.095, 0.075) * kraft, 0.35)

func stellen(delta: float) -> void:
	_zeit += delta
	var weich := 1.0 - exp(-9.0 * delta) if delta > 0.0 else 1.0
	anschlag = lerpf(anschlag, 1.0 if zielt and sitzen < 0.3 else 0.0, weich)
	ruck = _ruck.schritt(delta)
	aufgelegt = minf(1.0, aufgelegt + delta / nachlegen * (2.2 if ladung > 0.02 else 1.0))
	# Nach dem Sprung geht man kurz in die Knie
	if delta > 0.0:
		if hoch <= 0.02 and _hoch_vorher > 0.02:
			_lehnen.stoss(Vector3(0.0, clampf(_fall * 0.045, 0.0, 0.22), 0.0), 0.2)
		_fall = (_hoch_vorher - hoch) / delta
		_hoch_vorher = hoch
	var tempo := lauf.length()
	_gang = lerpf(_gang, clampf(tempo / 4.5, 0.0, 1.25) * (1.0 - sitzen), weich)
	if tempo > 0.3:
		_richtung = _richtung.lerp(lauf / tempo, weich)
	_phase = fmod(_phase + delta * lerpf(5.0, 11.5, clampf(tempo / 8.6, 0.0, 1.0)) * (1.0 if tempo > 0.2 else 0.0), TAU)
	_wehen = lerpf(_wehen, clampf(lauf.y / 8.0, -0.2, 1.0), 1.0 - exp(-4.0 * delta))
	_blinzeln -= delta
	if _blinzeln < -0.13:
		_blinzeln = randf_range(1.5, 5.0)
	var atem := sin(_zeit * 1.7)

	# Oberkörper: beim Bogen steht man seitlich, die linke Schulter vorn
	var bogen := waffe == "jagdbogen"
	var dreh := (-0.85 if bogen else 0.30) * anschlag + sin(_phase) * 0.10 * _gang * (1.0 - anschlag)
	var lehnen := _lehnen.schritt(delta, Vector3(0.13 * _gang * clampf(_richtung.y, -0.4, 1.0), 0.0, 0.0))
	var sitz := clampf(sitzen + maxf(lehnen.y, 0.0), 0.0, 1.0)
	dreh += ruck.z * (0.9 if bogen else 0.7) * anschlag
	var vor := lehnen.x + atem * 0.008 - ruck.z * anschlag - nick * 0.25 * anschlag + 0.22 * sitz + sin(_zeit * 2.1) * 0.07 * sitzen
	var rumpf := Basis(Vector3.RIGHT, vor) * Basis(Vector3.UP, dreh)
	var huepf := absf(cos(_phase)) * 0.045 * _gang + hoch

	# Wo die Hände hin sollen (Figurenraum, noch ohne Hüpfen)
	var ziel := Vector3(0.0, sin(nick), cos(nick))
	var schwung := sin(_phase) * 0.20 * _gang
	var l := Vector3(0.36, 0.74 + atem * 0.004, 0.10 - schwung)
	var r := Vector3(-0.36, 0.74 + atem * 0.004, 0.10 + schwung)
	var pol_l := Vector3(0.5, 0.0, -1.0)
	var pol_r := Vector3(-0.5, 0.0, -1.0)
	if anschlag > 0.001:
		var al: Vector3
		var ar: Vector3
		if bogen:
			var zittern := sin(_zeit * 33.0) * 0.004 * smoothstep(0.9, 1.0, ladung)
			al = Vector3(0.03, 1.40 + zittern, 0.02) + ziel * (0.60 - ruck.x) + Vector3(0.0, ruck.y, 0.0)
			ar = _zughand(al, ziel)
			pol_r = pol_r.lerp(Vector3(-1.0, 0.25, -0.4), anschlag)
		else:
			ar = Vector3(-0.10, 1.38, 0.0) + ziel * (0.55 - ruck.x) + Vector3(0.0, ruck.y, 0.0)
			al = ar * Vector3(-1.0, 1.0, 1.0) if beidhaendig else ar + Vector3(0.055, -0.045, -0.01)
			pol_r = pol_r.lerp(Vector3(-0.6, -1.0, 0.0), anschlag)
			pol_l = pol_l.lerp(Vector3(0.6, -1.0, 0.0), anschlag)
		l = l.lerp(al, anschlag)
		r = r.lerp(ar, anschlag)
	if winken > 0.0:
		var w := smoothstep(0.0, 1.0, winken)
		r = r.lerp(Vector3(-0.50 + sin(_zeit * 9.5) * 0.14, 1.68, 0.10), w)
		pol_r = pol_r.lerp(Vector3(-1.0, -0.4, 0.0), w)
	if sitzen > 0.0:
		# Eine Hand am Kopf, die andere stützt
		r = r.lerp(Vector3(-0.17, 1.44, 0.17), sitzen)
		l = l.lerp(Vector3(0.38, 0.72, 0.02), sitzen)
	var ql := _arm(l, 1.0, rumpf, pol_l)
	var qr := _arm(r, -1.0, rumpf, pol_r)
	var runter := Vector3(0.0, huepf - 0.565 * sitz, 0.0)
	hand_links = Transform3D(rumpf * ql[0] * Basis(Vector3.RIGHT, -ql[1]), _faust(ql, 1.0, rumpf) + runter)
	hand_rechts = Transform3D(rumpf * qr[0] * Basis(Vector3.RIGHT, -qr[1]), _faust(qr, -1.0, rumpf) + runter)

	var kn := -nick * (0.75 if anschlag > 0.5 else 0.6) + 0.30 * sitzen + sin(_zeit * 2.1 + 0.6) * 0.10 * sitzen
	var ql4: Quaternion = (ql[0] as Basis).get_rotation_quaternion()
	var qr4: Quaternion = (qr[0] as Basis).get_rotation_quaternion()
	_setzen("arm_rechts", Vector4(ql4.x, ql4.y, ql4.z, ql4.w))
	_setzen("arm_links", Vector4(qr4.x, qr4.y, qr4.z, qr4.w))
	_setzen("beugen", Vector4(qr[1], ql[1], vor, dreh))
	_setzen("kopf", Vector4(kn - vor * 0.7, kopf_dreh - dreh * 0.92, sin(_zeit * 1.6) * 0.16 * sitzen + sin(_zeit * 0.7) * 0.02, 1.0 if _blinzeln < 0.0 else sitzen * 0.45))
	_setzen("beine", Vector4(_phase, _gang, _richtung.x, _richtung.y))
	_setzen("lage", Vector4(sitz, 0.10 + ruck.z * 1.2 + _wehen * 0.75 + clampf(hoch, 0.0, 0.6) * 0.5, 0.25 + _gang, huepf))

## Die Hand an der Sehne: ziehen, nach dem Schuss ausschwingen, neuen Pfeil aus dem Köcher holen
func _zughand(bogenhand: Vector3, ziel: Vector3) -> Vector3:
	var da := bogenhand - ziel * (0.21 + 0.34 * ladung) + Vector3(-0.015, 0.05, 0.0)
	if aufgelegt >= 1.0:
		return da
	var hinten := bogenhand - ziel * 0.72 + Vector3(-0.13, 0.07, 0.0)
	if aufgelegt < AUSGESCHWUNGEN:
		var t := 1.0 - pow(1.0 - aufgelegt / AUSGESCHWUNGEN, 3.0)
		return (bogenhand - ziel * 0.55 + Vector3(-0.015, 0.05, 0.0)).lerp(hinten, t)
	if aufgelegt < AM_KOECHER:
		return hinten.lerp(_koecher, smoothstep(AUSGESCHWUNGEN, AM_KOECHER, aufgelegt))
	var t := smoothstep(AM_KOECHER, 1.0, aufgelegt)
	return _koecher.lerp(da, t) + Vector3(-0.10, 0.06, 0.0) * sin(t * PI)

func _setzen(name: String, wert: Vector4) -> void:
	_bild.set_instance_shader_parameter(name, wert)

## Zwei-Knochen-Rechnung: [Drehung der Schulter, Winkel im Ellbogen]. ziel im Figurenraum, pol = wohin der Ellbogen zeigt
func _arm(ziel: Vector3, seite: float, rumpf: Basis, pol: Vector3) -> Array:
	var s := Vector3(SCHULTER.x * seite, SCHULTER.y, SCHULTER.z)
	var zurueck := rumpf.inverse()
	var t := zurueck * (ziel - HUEFTE) + HUEFTE - s
	var oa := Vector3(OBERARM.x * seite, OBERARM.y, OBERARM.z)
	var ua := Vector3(UNTERARM.x * seite, UNTERARM.y, UNTERARM.z)
	var a := oa.length()
	var b := ua.length()
	var weit := clampf(t.length(), absf(a - b) + 0.03, a + b - 0.004)
	var knick := acos(clampf((weit * weit - a * a - b * b) / (2.0 * a * b), -1.0, 1.0))
	var e := oa + Basis(Vector3.RIGHT, -knick) * ua
	var la := e.normalized()
	var lu := (oa - la * oa.dot(la))
	lu = Vector3.BACK * -1.0 if lu.length_squared() < 0.000001 else lu.normalized()
	lu = (lu - la * lu.dot(la)).normalized()
	var wa := t.normalized()
	var p := zurueck * pol
	var wu := p - wa * p.dot(wa)
	wu = wa.cross(Vector3.RIGHT).normalized() if wu.length_squared() < 0.0001 else wu.normalized()
	return [Basis(wa, wu, wa.cross(wu)) * Basis(la, lu, la.cross(lu)).transposed(), knick]

func _faust(q: Array, seite: float, rumpf: Basis) -> Vector3:
	var s := Vector3(SCHULTER.x * seite, SCHULTER.y, SCHULTER.z)
	var oa := Vector3(OBERARM.x * seite, OBERARM.y, OBERARM.z)
	var ua := Vector3(UNTERARM.x * seite, UNTERARM.y, UNTERARM.z)
	return rumpf * (s + (q[0] as Basis) * (oa + Basis(Vector3.RIGHT, -float(q[1])) * ua) - HUEFTE) + HUEFTE

## Kopfhöhe für Namensschild und Sternchen
func scheitel() -> float:
	return 1.82 - 0.565 * sitzen + hoch
