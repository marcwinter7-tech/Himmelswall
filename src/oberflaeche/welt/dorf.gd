extends Node3D
## Das Dorf hinter der Mauer: Häuser an den Wegen, Kirche, Markt, Mühle, Felder. Zeigt die Dorfstimmung.
## Höhen in Metern über dem Mauerfuß.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Form := preload("res://src/oberflaeche/welt/landform.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")

const ARTEN := ["haus_a", "haus_b", "haus_c", "haus_d", "haus_e", "haus_f"]
const RADIUS := [4.6, 5.0, 6.0, 4.6, 6.2, 7.0]
const ZAHL := {1: 34, 2: 39, 3: 44, 4: 48} ## so viele Häuser stehen je Stockwerk
## Dachflächen für Schäden: Höhe, Tiefe, Neigung in Grad je Bauart
const DACH := {"haus_a": [4.9, 1.45, 49.0], "haus_b": [7.6, 1.75, 48.0], "haus_c": [7.0, 1.55, 47.0], "haus_e": [5.7, 1.75, 47.0], "haus_f": [8.3, 1.95, 48.0]}
const NEU_DAUER := 0.6 ## so lange wächst beim Hochbau ein neues Haus
## Schornsteine je Bauart
const SCHLOT := {0: Vector3(1.8, 7.0, -0.9), 1: Vector3(-2.2, 9.7, -1.0), 2: Vector3(2.4, 8.7, -0.8), 5: Vector3(-3.6, 10.8, -1.3)}

var plaetze := PackedVector2Array() ## Mitte jedes Hauses, für Bäume und Dorfbewohner
var _haus: Array = [] ## {ort, gier, art, nr (im Haufen)}
var _haufen := {} ## Bauart: MultiMeshInstance3D
var _schatten := {}
var _schaeden: Array[Node3D] = []
var _schmuck: Array[Node3D] = []
var _rauch: ShaderMaterial
var _fluegel: MeshInstance3D
var _glocke: MeshInstance3D
var _schwung := 0.0
var _zeit := 0.0
var _licht := 1.0 ## Fensterlicht nach Stimmung
var _rauchmenge: MultiMeshInstance3D
var _lampen: MultiMeshInstance3D
var _lampen_orte: Array[Transform3D] = []
var _wimpel: ShaderMaterial
# Laufender Hochbau
var _plan := {}
var _blitze := true
var _neue: Array = [] ## Häuser des neuen Stockwerks: [Haus, Beginn in Sekunden]

func planen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var kandidaten := []
	for w: Array in Form.WEGE:
		var q: Array = w[0]
		for i in q.size() - 1:
			var a: Vector2 = q[i]
			var b: Vector2 = q[i + 1]
			var quer := (b - a).orthogonal().normalized()
			for k in int(a.distance_to(b) / 1.5):
				for s: float in [-1.0, 1.0]:
					kandidaten.append([a.lerp(b, k * 1.5 / a.distance_to(b)), quer * s, w[1]])
	# Der Markt bekommt einen Ring aus großen Häusern
	for i in 40:
		var d := Vector2.from_angle(i * TAU / 40.0)
		kandidaten.push_front([Form.MARKT + d * (Form.MARKT_RADIUS - 1.0), d, 1.0])
	var rest := kandidaten.slice(40)
	for i in range(rest.size() - 1, 0, -1): # mischen mit festem Zufall
		var j := r.randi_range(0, i)
		var t: Array = rest[i]
		rest[i] = rest[j]
		rest[j] = t
	for k: Array in kandidaten.slice(0, 40) + rest:
		if _haus.size() >= ZAHL[4]:
			break
		var am_markt: bool = k[0].distance_to(Form.MARKT) < Form.MARKT_RADIUS
		var art: int = [5, 2, 1, 3, 2][_haus.size() % 5] if am_markt else [0, 1, 2, 3, 0, 1, 4, 3][r.randi() % 8]
		var tief: float = [2.9, 3.2, 4.8, 3.5, 3.5, 4.4][art]
		var p: Vector2 = k[0] + k[1] * (k[2] + tief + r.randf_range(0.3, 1.2))
		if p.y < 27.5 or p.y > 150.0 or absf(p.x) > 64.0 or absf(p.y - Form.bach_z(p.x)) < 5.0 + RADIUS[art] or p.distance_to(Form.KIRCHE + Vector2(0, 0)) < 9.0 + RADIUS[art] or p.distance_to(Form.MUEHLE) < 9.0 + RADIUS[art]:
			continue
		if Form.dorfweg(p) < RADIUS[art] * 0.62 or p.distance_to(Form.MARKT) < Form.MARKT_RADIUS + RADIUS[art] * 0.55:
			continue
		var frei := true
		for h: Dictionary in _haus:
			if h.ort.distance_to(p) < RADIUS[art] + RADIUS[h.art] * 0.92 + 0.2:
				frei = false
				break
		if not frei:
			continue
		_haus.append({"ort": p, "gier": atan2(-k[1].x, -k[1].y) + r.randf_range(-0.07, 0.07), "art": art})
		plaetze.append(p)

