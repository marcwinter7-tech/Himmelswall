extends Node3D
## Boden von Schlachtfeld und Dorftal, Bach. Alles in Metern über dem Mauerfuß.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Form := preload("res://src/oberflaeche/welt/landform.gd")
const Druckwelle := preload("res://src/oberflaeche/welt/druckwelle.gd")

const SHADER := ["boden", "wasser"]

var _plan := {}

func bauen() -> void:
	var xs := _linien([-180, -150, -120, -110, -105, -100, -95, -90, -85, -80, -75, -70, -65, -60, -56, -52, -48], 2.5, 48.0)
	var feld := PackedFloat32Array()
	var z := 12.0
	while z > -520.0:
		feld.append(z)
		z -= 2.5 if z > -165.0 else (6.0 if z > -260.0 else 20.0)
	_gitter(xs, feld, true)
	var dorf := PackedFloat32Array()
	z = 440.0
	while z > 11.0:
		dorf.append(z)
		z -= 20.0 if z > 260.0 else (6.0 if z > 160.0 else 2.0)
	_gitter(xs, dorf, false)
	_bach()

# --- Hochbau: Staubring der Druckwelle und Ringe im Bach ---

func bau_setzen(plan: Dictionary, _alt_hoch: float, _grafik: int, blitze: bool) -> void:
	_plan = plan
	Netzbau.stoff("boden").set_shader_parameter("wellenglanz", 1.0 if blitze else 0.0)

func bau_stellen(t: float) -> void:
	Druckwelle.stellen(SHADER, _plan, t, 0) # der Boden selbst zittert nicht, darum die einfache Stufe

func bau_ende() -> void:
	Druckwelle.ruhe(SHADER)

func _linien(links: Array, schritt: float, bis: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for x: int in links:
		r.append(x)
	var x := -bis + schritt
	while x < bis - 0.1:
		r.append(x)
		x += schritt
	for i in links.size():
		r.append(-links[links.size() - 1 - i])
	return r

func _gitter(xs: PackedFloat32Array, zs: PackedFloat32Array, feld: bool) -> void:
	var nx := xs.size()
	var nz := zs.size()
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var f := PackedColorArray()
	var idx := PackedInt32Array()
	p.resize(nx * nz)
	n.resize(nx * nz)
	f.resize(nx * nz)
	for j in nz:
		for i in nx:
			p[j * nx + i] = Vector3(xs[i], Form.hoehe(xs[i], zs[j]), zs[j])
	for j in nz:
		for i in nx:
			var o := j * nx + i
			var q := p[o]
			var l := p[o - 1] if i > 0 else q
			var r := p[o + 1] if i < nx - 1 else q
			var a := p[o - nx] if j > 0 else q # größeres z
			var b := p[o + nx] if j < nz - 1 else q
			var nor := (a - b).cross(r - l).normalized()
			n[o] = nor
			var weg := 0.0
			var pflaster := 0.0
			if feld:
				weg = 0.5 - Form.feldweg(q.x, q.z) * 0.16 if q.z > -175.0 else 0.0
			else:
				var ort := Vector2(q.x, q.z)
				if q.z < 200.0 and absf(q.x) < 72.0:
					weg = 0.5 - Form.dorfweg(ort) * 0.22
					pflaster = 0.5 + (Form.MARKT_RADIUS - ort.distance_to(Form.MARKT)) * 0.16
					# Ufer
					weg = maxf(weg, 0.5 - (absf(q.z - Form.bach_z(q.x)) - 3.4) * 0.3)
			var fels := clampf((0.80 - nor.y) * 4.0 + 0.5, 0.0, 1.0)
			f[o] = Color(clampf(weg, 0.0, 1.0), Form.wald(q.x, q.z), fels, clampf(pflaster, 0.0, 1.0))
			if i < nx - 1 and j < nz - 1:
				idx.append_array([o, o + nx, o + nx + 1, o, o + nx + 1, o + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = f
	arr[Mesh.ARRAY_INDEX] = idx
	Netzbau.aufstellen(Netzbau.aus_feldern(arr), Netzbau.stoff("boden"), self, false)

func _bach() -> void:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var schritte := 64
	for i in schritte + 1:
		var x := -96.0 + 192.0 * i / schritte
		for s: float in [-1.0, 1.0]:
			p.append(Vector3(x, -0.95, Form.bach_z(x) + s * 4.6))
			n.append(Vector3.UP)
			uv.append(Vector2(x, s))
		if i < schritte:
			var o := i * 2
			idx.append_array([o, o + 2, o + 3, o, o + 3, o + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	Netzbau.aufstellen(Netzbau.aus_feldern(a), Netzbau.stoff("wasser"), self, false)
