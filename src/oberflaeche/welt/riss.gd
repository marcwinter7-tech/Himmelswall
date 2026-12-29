extends Node3D
## Der Riss am Himmel: gezackter Spalt, Nebenrisse, schwebende Splitter. Lässt beim Wellenstart Splitter zum Horizont fallen.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")

const WINKEL := 5.0 ## Grad nach rechts
const HOCH := 28.0 ## Grad über dem Horizont
const WEIT := 800.0
const HALB := 236.0 ## halbe Länge
const RUHE_Y := -0.35 * HALB ## um diesen Punkt wächst er, so bleibt sein Fuß über dem Wald und die Spitze steigt

var _stoff: ShaderMaterial
var _p := PackedVector3Array()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()
var _fallend: Array[Node3D] = []
var _blitze: Array[MeshInstance3D] = []
var _schweif: ShaderMaterial
var _schein: ShaderMaterial
var _hof: MeshInstance3D
var _grund: Transform3D ## Lage bei Stockwerk 1
var _bau := {} ## Plan des laufenden Hochbaus
var _blitz := 1.0

static func richtung() -> Vector3:
	var a := deg_to_rad(WINKEL)
	var e := deg_to_rad(HOCH)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))

func bauen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 19
	position = richtung() * WEIT
	basis = Basis.looking_at(-richtung())
	rotate_object_local(Vector3.UP, PI)
	rotate_object_local(Vector3.BACK, deg_to_rad(-13.0))
	# Hauptspalt: Zickzack mit harten Ecken
	var mitte: Array[Vector2] = []
	var breit: Array[Vector2] = []
	var n := 17
	for k in n + 1:
		var t := float(k) / n
		var bauch := pow(sin(PI * clampf(t * 0.94 + 0.03, 0.0, 1.0)), 1.25)
		mitte.append(Vector2((26.0 if k % 2 else -26.0) * r.randf_range(0.5, 1.2) * minf(1.0, bauch + 0.25), lerpf(-HALB, HALB, t)))
		breit.append(Vector2(62.0 * bauch * r.randf_range(0.65, 1.3), 62.0 * bauch * r.randf_range(0.65, 1.3)))
	breit[0] = Vector2.ZERO
	breit[n] = Vector2.ZERO
	_spalte(mitte, breit, 125.0, 0.0, 1.0)
	# Nebenrisse
	for k: int in [3, 5, 7, 9, 11, 13, 15, 6, 12]:
		var s := 1.0 if k % 2 else -1.0
		var von := mitte[k] + Vector2(s * (breit[k].y if s > 0.0 else breit[k].x) * 0.8, 0.0)
		var a := (0.0 if s > 0.0 else PI) + s * r.randf_range(0.1, 0.9)
		var q: Array[Vector2] = [von]
		var b: Array[Vector2] = [Vector2(7, 7)]
		var laenge := r.randf_range(24.0, 44.0)
		for j in 4:
			a += r.randf_range(-0.75, 0.75)
			q.append(q[-1] + Vector2.from_angle(a) * laenge * (1.0 - j * 0.12))
			b.append(Vector2.ONE * 7.0 * (1.0 - (j + 1) / 4.0))
		_spalte(q, b, 20.0, float(k) / n, float(k) / n)
	var f := []
	f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = _p
	f[Mesh.ARRAY_TEX_UV] = _uv
	f[Mesh.ARRAY_INDEX] = _i
	_stoff = Netzbau.stoff("riss")
	Netzbau.aufstellen(Netzbau.aus_feldern(f), _stoff, self, false)
	# Schwebende Splitter
	for art in 3:
		var orte: Array[Transform3D] = []
		var zusatz := PackedColorArray()
		for k in 26:
			var i := r.randi_range(1, n - 1)
			var s := 1.0 if r.randf() < 0.5 else -1.0
			var weg := pow(r.randf(), 1.8)
			var g := lerpf(15.0, 4.0, weg) * r.randf_range(0.5, 1.25)
			var o := Vector3(mitte[i].x + s * (breit[i].x + 8.0 + weg * 150.0), mitte[i].y + r.randf_range(-25, 25), r.randf_range(-10, 70))
			orte.append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.8, 0.8), r.randf() * TAU, r.randf_range(-0.9, 0.9))).scaled(Vector3.ONE * g), o))
			zusatz.append(Color(r.randf(), r.randf(), clampf(float(i) / n + r.randf_range(-0.25, 0.25), 0.0, 1.0), r.randf_range(0.2, 0.6)))
		Netzbau.menge(Modelle.netz("himmelssplitter%d" % art), orte, self, Netzbau.stoff("splitter"), false, PackedColorArray(), zusatz)
	_fallende_bauen()
	# Hof für das Aufleuchten nach dem Hochbau, liegt hinter dem Spalt
	var q := QuadMesh.new()
	q.size = Vector2(1150.0, 1150.0)
	_schein = Netzbau.stoff("schein", {"farbe": Color("#7ff2ff"), "farbe_rand": Color("#8a3dff"), "strahlen": 0.8}, " riss")
	_schein.render_priority = -1
	_hof = Netzbau.aufstellen(q, _schein, self, false)
	_hof.position.z = -30.0
	_hof.visible = false
	_grund = transform

