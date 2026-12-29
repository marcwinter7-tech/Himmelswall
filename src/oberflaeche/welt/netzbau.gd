extends RefCounted
## Kleine Werkzeuge der Welt: Stoffe teilen, Flächen und Kästen zusammensetzen, viele gleiche Dinge aufstellen und aufploppen lassen.

const RAUSCHEN := preload("res://assets/shader/rauschen.png")

static var _stoffe := {}

## Stoff aus assets/shader. Gleicher Schlüssel, gleicher Stoff: so landen viele Dinge in einem Zeichenaufruf.
static func stoff(shader: String, werte := {}, schluessel := "") -> ShaderMaterial:
	var k := shader + schluessel
	if not _stoffe.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shader/%s.gdshader" % shader)
		m.set_shader_parameter("rauschen", RAUSCHEN)
		for w: String in werte:
			m.set_shader_parameter(w, werte[w])
		_stoffe[k] = m
	return _stoffe[k]

## Alle bisher benutzten Stoffe eines Shaders, zum gemeinsamen Umstellen
static func alle(shader: String) -> Array[ShaderMaterial]:
	var r: Array[ShaderMaterial] = []
	for k: String in _stoffe:
		if k.begins_with(shader):
			r.append(_stoffe[k])
	return r

# --- Flächen sammeln ---
var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _i := PackedInt32Array()
var _f := PackedColorArray()
var farbe := Color.WHITE ## Eckfarbe der folgenden Flächen (hoch 1/2,2 wie in den Modellen)

func viereck(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var o := _p.size()
	var n := (c - a).cross(b - a).normalized()
	_p.append_array([a, b, c, d])
	_n.append_array([n, n, n, n])
	_f.append_array([farbe, farbe, farbe, farbe])
	_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

## Kasten zwischen zwei Ecken, oben schmaler um einzug (x, z)
func kasten(von: Vector3, bis: Vector3, einzug := Vector2.ZERO, deckel := true) -> void:
	var u := [Vector3(von.x, von.y, von.z), Vector3(bis.x, von.y, von.z), Vector3(bis.x, von.y, bis.z), Vector3(von.x, von.y, bis.z)]
	var e := einzug
	var o := [Vector3(von.x + e.x, bis.y, von.z + e.y), Vector3(bis.x - e.x, bis.y, von.z + e.y), Vector3(bis.x - e.x, bis.y, bis.z - e.y), Vector3(von.x + e.x, bis.y, bis.z - e.y)]
	for k in 4:
		var l := (k + 1) % 4
		viereck(u[k], u[l], o[l], o[k])
	if deckel:
		viereck(o[0], o[1], o[2], o[3])

func fertig(m: Material, eltern: Node, schatten := true) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _p
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _f
	a[Mesh.ARRAY_INDEX] = _i
	return aufstellen(aus_feldern(a), m, eltern, schatten)

static func aus_feldern(a: Array) -> ArrayMesh:
	var n := ArrayMesh.new()
	n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return n

static func aufstellen(netz: Mesh, m: Material, eltern: Node, schatten := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = netz
	mi.material_override = m
	if not schatten:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(mi)
	return mi

## Stoffbahn aus einem Gitter: u quer, v entlang. laengs = Richtung von v, quer = Richtung von u
static func bahn(breite: float, laenge: float, quer: Vector3, laengs: Vector3, nu := 4, nv := 14) -> ArrayMesh:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var nor := quer.cross(laengs).normalized()
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			p.append(quer * (u - 0.5) * breite + laengs * v * laenge)
			n.append(-nor)
			uv.append(Vector2(u, v))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			idx.append_array([a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1])
	var f := []
	f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = p
	f[Mesh.ARRAY_NORMAL] = n
	f[Mesh.ARRAY_TEX_UV] = uv
	f[Mesh.ARRAY_INDEX] = idx
	return aus_feldern(f)

## Viele gleiche Dinge in einem Zeichenaufruf. farben und zusatz (vier freie Werte) dürfen leer sein.
static func menge(netz: Mesh, orte: Array[Transform3D], eltern: Node, m: Material, schatten := true, farben := PackedColorArray(), zusatz := PackedColorArray()) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not farben.is_empty()
	mm.use_custom_data = not zusatz.is_empty()
	mm.mesh = netz
	mm.instance_count = orte.size()
	for i in orte.size():
		mm.set_instance_transform(i, orte[i])
		if mm.use_colors:
			mm.set_instance_color(i, farben[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, zusatz[i])
	var r := MultiMeshInstance3D.new()
	r.multimesh = mm
	r.material_override = m
	if not schatten:
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(r)
	return r

## Wirft nur Schatten: ein schlichter Körper an Stelle des feinen Modells
static func schattenkoerper(netz: Mesh, orte: Array[Transform3D], eltern: Node) -> MultiMeshInstance3D:
	var m := menge(netz, orte, eltern, null)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return m

static func lage(ort: Vector3, gier := 0.0, groesse := 1.0, kipp := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(kipp, gier, 0.0)).scaled(Vector3.ONE * groesse), ort)

## Lässt ein Ding mit einem kleinen Überschwinger aufploppen
static func ploppen(ding: Node3D, warten := 0.0, ziel := 1.0) -> void:
	ding.visible = true
	ding.scale = Vector3.ONE * 0.01
	var t := ding.create_tween()
	t.tween_interval(maxf(warten, 0.01))
	t.tween_property(ding, "scale", Vector3.ONE * ziel, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