func bauen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var stoff := Netzbau.stoff("haus", {}, " dorf")
	for a in ARTEN.size():
		var orte: Array[Transform3D] = []
		var zusatz := PackedColorArray()
		for h: Dictionary in _haus:
			if h.art == a:
				h.nr = orte.size()
				h.lage = Netzbau.lage(Vector3(h.ort.x, Form.hoehe(h.ort.x, h.ort.y), h.ort.y), h.gier, r.randf_range(0.95, 1.1))
				orte.append(h.lage)
				zusatz.append(Color(r.randf() * r.randf(), r.randf(), r.randf(), r.randf()))
		_haufen[a] = Netzbau.menge(Modelle.netz(ARTEN[a]), orte, self, stoff, false, PackedColorArray(), zusatz)
		_schatten[a] = Netzbau.schattenkoerper(Modelle.netz(ARTEN[a] + "_schatten"), orte, self)
	_grosse(stoff)
	_markt(stoff, r)
	_felder(r)
	_rauchen(r)
	_beschaedigen(r)
	_schmuecken()

func _setzen(name: String, orte: Array[Transform3D], stoff: Material, schatten := true) -> MultiMeshInstance3D:
	return Netzbau.menge(Modelle.netz(name), orte, self, stoff, schatten, PackedColorArray(), PackedColorArray(orte.map(func(t: Transform3D) -> Color: return Color(0.0, 0.0, absf(sin(t.origin.x * 7.0)), 0.1))) if stoff.shader.resource_path.ends_with("haus.gdshader") else PackedColorArray())

func _grosse(stoff: Material) -> void:
	var y := Form.hoehe(Form.KIRCHE.x, Form.KIRCHE.y)
	var k: Array[Transform3D] = [Netzbau.lage(Vector3(Form.KIRCHE.x, y, Form.KIRCHE.y), 0.35, 1.15)]
	_setzen("kirche", k, stoff)
	_glocke = Netzbau.aufstellen(Modelle.netz("kirchenglocke"), Modelle.stoff(), self)
	_glocke.transform = k[0] * Transform3D(Basis(), Vector3(0, 17.1, 6.2))
	var m: Array[Transform3D] = [Netzbau.lage(Vector3(Form.MUEHLE.x, Form.hoehe(Form.MUEHLE.x, Form.MUEHLE.y), Form.MUEHLE.y), 0.5, 1.15)]
	_setzen("windmuehle", m, stoff)
	_fluegel = Netzbau.aufstellen(Modelle.netz("fluegel"), Modelle.stoff(), self)
	_fluegel.transform = m[0] * Transform3D(Basis(), Vector3(0, 10.9, 3.5))
	var b: Array[Transform3D] = [Netzbau.lage(Vector3(Form.BRUECKE_X, 0.0, Form.bach_z(Form.BRUECKE_X)), -0.05, 1.1)]
	_setzen("bruecke", b, Netzbau.stoff("nahstoff"))