## Wie groß der Riss bei einem Stockwerk am Himmel steht (1 = von der ersten Mauer aus). Jedes Stockwerk rückt ihn näher, nie sprunghaft.
static func naehe(stock: float) -> float:
	return 1.0 + 1.1 * (1.0 - exp(-maxf(stock - 1.0, 0.0) / 8.0))

## Stellt den Riss auf die Größe eines Stockwerks. Zwischenwerte sind erlaubt (Hochbau).
func stock_zeigen(stock: float) -> void:
	_groesse(naehe(stock))

func _groesse(f: float) -> void:
	transform = Transform3D(_grund.basis.scaled_local(Vector3.ONE * f), _grund.origin + _grund.basis.y * (1.0 - f) * RUHE_Y)

# --- Hochbau: er rückt mit jedem Meter näher und leuchtet am Ende auf ---

func bau_setzen(plan: Dictionary, _alt_hoch: float, _grafik: int, blitze: bool) -> void:
	_bau = plan
	_blitz = 1.0 if blitze else 0.5

func bau_stellen(t: float) -> void:
	var m: Dictionary = _bau.marken
	# Zwei Drittel des Wegs während des Baus, den Rest mit einem Zug, wenn das Licht durchbricht
	var weg: float = 0.6 * smoothstep(m.ruck, m.schluss, t)
	var tau: float = t - m.titel # dann schaut die Kamera über die Krone zu ihm hinauf
	if tau > 0.0:
		weg += 0.4 * (1.0 - exp(-tau * 3.2) * cos(tau * 4.0)) * smoothstep(0.0, 0.25, tau)
		weg = lerpf(weg, 1.0, smoothstep(m.ende - 0.8, m.ende, t))
	stock_zeigen(_bau.stock - 1.0 + weg)
	var leuchten := 0.0
	var ring := -1.0
	if t >= m.schluss: # antwortet auf den Einschlag
		leuchten += 0.35 * _blitz * exp(-(t - m.schluss) * 5.0)
	if tau > 0.0: # und pulsiert zweimal, wenn die Aussicht frei wird
		leuchten += (smoothstep(0.0, 0.22, tau) * exp(-maxf(tau - 0.22, 0.0) * 1.7) + 0.55 * smoothstep(0.75, 0.95, tau) * exp(-maxf(tau - 0.95, 0.0) * 2.0)) * lerpf(-0.3, 1.0, _blitz) # ohne Blitze nur ein gutes Drittel
		leuchten *= 1.0 - smoothstep(m.ende - 0.6, m.ende - 0.05, t)
		ring = 0.12 + 0.88 * (1.0 - exp(-tau * 1.5)) if tau < 2.2 else -1.0
	_stoff.set_shader_parameter("bau", leuchten)
	_hof.visible = leuchten > 0.002
	_schein.set_shader_parameter("staerke", 0.75 * leuchten)
	_schein.set_shader_parameter("ring", ring)
	_schein.set_shader_parameter("dreh", t * 0.02)

func bau_ende() -> void:
	stock_zeigen(_bau.stock)
	_stoff.set_shader_parameter("bau", 0.0)
	_hof.visible = false

