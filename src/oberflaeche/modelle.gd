extends RefCounted
## Holt einzelne Formen aus den Modelldateien und gibt ihnen das Comic-Aussehen.

const DATEIEN := ["brocken", "figuren", "waffen", "bauten", "mauer", "dorf", "natur"]
const COMIC := preload("res://assets/shader/comic.gdshader")
const UMRISS := preload("res://assets/shader/umriss.gdshader")

static var _netze := {}
static var _stoffe := {}

static func netz(name: String) -> Mesh:
	if _netze.is_empty():
		for d: String in DATEIEN:
			var pfad := "res://assets/modelle/%s.glb" % d
			if not ResourceLoader.exists(pfad):
				continue
			var s: Node = (load(pfad) as PackedScene).instantiate()
			for m: Node in s.find_children("*", "MeshInstance3D", true, false):
				_netze[str(m.name)] = (m as MeshInstance3D).mesh
			s.free()
	assert(_netze.has(name), "Modell fehlt: " + name)
	return _netze.get(name)

## Stoffe werden geteilt, damit viele Dinge in wenigen Zeichenaufrufen landen
static func stoff(toenung := Color.WHITE, umriss := false, glut := 1.0, wind := 0.0) -> ShaderMaterial:
	var k := "%s %s %s %s" % [toenung, umriss, glut, wind]
	if not _stoffe.has(k):
		var m := ShaderMaterial.new()
		m.shader = COMIC
		m.set_shader_parameter("toenung", toenung)
		m.set_shader_parameter("glut", glut)
		m.set_shader_parameter("wind", wind)
		if umriss:
			var u := ShaderMaterial.new()
			u.shader = UMRISS
			m.next_pass = u
		_stoffe[k] = m
	return _stoffe[k]

static func ding(name: String, eltern: Node = null, ort := Vector3.ZERO, dreh := 0.0, groesse := 1.0, material: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = netz(name)
	m.material_override = material if material else stoff()
	m.position = ort
	m.rotation.y = dreh
	m.scale = Vector3.ONE * groesse
	if eltern:
		eltern.add_child(m)
	return m

## Viele gleiche Dinge in einem Zeichenaufruf
static func menge(name: String, orte: Array[Transform3D], eltern: Node, material: Material = null, sichtweite := 0.0, schatten := true, farben := PackedColorArray()) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not farben.is_empty()
	mm.mesh = netz(name)
	mm.instance_count = orte.size()
	for i in orte.size():
		mm.set_instance_transform(i, orte[i])
		if not farben.is_empty():
			mm.set_instance_color(i, farben[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = material if material else stoff()
	if sichtweite > 0.0:
		m.visibility_range_end = sichtweite
	if not schatten:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(m)
	return m
