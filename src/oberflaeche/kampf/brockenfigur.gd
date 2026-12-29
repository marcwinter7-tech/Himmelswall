extends Node3D
## Ein sichtbarer Brocken: steht dort, wo die Regeln ihn haben, und trägt einen kleinen Lebensbalken.
## Wie er sich bewegt, rechnet die Datei seiner Art in bewegung/ aus.

signal stampft(ort: Vector3, wucht: float) ## Staub und Beben: Schläge an der Mauer, Schritte der Großen
signal laut(was: String, staerke: float) ## für den Klang: schritt, stampft (schwerer Schritt), holt_aus, hieb, landet, schuetteln, taumeln
signal erde(ort: Vector3, staerke: float) ## Erde fliegt beim Auftauchen und Abschütteln
signal geplatzt ## die Todesbewegung ist zu Ende, jetzt fliegen die Stücke

const Werte := preload("res://src/daten/werte.gd")
const Bau := preload("res://src/oberflaeche/figuren/brocken_bau.gd")
const Arten := preload("res://src/oberflaeche/kampf/bewegung/arten.gd")
const BALKEN := preload("res://assets/shader/lebensbalken.gdshader")
const RAND := 1.6 ## Meter (am Modell), um die eine Figur beim Bewegen über ihre Maße hinausragen darf, ohne am Bildrand zu verschwinden
const HOCH := {"laeufer": 3.5, "panzerling": 4.0, "werfer": 5.9, "anfuehrer1": 0.0, "anfuehrer2": 0.0, "anfuehrer3": 0.0}

static var _balkenstoff: ShaderMaterial
static var blitze := true ## Einstellung "Helle Blitze"

var brocken: RefCounted
var figur: MeshInstance3D
var bewegung: RefCounted
var _balken: MeshInstance3D
var _zuletzt := Vector3.ZERO
var _dreh := 0.0
var _gezeigt := 0.0
var _stirbt := false

func einrichten(b: RefCounted, frisch: bool) -> void:
	brocken = b
	figur = Bau.bauen(b.art)
	figur.scale = Vector3.ONE * float(Werte.BROCKEN[b.art].get("groesse", 1.0))
	figur.extra_cull_margin = RAND * figur.scale.x # Hüpfen, Aufbäumen und Hochfliegen reichen über die Maße des Modells hinaus
	add_child(figur)
	if HOCH[b.art] > 0.0:
		if _balkenstoff == null:
			_balkenstoff = ShaderMaterial.new()
			_balkenstoff.shader = BALKEN
			_balkenstoff.render_priority = 5
		_balken = MeshInstance3D.new()
		_balken.mesh = QuadMesh.new()
		_balken.mesh.size = Vector2(1.9, 0.26)
		_balken.material_override = _balkenstoff
		_balken.position.y = HOCH[b.art]
		_balken.extra_cull_margin = 6.0
		_balken.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_balken)
	_zuletzt = b.ort
	_dreh = b.dreh
	position = b.ort
	rotation.y = _dreh
	bewegung = Arten.fuer(b.art).new()
	bewegung.blitze = blitze
	bewegung.meldet.connect(_meldet)
	bewegung.einrichten(figur, b, frisch)

## von: wo der Schütze steht
func treffer(wie: String, von: Vector3) -> void:
	bewegung.blitze = blitze
	bewegung.treffer(wie, _richtung(von))

func werfen() -> void:
	bewegung.werfen()

func platte_weg() -> void:
	bewegung.platte_weg()

## Der Brocken ist besiegt. true: Er bäumt sich noch kurz auf oder sackt zusammen und meldet dann "geplatzt".
## Die Regeln kennen ihn in dieser Zeit schon nicht mehr, er fängt also keine Schüsse ab.
func sterben(wie: String, von: Vector3) -> bool:
	_stirbt = bewegung.sterben(wie, _richtung(von))
	if _stirbt and _balken:
		_balken.visible = false
	return _stirbt

## Mitte des Körpers, so wie man ihn gerade sieht
func mitte() -> Vector3:
	return brocken.mitte() + Vector3(0.0, bewegung.platz_hoehe(), 0.0)

func _richtung(von: Vector3) -> Vector3:
	var r: Vector3 = brocken.mitte() - von
	if not von.is_finite() or r.length_squared() < 0.01:
		r = Vector3(0.0, -0.3, -1.0) # von der Mauer her
	return r.normalized().rotated(Vector3.UP, -_dreh)

func _stelle(was: String) -> Vector3:
	return (bewegung.wo(was) as Vector3).rotated(Vector3.UP, rotation.y)

func _meldet(was: String, staerke: float) -> void:
	match was:
		"platzt": geplatzt.emit()
		"erde": erde.emit(position, staerke)
		"stampft":
			stampft.emit(position + _stelle(was), staerke)
			laut.emit(was, staerke)
		"hieb":
			stampft.emit(position + Vector3(0, 1.2, 1.2) + _stelle(was), staerke)
			laut.emit(was, staerke)
		_: laut.emit(was, staerke)

func _process(delta: float) -> void:
	if brocken == null:
		return
	if _stirbt:
		bewegung.schritt(delta, 0.0, true, 0.0)
		return
	var weg: float = Vector2(brocken.ort.x - _zuletzt.x, brocken.ort.z - _zuletzt.z).length()
	var vor: bool = brocken.ort.z >= _zuletzt.z
	_zuletzt = brocken.ort
	position = brocken.ort
	var alt := _dreh
	_dreh = lerp_angle(_dreh, brocken.dreh, 1.0 - exp(-delta * 6.0))
	rotation.y = _dreh
	bewegung.schritt(delta, weg, vor, angle_difference(alt, _dreh) / maxf(delta, 0.001))
	if _balken:
		var anteil: float = brocken.leben / brocken.leben_max
		_gezeigt = move_toward(_gezeigt, 1.0 if anteil < 0.995 else 0.0, delta * 6.0)
		_balken.visible = _gezeigt > 0.01
		_balken.set_instance_shader_parameter("anteil", anteil)
		_balken.set_instance_shader_parameter("zeigen", _gezeigt)
