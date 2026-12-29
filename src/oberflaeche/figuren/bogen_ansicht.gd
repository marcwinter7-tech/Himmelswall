extends Node3D
## Der Jagdbogen in den eigenen Händen: Bogen, Sehne, Pfeile, beide Hände. Wird jedes Bild von der Waffenhand gestellt.

const Form := preload("res://src/oberflaeche/figuren/bogen_form.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const Feder := preload("res://src/oberflaeche/figuren/feder.gd")

# Lage des Griffs vor der Kamera und Neigung (Grad um x, y, z)
const RUHE := [Vector3(0.235, -0.275, -0.80), Vector3(-4.0, 6.0, -50.0)]
const GESPANNT := [Vector3(0.225, -0.225, -0.86), Vector3(0.0, 0.5, -24.0)]
const GEZIELT := [Vector3(0.120, -0.185, -0.74), Vector3(0.0, 0.0, -20.0)]
const ELLBOGEN_LINKS := Vector3(-0.27, -0.50, -0.26)
const ELLBOGEN_RECHTS := Vector3(0.46, -0.42, 0.10)
const GELENK_LINKS := Vector3(-0.050, -0.024, 0.088) ## Handgelenk im Raum des Bogens
const GELENK_RECHTS := Vector3(0.026, -0.018, 0.168)
# Weg der rechten Hand nach dem Schuss, im Raum der Kamera: ausschwingen, zum Köcher, mit neuem Pfeil zurück
const AUSSCHWUNG := Vector3(0.055, 0.030, 0.13)
const KOECHER := Vector3(0.19, -0.37, 0.10)
const HOLEN_AB := 0.30 ## ab hier sinkt die Hand zum Köcher
const HOLEN_AUF := 0.56 ## ab hier kommt sie mit dem Pfeil hoch
const NACHHALTEN := 0.20 ## Sekunden, die der Bogen nach dem Schuss noch im Anschlag bleibt

var wucht := 1.0 ## kleiner, wenn "wackeln" aus ist
var _bogen: MeshInstance3D
var _sehnen: Array[MeshInstance3D] = []
var _pfeile: Array[MeshInstance3D] = []
var _rechts: Node3D
var _arm_links: Node3D
var _arm_rechts: Node3D
var _ort := Feder.new(5.0, 0.62, RUHE[0])
var _neigung := Feder.new(4.6, 0.58, RUHE[1])
var _stoss_ort := Feder.new(5.0, 0.34)
var _stoss_neigung := Feder.new(4.2, 0.32)
var _schnalzen := Feder.new(13.0, 0.13) ## x = Auszug der losgelassenen Sehne in Metern
var _zittern := 0.0 ## feines Sirren der Sehne nach dem Schuss
var _zeit := 0.0
var _holen := 1.0 ## 0 = eben losgelassen, 1 = Pfeil liegt auf der Sehne
var _holdauer := 0.3
var _zug := 0.0 ## sichtbare Spannung 0 bis 1
var _zug_los := 0.0 ## Spannung im Augenblick des Loslassens
var _nachhalten := 0.0
var _voll := 0.0 ## Sekunden unter voller Spannung

func bauen(farbe: Color) -> void:
	_bogen = Stoff.ding("bogen", self, true)
	Stoff.ding("hand_bogen", self, true)
	for i in 2:
		_sehnen.append(Stoff.sehne(self, true))
	for i in 2:
		_pfeile.append(Stoff.ding("pfeil", self, true))
	_rechts = Node3D.new()
	add_child(_rechts)
	Stoff.ding("hand_zug", _rechts, true)
	_arm_links = Stoff.ding("arm", self, true, GELENK_LINKS, farbe)
	_arm_rechts = Stoff.ding("arm", _rechts, true, GELENK_RECHTS, farbe)

## Der Schuss ist raus: Der Bogen springt nach vorn, die Sehne schnalzt, die Hand schwingt aus und holt den nächsten Pfeil
func losgelassen(ladung: float, pause: float) -> void:
	_zug_los = _auszug(ladung)
	_schnalzen.wert = Vector3(_zug_los * Form.ZUG, 0.0, 0.0)
	_schnalzen.tempo = Vector3.ZERO
	_zittern = 0.35 + ladung * 0.65
	_zug = 0.0
	_voll = 0.0
	_holen = 0.0
	_nachhalten = NACHHALTEN * ladung
	_holdauer = clampf(pause * 2.6, 0.2, 0.47)
	var kraft := (0.25 + 0.75 * ladung) * wucht
	var seite := randf_range(0.8, 1.2)
	_stoss_ort.stoss(Vector3(-0.010, 0.012, -0.075) * kraft, 0.25)
	_stoss_neigung.stoss(Vector3(-9.0, 2.0, 7.5 * seite) * kraft, 0.15)

static func _auszug(ladung: float) -> float:
	return ease(ladung, 0.75) # der Anfang geht leicht, das Ende schwer

## ladung 0 bis 1, zielt 0 bis 1, zwei = zwei Pfeile. Schwingen beim Laufen und Umsehen macht die Waffenhand.
func stellen(delta: float, ladung: float, zielt: float, zwei: bool) -> void:
	var ruhig := wucht < 1.0
	_zeit += delta
	_zittern = maxf(0.0, _zittern - delta * 2.6)
	_nachhalten = maxf(0.0, _nachhalten - delta)
	_holen = minf(1.0, _holen + delta / (_holdauer * (0.45 if ladung > 0.0 else 1.0)))
	if ladung > 0.0:
		_zug = _auszug(ladung)
		if ladung >= 1.0 and _voll == 0.0:
			_stoss_ort.stoss(Vector3(0.0, 0.0, 0.007) * wucht) # kleiner Ruck am Anschlag
		_voll = _voll + delta if ladung >= 1.0 else 0.0
	else:
		_zug = lerpf(_zug, 0.0, 1.0 - exp(-13.0 * delta)) # abgesetzt, ohne zu schießen
		_voll = 0.0
	# Haltung: locker, im Anschlag, herangezoomt. Unter Spannung zieht es den Bogen spürbar heran
	var da := maxf(smoothstep(0.0, 0.35, ladung), 1.0 if _nachhalten > 0.0 else 0.0)
	var ziel_lage: Array = [GESPANNT[0].lerp(GEZIELT[0], zielt), GESPANNT[1].lerp(GEZIELT[1], zielt)]
	var ort: Vector3 = RUHE[0].lerp(ziel_lage[0], zielt * 0.45).lerp(ziel_lage[0], da)
	var neigung: Vector3 = RUHE[1].lerp(ziel_lage[1], zielt * 0.45).lerp(ziel_lage[1], da)
	ort.z += 0.030 * _zug * _zug
	neigung.z += 4.0 * _zug * (1.0 - zielt)
	position = _ort.schritt(delta, ort, ruhig) + _stoss_ort.schritt(delta, Vector3.ZERO, ruhig)
	var kipp := _neigung.schritt(delta, neigung, ruhig) + _stoss_neigung.schritt(delta, Vector3.ZERO, ruhig)
	# Je länger voll gespannt, desto mehr zittern die Arme. Nur Bild, der Schuss geht zur Bildmitte.
	if _voll > 0.0:
		var z := (0.0006 + 0.0011 * smoothstep(0.3, 2.5, _voll)) * wucht
		position += Vector3(sin(_zeit * 31.0) + sin(_zeit * 19.0) * 0.6, cos(_zeit * 37.0) + sin(_zeit * 23.0) * 0.6, 0.0) * z
		kipp.z += sin(_zeit * 27.0) * z * 160.0
	rotation_degrees = kipp
	_sehne_und_hand(delta, zwei)

func _sehne_und_hand(delta: float, zwei: bool) -> void:
	var haken := smoothstep(0.90, 1.0, _holen) # die Hand greift die Sehne erst, wenn sie da ist
	var meter := _zug * Form.ZUG * haken
	var kerbe_ort := Form.PFEIL + Vector3(0.0, 0.0, meter)
	# Losgelassen schnalzt die Sehne nach vorn, die Wurfarme schlagen über und zittern aus
	var frei := _schnalzen.schritt(delta).x * (1.0 - haken)
	var k := Form.kruemmung(meter + maxf(frei, 0.0)) + minf(frei, 0.0) * 3.4 + sin(_zeit * 70.0) * _zittern * 0.05
	_bogen.set_instance_shader_parameter("kruemmung", k)
	var ruhe := Vector3(0.0, 0.0735, Form.KERBE.y + (frei if frei > 0.0 else frei * 0.30))
	ruhe += Vector3(sin(_zeit * 95.0) * 0.007, 0.0, sin(_zeit * 83.0) * 0.010) * _zittern
	var sehne_ort := ruhe.lerp(kerbe_ort, haken)
	Stoff.spannen_zwischen(_sehnen[0], sehne_ort, Form.kerbe(k, 1.0))
	Stoff.spannen_zwischen(_sehnen[1], Form.kerbe(k, -1.0), sehne_ort)
	# Weg der rechten Hand
	var zur_kamera := basis.inverse()
	var los := Vector3(0.0, 0.0, _zug_los * Form.ZUG)
	var ab: Vector3
	var kipp := 0.0
	if _holen < HOLEN_AB:
		var t := 1.0 - pow(1.0 - _holen / HOLEN_AB, 3.0)
		ab = los + zur_kamera * AUSSCHWUNG * (t * (0.35 + 0.65 * _zug_los))
		kipp = t * 0.35
	elif _holen < HOLEN_AUF:
		var t := smoothstep(HOLEN_AB, HOLEN_AUF, _holen)
		ab = (los + zur_kamera * AUSSCHWUNG * (0.35 + 0.65 * _zug_los)).lerp(zur_kamera * KOECHER, t)
		kipp = lerpf(0.35, 1.0, t)
	else:
		var t := (_holen - HOLEN_AUF) / (1.0 - HOLEN_AUF)
		var rest := pow(1.0 - t, 2.4)
		ab = zur_kamera * (KOECHER * rest + Vector3(0.0, 0.035, -0.02) * sin(t * PI) * t)
		kipp = rest
	_rechts.position = kerbe_ort + ab
	_rechts.rotation = Vector3(kipp * 0.7, -kipp * 0.5, -rotation.z * 0.35)
	for i in 2:
		var p := _pfeile[i]
		p.visible = (i == 0 or zwei) and _holen > HOLEN_AUF
		var quer := (float(i) - 0.5) * 0.017 if zwei else 0.0
		p.position = kerbe_ort + ab + Vector3(0.0, quer, 0.0)
		p.rotation = Vector3(kipp * 0.7 + quer * 2.0, -kipp * 0.5, 0.0)
	_arm_stellen(_arm_links, transform, ELLBOGEN_LINKS)
	_arm_stellen(_arm_rechts, transform * _rechts.transform, ELLBOGEN_RECHTS)

## Der Arm zeigt vom Handgelenk zu einem festen Ellbogen neben der Kamera
func _arm_stellen(arm: Node3D, zu_kamera: Transform3D, ellbogen: Vector3) -> void:
	var d := zu_kamera.affine_inverse() * ellbogen - arm.position
	arm.basis = Basis.looking_at(-d, zu_kamera.basis.inverse() * Vector3.UP)

## Wo der Pfeil die Waffe verlässt, im Raum der Kamera
func muendung() -> Vector3:
	return transform * Vector3(Form.PFEIL.x, Form.PFEIL.y, -0.15)