func _markt(stoff: Material, r: RandomNumberGenerator) -> void:
	var mitte := Vector3(Form.MARKT.x, 0, Form.MARKT.y)
	var brunnen: Array[Transform3D] = [Netzbau.lage(mitte, 0.4, 1.25)]
	_setzen("brunnen", brunnen, stoff)
	var staende: Array[Transform3D] = []
	for i in 7:
		var d := Vector2.from_angle(i * TAU / 7.0 + 0.5) * 8.2
		staende.append(Netzbau.lage(mitte + Vector3(d.x, 0, d.y), atan2(-d.x, -d.y) + r.randf_range(-0.2, 0.2), 1.0))
	_setzen("marktstand", staende, stoff)
	var karren: Array[Transform3D] = []
	for p: Vector3 in [Vector3(9, 0, 27), Vector3(-34, 0, 26), Vector3(38, 0, 60), Vector3(16, 0, 122), Vector3(-14, 0, 53)]:
		karren.append(Netzbau.lage(p, r.randf() * TAU))
	_setzen("karren", karren, stoff)
	var fass: Array[Transform3D] = []
	var kiste: Array[Transform3D] = []
	for i in 44:
		var h: Dictionary = _haus[r.randi() % 30]
		var seite: Vector2 = Vector2.from_angle(-h.gier + PI / 2.0 + (0.9 if i % 2 else -0.9)) * (RADIUS[h.art] + 0.4)
		var p: Vector2 = h.ort + seite
		if Form.dorfweg(p) > 0.2:
			(fass if i % 3 else kiste).append(Netzbau.lage(Vector3(p.x, Form.hoehe(p.x, p.y), p.y), r.randf() * TAU, 1.05))
	_setzen("fass", fass, Netzbau.stoff("nahstoff"))
	_setzen("kiste", kiste, Netzbau.stoff("nahstoff"))
	var lampen: Array[Transform3D] = []
	for w: Array in Form.WEGE:
		var q: Array = w[0]
		for i in q.size() - 1:
			var a: Vector2 = q[i]
			var b: Vector2 = q[i + 1]
			for k in int(a.distance_to(b) / 13.0) + 1:
				var p: Vector2 = a.lerp(b, (k + 0.5) / (int(a.distance_to(b) / 13.0) + 1)) + (b - a).orthogonal().normalized() * (w[1] + 0.5) * (1.0 if (i + k) % 2 else -1.0)
				if absf(p.y - Form.bach_z(p.x)) > 7.5 and p.distance_to(Form.MARKT) > 6.0 and Form.dorfweg(p) > 0.1:
					lampen.append(Netzbau.lage(Vector3(p.x, Form.hoehe(p.x, p.y), p.y)))
	_lampen = _setzen("strassenlaterne", lampen, stoff)
	_lampen_orte = lampen

func _felder(r: RandomNumberGenerator) -> void:
	var korn: Array[Transform3D] = []
	var kohl: Array[Transform3D] = []
	var zaun: Array[Transform3D] = []
	var heu: Array[Transform3D] = []
	for f: Array in [[-24, 134, 0], [-10, 134, 1], [-24, 145, 1], [-10, 145, 0], [-38, 145, 0], [30, 128, 0], [44, 128, 1], [44, 139, 0], [58, 134, 0], [-24, 156, 0], [-10, 156, 0], [46, 150, 1], [60, 145, 0]]:
		var p := Vector3(f[0], 0, f[1])
		p.y = Form.hoehe(p.x, p.z) + 0.05
		var nx := (Form.hoehe(p.x + 5, p.z) - Form.hoehe(p.x - 5, p.z)) / 10.0
		var nz := (Form.hoehe(p.x, p.z + 4) - Form.hoehe(p.x, p.z - 4)) / 8.0
		(korn if f[2] == 0 else kohl).append(Transform3D(Basis.from_euler(Vector3(-atan(nz), 0, atan(nx))), p))
		for i in 4:
			for s: float in [-1.0, 1.0]:
				var z := Vector3(p.x - 4.8 + i * 3.1, 0, p.z + s * 5.3)
				if r.randf() < 0.8:
					z.y = Form.hoehe(z.x, z.z)
					zaun.append(Netzbau.lage(z))
	for i in 16:
		var p := Vector2(r.randf_range(-44, 62), r.randf_range(122, 170))
		if Form.dorfweg(p) > 1.5 and p.distance_to(Form.MUEHLE) > 8.0:
			heu.append(Netzbau.lage(Vector3(p.x, Form.hoehe(p.x, p.y), p.y), r.randf() * TAU, 1.2))
	for h: Dictionary in _haus: # Gartenzäune hinter manchen Häusern
		if r.randf() < 0.4 and h.art != 5:
			for i in 3:
				var o: Vector3 = h.lage * Vector3((i - 1) * 3.05, 0, -RADIUS[h.art] - 2.2)
				if Form.dorfweg(Vector2(o.x, o.z)) > 0.6:
					o.y = Form.hoehe(o.x, o.z)
					zaun.append(Netzbau.lage(o, h.gier))
	_setzen("acker_korn", korn, Modelle.stoff(Color.WHITE, false, 1.0, 3.0))
	_setzen("acker_kohl", kohl, Modelle.stoff())
	_setzen("zaun", zaun, Netzbau.stoff("nahstoff"))
	_setzen("heuballen", heu, Netzbau.stoff("nahstoff"))

