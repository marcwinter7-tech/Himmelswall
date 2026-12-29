extends Node3D
## Der Jagdbogen in den eigenen Händen: Bogen, Sehne, Pfeile, beide Hände. Wird jedes Bild von der Waffenhand gestellt.

const Form := preload("res://src/oberflaeche/figuren/bogen_form.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")

# Lage des Griffs vor der Kamera und Neigung (Grad um x, y, z)
const RUHE := [Vector3(0.150, -0.235, -0.64), Vector3(-4.0, 6.0, -50.0)]
const GESPANNT := [Vector3(0.100, -0.172, -0.655), Vector3(0.0, 0.5, -24.0)]
const GEZIELT := [Vector3(0.074, -0.158, -0.61), Vector3(0.0, 0.0, -20.0)]
const ELLBOGEN_LINKS := Vector3(-0.27, -0.50, -0.26)
const ELLBOGEN_RECHTS := Vector3(0.46, -0.42, 0.10)
const GELENK_LINKS := Vector3(-0.050, -0.024, 0.088) ## Handgelenk im Raum des Bogens
const GELENK_RECHTS := Vector3(0.026, -0.018, 0.168)

var _bogen: MeshInstance3D
var _sehnen: Array[MeshInstance3D] = []
var _pfeile: Array[MeshInstance3D] = []
var _rechts: Node3D
var _arm_links: Node3D
var _arm_rechts: Node3D
var _zittern := 0.0 ## Nachschwingen der Sehne nach dem Schuss
var _zeit := 0.0
var _holen := 1.0 ## 0 = Hand greift nach hinten, 1 = Pfeil liegt auf der Sehne
var _holdauer := 0.3
var _schnapp := 0.0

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

## Der Schuss ist raus: Sehne schwingt nach, die Hand holt den nächsten Pfeil
func losgelassen(ladung: float, pause: float) -> void:
	_zittern = 0.35 + ladung * 0.65
	_zeit = 0.0
	_holen = 0.0
	_schnapp = ladung
	_holdauer = maxf(pause * 1.7, 0.2)

## ladung 0 bis 1, zielt 0 bis 1, zwei = zwei Pfeile. Rückstoß und Schwingen beim Laufen macht die Waffenhand.
func stellen(delta: float, ladung: float, zielt: float, zwei: bool) -> void:
	_zeit += delta
	_zittern = maxf(0.0, _zittern - delta * 3.2)
	_schnapp = maxf(0.0, _schnapp - delta * 7.0)
	_holen = minf(1.0, _holen + delta / (_holdauer * (0.45 if ladung > 0.0 else 1.0)))
	var zug := ease(ladung, 0.75) # der Anfang geht leicht, das Ende schwer
	var da := smoothstep(0.0, 0.35, ladung)
	var ziel_lage: Array = [GESPANNT[0].lerp(GEZIELT[0], zielt), GESPANNT[1].lerp(GEZIELT[1], zielt)]
	var ruhe_ort: Vector3 = RUHE[0].lerp(ziel_lage[0], zielt * 0.45)
	var ruhe_dreh: Vector3 = RUHE[1].lerp(ziel_lage[1], zielt * 0.45)
	da = maxf(da, _schnapp)
	position = ruhe_ort.lerp(ziel_lage[0], da)
	rotation_degrees = ruhe_dreh.lerp(ziel_lage[1], da)
	# Unter voller Spannung zittert der Bogen ganz leicht
	if ladung >= 1.0:
		position += Vector3(sin(_zeit * 31.0), cos(_zeit * 37.0), 0.0) * 0.0006
	var meter := zug * Form.ZUG
	var k := Form.kruemmung(meter)
	_bogen.set_instance_shader_parameter("kruemmung", k + sin(_zeit * 70.0) * _zittern * 0.10)
	var kerbe_ort := Form.PFEIL + Vector3(0.0, 0.0, meter)
	var liegt := smoothstep(0.55, 1.0, _holen)
	var sehne_ort := kerbe_ort if liegt > 0.5 else Vector3(0.0, 0.0735, Form.KERBE.y)
	sehne_ort += Vector3(sin(_zeit * 95.0) * 0.006, 0.0, sin(_zeit * 70.0) * 0.012) * _zittern
	Stoff.spannen_zwischen(_sehnen[0], sehne_ort, Form.kerbe(k, 1.0))
	Stoff.spannen_zwischen(_sehnen[1], Form.kerbe(k, -1.0), sehne_ort)
	# Die rechte Hand kommt mit dem neuen Pfeil von rechts unten
	var weg := 1.0 - smoothstep(0.0, 1.0, _holen)
	var bogenweg := Vector3(0.16 * weg, -0.30 * weg - 0.05 * sin(weg * PI), 0.10 * weg)
	var hand_ab := basis.inverse() * bogenweg
	_rechts.position = kerbe_ort + hand_ab
	_rechts.rotation = Vector3(weg * 0.7, -weg * 0.5, 0.0) + Vector3(0.0, 0.0, -rotation.z * 0.35)
	for i in 2:
		var p := _pfeile[i]
		p.visible = (i == 0 or zwei) and _holen > 0.12
		var quer := (float(i) - 0.5) * 0.017 if zwei else 0.0
		p.position = kerbe_ort + hand_ab + Vector3(0.0, quer, 0.0)
		p.rotation = Vector3(weg * 0.7 + quer * 2.0, -weg * 0.5, 0.0)
	_arm_stellen(_arm_links, transform, ELLBOGEN_LINKS)
	_arm_stellen(_arm_rechts, transform * _rechts.transform, ELLBOGEN_RECHTS)

## Der Arm zeigt vom Handgelenk zu einem festen Ellbogen neben der Kamera
func _arm_stellen(arm: Node3D, zu_kamera: Transform3D, ellbogen: Vector3) -> void:
	var d := zu_kamera.affine_inverse() * ellbogen - arm.position
	arm.basis = Basis.looking_at(-d, zu_kamera.basis.inverse() * Vector3.UP)

## Wo der Pfeil die Waffe verlässt, im Raum der Kamera
func muendung() -> Vector3:
	return transform * Vector3(Form.PFEIL.x, Form.PFEIL.y, -0.15)