## Ein gezacktes Band: innen UV.x -1..1, außen herum der Schein bis 3,6
func _spalte(mitte: Array[Vector2], breit: Array[Vector2], schein: float, v0: float, v1: float) -> void:
	var o := _p.size()
	for k in mitte.size():
		var a := mitte[maxi(k - 1, 0)]
		var b := mitte[mini(k + 1, mitte.size() - 1)]
		var quer := -(b - a).orthogonal().normalized()
		if v0 != v1:
			quer = Vector2.RIGHT
		var v := lerpf(v0, v1, float(k) / (mitte.size() - 1)) if v0 != v1 else 0.12 + v0 * 0.76
		var m := mitte[k]
		var s0 := schein * (1.0 if v0 != v1 else clampf(breit[k].x / 7.0 + 0.06, 0.0, 1.0)) # Nebenrisse laufen spitz aus
		for e: Array in [[-3.6, -breit[k].x - s0], [-1.0, -breit[k].x], [0.0, 0.0], [1.0, breit[k].y], [3.6, breit[k].y + s0]]:
			var p: Vector2 = m + quer * e[1]
			_p.append(Vector3(p.x, p.y, 0.0))
			_uv.append(Vector2(e[0], v))
	for k in mitte.size() - 1:
		for j in 4:
			var s := o + k * 5 + j
			_i.append_array([s, s + 1, s + 6, s, s + 6, s + 5])

func _fallende_bauen() -> void:
	_schweif = Netzbau.stoff("schweif")
	var bahn := Netzbau.bahn(9.0, 130.0, Vector3.RIGHT, Vector3.BACK, 2, 6)
	for i in 8:
		var k := Node3D.new()
		k.top_level = true
		k.visible = false
		add_child(k)
		var s := Netzbau.menge(Modelle.netz("himmelssplitter%d" % (i % 3)), [Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)).scaled(Vector3.ONE * 5.0), Vector3.ZERO)] as Array[Transform3D], k, Netzbau.stoff("splitter"), false, PackedColorArray(), PackedColorArray([Color(0.1 * i, 1.0, 0.7, 0.0)]))
		s.name = "stein"
		for q in 2:
			Netzbau.aufstellen(bahn, _schweif, k, false).rotation.z = q * PI / 2.0
		_fallend.append(k)
		var b := Netzbau.aufstellen(Modelle.netz("ballen"), Netzbau.stoff("splitter", {}, " blitz"), self, false)
		b.top_level = true
		b.visible = false
		_blitze.append(b)

## Splitter lösen sich und stürzen hinter den Wald am Horizont
func splittern(boden: float) -> void:
	var t := create_tween()
	t.tween_method(func(w: float) -> void: _stoff.set_shader_parameter("schub", w), 0.0, 1.0, 0.25)
	t.tween_method(func(w: float) -> void: _stoff.set_shader_parameter("schub", w), 1.0, 0.0, 1.8)
	for i in _fallend.size():
		var k := _fallend[i]
		var von := global_transform * Vector3(randf_range(-40, 40), randf_range(-190, 60), 20)
		var nach := Vector3(randf_range(-190, 190), boden + 8.0, randf_range(-430, -300))
		var bogen := Vector3(randf_range(-60, 60), 30, 0)
		var dauer := randf_range(1.5, 2.3)
		var w := create_tween()
		w.tween_interval(0.15 + i * 0.16)
		w.tween_callback(k.show)
		w.tween_method(_fallen.bind(k, von, nach, bogen), 0.0, 1.0, dauer).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		w.tween_callback(k.hide)
		w.tween_callback(_aufschlag.bind(_blitze[i], nach))

func _fallen(t: float, k: Node3D, von: Vector3, nach: Vector3, bogen: Vector3) -> void:
	var p := von.lerp(nach, t) + bogen * 4.0 * t * (1.0 - t)
	var ziel := von.lerp(nach, t + 0.01) + bogen * 4.0 * (t + 0.01) * (0.99 - t)
	k.look_at_from_position(p, ziel, Vector3.RIGHT)
	k.scale = Vector3(1, 1, clampf(t * 3.0, 0.02, 1.0))

func _aufschlag(b: MeshInstance3D, ort: Vector3) -> void:
	b.position = ort
	b.scale = Vector3.ONE * 2.0
	b.show()
	var t := create_tween()
	t.tween_property(b, "scale", Vector3(26, 16, 26), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(b, "scale", Vector3(30, 0.1, 30), 0.35)
	t.tween_callback(b.hide)