func _rauchen(r: RandomNumberGenerator) -> void:
	_rauch = Netzbau.stoff("dunst", {"farbe": Color("#b4b6c8"), "steigen": 7.0, "dauer": 9.0}, " rauch")
	var orte: Array[Transform3D] = []
	var zusatz := PackedColorArray()
	for h: Dictionary in _haus:
		if SCHLOT.has(h.art) and r.randf() < 0.5:
			var phase := r.randf()
			h.rauch = orte.size() # ab hier neun Ballen
			for i in 9:
				orte.append(Transform3D(Basis(), h.lage * SCHLOT[h.art]))
				zusatz.append(Color(fposmod(phase + i / 9.0, 1.0), 0.5, r.randf_range(0.75, 1.3), r.randf()))
	_rauchmenge = Netzbau.menge(Modelle.netz("ballen_klein"), orte, self, _rauch, false, PackedColorArray(), zusatz)

func _beschaedigen(r: RandomNumberGenerator) -> void:
	# Drei Gruppen: ab 90, 80 und 70 Prozent Stimmung
	for stufe in 3:
		var orte: Array[Transform3D] = []
		for i in range(stufe, ZAHL[1], 3 if stufe else 4):
			var h: Dictionary = _haus[i]
			if DACH.has(ARTEN[h.art]):
				var d: Array = DACH[ARTEN[h.art]]
				var s := 1.0 if i % 2 else -1.0
				orte.append(h.lage * Transform3D(Basis.from_euler(Vector3(s * deg_to_rad(d[2]), 0, 0)), Vector3(r.randf_range(-1.6, 1.6), d[0], s * d[1])))
		var m := Netzbau.menge(Modelle.netz("dachschaden"), orte, self, Netzbau.stoff("nahstoff"))
		m.visible = false
		_schaeden.append(m)

func _schmuecken() -> void:
	var ketten := []
	for i in 7: # sternförmig über den Markt
		var d := Vector2.from_angle(i * TAU / 7.0 + 0.5) * (Form.MARKT_RADIUS + 1.0)
		ketten.append([Vector3(Form.MARKT.x, 6.4, Form.MARKT.y), Vector3(Form.MARKT.x + d.x, 5.4, Form.MARKT.y + d.y), 1.3])
	for z: float in [30.0, 41.0, 76.0, 88.0]:
		ketten.append([Vector3(-5.0, 5.0, z), Vector3(11.0, 5.0, z + 2.0), 1.1])
	for x: float in [-46.0, -24.0, 22.0, 44.0]:
		ketten.append([Vector3(x - 8.0, 5.2, 24.5), Vector3(x + 8.0, 5.2, 24.0), 1.3])
	_schmuck = wimpelketten(ketten, self)
	_wimpel = Netzbau.stoff("wimpel")
	var mast := Netzbau.new()
	mast.kasten(Vector3(Form.MARKT.x - 0.1, 3.0, Form.MARKT.y - 0.1), Vector3(Form.MARKT.x + 0.1, 6.6, Form.MARKT.y + 0.1))
	_schmuck.append(mast.fertig(_uni(Color("#6f4a30")), self))

