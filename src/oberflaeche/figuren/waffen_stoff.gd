extends RefCounted
## Stoffe für Waffen und Hände und kleine Bauhelfer. Alles wird geteilt, damit wenige Zeichenaufrufe entstehen.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const COMIC := preload("res://assets/shader/ansicht.gdshader")
const UMRISS := preload("res://assets/shader/ansicht_umriss.gdshader")
const SICHTFELD := 50.0 ## Eigenes Sichtfeld der Ich-Ansicht, damit die Waffe bei jeder Einstellung gleich gut sitzt

static var _stoffe := {}
static var _sehne: CylinderMesh

static func sicht() -> float:
	return tan(deg_to_rad(SICHTFELD * 0.5))

static func stoff(ich: bool, toenung := Color.WHITE, umriss := true) -> ShaderMaterial:
	var k := "%s %s %s" % [ich, toenung, umriss]
	if not _stoffe.has(k):
		var m := ShaderMaterial.new()
		m.shader = COMIC
		m.set_shader_parameter("toenung", toenung)
		var teile: Array[ShaderMaterial] = [m]
		if umriss:
			var u := ShaderMaterial.new()
			u.shader = UMRISS
			m.next_pass = u
			teile.append(u)
		for x in teile:
			x.set_shader_parameter("ich", ich)
			x.set_shader_parameter("sicht", sicht())
		_stoffe[k] = m
	return _stoffe[k]

## Eigener Stoff für etwas, das heller und dunkler werden kann (Parameter "glut")
static func leuchtstoff(glut: float) -> ShaderMaterial:
	var m := stoff(false).duplicate() as ShaderMaterial
	m.set_shader_parameter("glut", glut)
	return m

static func ding(name: String, eltern: Node, ich: bool, ort := Vector3.ZERO, toenung := Color.WHITE) -> MeshInstance3D:
	var m := Modelle.ding(name, eltern, ort, 0.0, 1.0, stoff(ich, toenung))
	if ich:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 2.0
	return m

## Ein Stück Sehne: Zylinder von 0 bis 1 entlang y, wird mit spannen_zwischen gestreckt
static func sehne(eltern: Node, ich: bool) -> MeshInstance3D:
	if _sehne == null:
		_sehne = CylinderMesh.new()
		_sehne.top_radius = 0.0013
		_sehne.bottom_radius = 0.0013
		_sehne.height = 1.0
		_sehne.radial_segments = 6
		_sehne.rings = 0
	var m := MeshInstance3D.new()
	m.mesh = _sehne
	m.material_override = stoff(ich, Color(0.95, 0.9, 0.8))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 2.0
	eltern.add_child(m)
	return m

static func spannen_zwischen(m: Node3D, a: Vector3, b: Vector3) -> void:
	var y := b - a
	var x := y.cross(Vector3.FORWARD).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y).normalized()), (a + b) * 0.5)