static func _uni(f: Color, leuchten := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = f
	m.roughness = 1.0
	m.metallic_specular = 0.0
	if leuchten:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

## Bunte Wimpel und kleine Lichter an durchhängenden Schnüren. ketten: [von, bis, Durchhang]
static func wimpelketten(ketten: Array, eltern: Node) -> Array[Node3D]:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array() # x: Lage auf der Schnur 0..1, y: eigene Zahl je Kette
	var f := PackedColorArray()
	var idx := PackedInt32Array()
	var nr := 0
	var lichter: Array[Transform3D] = []
	var farben := [Color("#c8433a"), Color("#f3e6cf"), Color("#e0a93a"), Color("#4f8f9a"), Color("#f3e6cf")]
	for k: Array in ketten:
		var a: Vector3 = k[0]
		var b: Vector3 = k[1]
		var zahl := int(a.distance_to(b) / 0.62)
		var quer := (b - a).normalized()
		var nor := quer.cross(Vector3.UP).normalized()
		nr += 1
		for i in zahl:
			var t := (i + 0.5) / zahl
			var o := a.lerp(b, t) - Vector3(0, 4.0 * k[2] * t * (1.0 - t), 0)
			var s := p.size()
			p.append_array([o - quer * 0.22, o + quer * 0.22, o + Vector3(0, -0.52, 0)])
			uv.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)])
			for j in 3:
				uv2.append(Vector2(t, nr))
				n.append(nor)
				f.append(farben[i % 5])
			idx.append_array([s, s + 1, s + 2])
			# Schnur
			var o2 := a.lerp(b, t + 1.0 / zahl) - Vector3(0, 4.0 * k[2] * (t + 1.0 / zahl) * (1.0 - t - 1.0 / zahl), 0)
			s = p.size()
			p.append_array([o + Vector3.UP * 0.02, o2 + Vector3.UP * 0.02, o2 - Vector3.UP * 0.02, o - Vector3.UP * 0.02])
			for j in 4:
				uv2.append(Vector2(t + (1.0 / zahl if j == 1 or j == 2 else 0.0), nr))
				uv.append(Vector2.ZERO)
				n.append(nor)
				f.append(Color("#6f4a30"))
			idx.append_array([s, s + 1, s + 2, s, s + 2, s + 3])
			if i % 3 == 1:
				lichter.append(Netzbau.lage(o + Vector3(0, -0.1, 0), 0.0, 0.10))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = f
	arr[Mesh.ARRAY_INDEX] = idx
	var r: Array[Node3D] = [Netzbau.aufstellen(Netzbau.aus_feldern(arr), Netzbau.stoff("wimpel"), eltern, false)]
	var klein := SphereMesh.new()
	klein.radial_segments = 6
	klein.rings = 3
	r.append(Netzbau.menge(klein, lichter, eltern, _uni(Color(1.0, 0.82, 0.45) * 1.25, true), false))
	return r

func stimmung(s: float) -> void:
	_licht = clampf((s - 0.7) / 0.3, 0.0, 1.0) * 0.85 + 0.15
	_fenster(1.0)
	for i in 3:
		_schaeden[i].visible = s < 0.95 - i * 0.1
	for w in _schmuck:
		w.visible = s > 0.95
	_rauch.set_shader_parameter("dichte", 1.0 if s > 0.85 else 0.55)

## Anteil des Fensterlichts, das gerade brennt (flackert nur beim Hochbau)
func _fenster(anteil: float) -> void:
	for m in Netzbau.alle("haus"):
		m.set_shader_parameter("licht", _licht * anteil)

## Zeigt das Dorf fertig, so wie es zum Stockwerk gehört. Das Wachsen beim Hochbau macht bau_stellen.
func stock_zeigen(stock: int, _mit_ploppen := false) -> void:
	for i in range(ZAHL[1], _haus.size()):
		_groesse(_haus[i], 1.0 if i < ZAHL[clampi(stock, 1, 4)] else 0.001)

func _groesse(h: Dictionary, g: float, hoch := 1.0) -> void:
	for m: Dictionary in [_haufen, _schatten]:
		m[h.art].multimesh.set_instance_transform(h.nr, h.lage * Transform3D(Basis.from_scale(Vector3(g, g * hoch, g)), Vector3.ZERO))
	if h.has("rauch"): # ohne Haus kein Rauch
		var schlot: Vector3 = h.lage * SCHLOT[h.art]
		for i in 9:
			_rauchmenge.multimesh.set_instance_transform(h.rauch + i, Transform3D(Basis(), schlot - Vector3(0.0, 0.0 if g > 0.9 else 900.0, 0.0)))

## Kirchenglocke läuten: Sekunden
func laeuten(dauer: float) -> void:
	_schwung = dauer

func _process(delta: float) -> void:
	_zeit += delta
	_fluegel.rotate_object_local(Vector3.BACK, delta * 0.55)
	if _schwung > 0.0:
		_schwung -= delta
		_glocke.rotation.x = sin(_zeit * 4.6) * 0.75 * clampf(_schwung * 0.5, 0.0, 1.0)

# --- Hochbau: das Dorf bebt mit, bekommt neue Häuser und feiert. Alles eine Funktion der Zeit. ---

func bau_setzen(plan: Dictionary, _alt_hoch: float, _grafik: int, blitze: bool) -> void:
	_plan = plan
	_blitze = blitze
	_neue.clear()
	var von: int = ZAHL[clampi(plan.stock - 1, 1, 4)]
	var bis: int = ZAHL[clampi(plan.stock, 1, 4)]
	var m: Dictionary = plan.marken
	for i in range(von, bis): # nacheinander zwischen details und stille, das letzte sitzt kurz vor der Stille
		_neue.append([_haus[i], lerpf(m.details + 0.15, m.stille - NEU_DAUER - 0.1, float(i - von) / maxf(bis - von - 1, 1.0))])

func bau_stellen(t: float) -> void:
	if _plan.is_empty():
		return
	var m: Dictionary = _plan.marken
	var beben := _beben(t, m)
	_wimpel.set_shader_parameter("zeit", t)
	_wimpel.set_shader_parameter("zittern", beben)
	_wimpel.set_shader_parameter("fest", smoothstep(m.licht, m.licht + 0.5, t) * smoothstep(m.ende, m.ende - 0.6, t))
	for i in _lampen_orte.size():
		var ph := i * 2.399
		_lampen.multimesh.set_instance_transform(i, _lampen_orte[i] * Transform3D(Basis.from_euler(Vector3(sin(t * 41.0 + ph), 0.0, sin(t * 47.0 + ph * 1.7)) * 0.030 * beben), Vector3.ZERO))
	_fenster(_flackern(t, m))
	for n: Array in _neue:
		var u: float = clampf((t - n[1]) / NEU_DAUER, 0.0, 1.0)
		var w := u - 1.0
		var g := 1.0 + 2.7 * w * w * w + 1.7 * w * w # schießt etwas über das Ziel hinaus
		_groesse(n[0], maxf(0.001, g), 1.0 + 0.22 * sin(u * TAU) * (1.0 - u))
	# Ab dem Licht läutet die Kirche
	_glocke.rotation.x = sin((t - m.licht) * 4.6) * 0.75 * smoothstep(m.licht, m.licht + 0.4, t) * smoothstep(m.ende, m.ende - 0.5, t)

func bau_ende() -> void:
	if _plan.is_empty():
		return
	_wimpel.set_shader_parameter("zittern", 0.0)
	_wimpel.set_shader_parameter("fest", 0.0)
	for i in _lampen_orte.size():
		_lampen.multimesh.set_instance_transform(i, _lampen_orte[i])
	_fenster(1.0)
	_glocke.rotation.x = 0.0
	stock_zeigen(_plan.stock)
	_plan = {}

## Wie stark der Boden im Dorf bebt: Grollen im Auftakt, Ruck, Schlussstein
func _beben(t: float, m: Dictionary) -> float:
	var b: float = 0.35 * smoothstep(0.1, m.ruck, t) if t < m.ruck else 0.35 * exp(-(t - m.ruck) * 2.0)
	for schlag: Array in [[m.ruck, 1.0], [m.schluss, 1.2]]:
		if t >= schlag[0]:
			b += schlag[1] * exp(-(t - schlag[0]) * 3.5)
	return b

## Fensterlicht: zuckt kurz vor dem Ruck, geht beim Ruck fast aus und kommt flackernd wieder. Ohne Blitze nur ein weiches Dimmen.
func _flackern(t: float, m: Dictionary) -> float:
	var a: float = t - m.ruck
	if not _blitze:
		return 1.0 - 0.45 * smoothstep(-0.4, 0.0, a) * smoothstep(1.2, 0.2, a)
	var stark: float = 0.75 * smoothstep(-0.65, 0.0, a) if a < 0.0 else exp(-a * 2.4)
	var zuck := 0.5 + 0.5 * sin(t * 37.0) * sin(t * 23.0 + 1.0)
	return 1.0 - 0.9 * stark * smoothstep(0.35, 0.65, zuck)
