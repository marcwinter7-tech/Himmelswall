extends Node3D
## Vogelschwärme, die nur den Hochbau begleiten: Sie sitzen auf der Krone, fliegen beim Ruck erschrocken auf, ziehen vor der Mauer
## vorbei und geben den Quadern einen Maßstab. Je Schwarm ein Zeichenaufruf, geflogen wird in vogel.gdshader aus der Zeit.

const Form := preload("res://src/oberflaeche/welt/landform.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")

const ANTEIL := [0.33, 0.8, 1.0] ## je Grafikstufe
## Alle Schwärme: Zahl, Breite des Schwarms in Metern (x, y, z), Größe der Vögel (Spannweite in Metern).
## boden = Höhen zählen ab Mauerfuß (sonst ab Laufweg der Krone), abheben / verzug = Sekunden, versteckt = sitzt unsichtbar im Laub,
## tauben = hell mit dunklen Spitzen, dort wo der Hintergrund dunkel ist, keil = fliegt in zwei Reihen
const SCHWAERME := {
	"kreis": {"zahl": 7, "streu": Vector3(6.0, 2.5, 4.0), "gross": 1.7, "wuseln": 0.8, "schlag": 1.7, "gleiten": 1.0},
	"gelaender": {"zahl": 28, "streu": Vector3(9.0, 4.0, 5.0), "gross": 1.35, "abheben": 1.1, "wuseln": 0.9, "schlag": 5.0},
	"zinnen": {"zahl": 60, "streu": Vector3(11.0, 3.4, 3.6), "gross": 1.25, "abheben": 1.2, "wuseln": 1.2, "schlag": 4.6},
	"unten": {"zahl": 42, "boden": true, "streu": Vector3(13.0, 3.6, 3.6), "gross": 1.3, "wuseln": 1.2, "schlag": 4.0},
	"weit": {"zahl": 60, "boden": true, "tauben": true, "streu": Vector3(13.0, 3.6, 4.0), "gross": 1.7, "wuseln": 1.3, "schlag": 3.6},
	"wald_mauer": {"zahl": 44, "boden": true, "versteckt": true, "streu": Vector3(9.0, 6.0, 7.0), "gross": 1.5, "abheben": 0.8, "wuseln": 1.4, "schlag": 5.0},
	"wald_links": {"zahl": 64, "boden": true, "versteckt": true, "tauben": true, "streu": Vector3(11.0, 6.0, 20.0), "gross": 1.8, "abheben": 1.1, "wuseln": 1.5, "schlag": 4.4},
	"wald_rechts": {"zahl": 64, "boden": true, "versteckt": true, "tauben": true, "streu": Vector3(11.0, 6.0, 20.0), "gross": 1.8, "abheben": 1.1, "wuseln": 1.5, "schlag": 4.4},
	"zug": {"zahl": 17, "keil": true, "gross": 2.3, "wuseln": 0.25, "schlag": 1.6, "gleiten": 0.35},
}

var _schwarm := {} ## Name: MultiMeshInstance3D
var _zeiten := {} ## Name: [ab wann, bis wann] zu sehen
var _alt_hoch := 17.0

func bauen(_welt: Node3D) -> void:
	var netz := _vogel()
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for name: String in SCHWAERME:
		var s: Dictionary = SCHWAERME[name]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = netz
		mm.instance_count = s.zahl
		for i: int in s.zahl:
			var verzug := r.randf() * 0.35 if s.has("abheben") else 0.0
			var streu: Vector3 = s.get("streu", Vector3.ZERO)
			var platz := _im_schwarm(r) * streu
			var sitz := Vector3.ZERO
			match name:
				"gelaender": # oben auf dem Geländer der Dorfseite, ein paar Mutlose fliegen schon vor dem Ruck auf
					sitz = Vector3(r.randf_range(-19.0, 19.0), 1.30, 11.62)
					verzug = r.randf_range(-0.55, -0.15) if i % 4 == 0 else r.randf_range(0.0, 0.25)
				"zinnen": # auf den Zinnen, je Zinne höchstens drei
					sitz = Vector3(-3.2 * float(i % 18) - 1.6 + r.randf_range(-0.6, 0.6) + 6.4, 2.0, r.randf_range(0.15, 0.65))
					verzug = 0.02 + float(i % 18) * 0.022 + r.randf() * 0.2
				"wald_mauer":
					sitz = Vector3(r.randf_range(44.0, 66.0), 0.0, r.randf_range(-12.0, -3.0))
					sitz.y = Form.hoehe(sitz.x, sitz.z) + r.randf_range(4.0, 8.0)
				"wald_links", "wald_rechts":
					var seite := -1.0 if name == "wald_links" else 1.0
					sitz = Vector3(seite * r.randf_range(41.0, 60.0), 0.0, r.randf_range(-95.0, -14.0))
					sitz.y = Form.hoehe(sitz.x, sitz.z) + r.randf_range(4.0, 8.0)
					verzug += absf(sitz.z) / 170.0 # die Druckwelle kommt weiter hinten später an
				"zug": # zwei Reihen wie ein Keil: x quer, z hinter der Spitze, zur Kamera geneigt, damit man die Form sieht
					var n := (i + 1) / 2
					var quer := (1.0 if i % 2 else -1.0) * n * 2.1
					platz = Vector3(quer, -quer * 0.32 + r.randf_range(-0.2, 0.2), n * 2.2) + Vector3(r.randf_range(-0.3, 0.3), 0.0, r.randf_range(-0.4, 0.4))
			var g: float = s.gross * r.randf_range(0.85, 1.15)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * g), sitz))
			mm.set_instance_custom_data(i, Color(platz.x, platz.y, platz.z, verzug))
			mm.set_instance_color(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
		var stoff := ShaderMaterial.new()
		stoff.shader = preload("res://assets/shader/vogel.gdshader")
		stoff.set_shader_parameter("abheben", s.get("abheben", 0.0))
		stoff.set_shader_parameter("sichtbar_sitzen", 0.0 if s.get("versteckt", false) else 1.0)
		stoff.set_shader_parameter("wuseln", s.wuseln)
		stoff.set_shader_parameter("schlag_tempo", s.schlag)
		stoff.set_shader_parameter("gleiten", s.get("gleiten", 0.0))
		stoff.set_shader_parameter("keil", 1.0 if s.has("keil") else 0.0)
		if s.has("tauben"):
			stoff.set_shader_parameter("dunkel", Color(0.95, 0.92, 0.86))
			stoff.set_shader_parameter("hell", Color(0.34, 0.33, 0.45))
		var k := MultiMeshInstance3D.new()
		k.multimesh = mm
		k.material_override = stoff
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.custom_aabb = AABB(Vector3(-200, -80, -300), Vector3(400, 200, 500))
		k.visible = false
		add_child(k)
		_schwarm[name] = k

## Ein Punkt in der Kugel, zur Mitte hin dichter
static func _im_schwarm(r: RandomNumberGenerator) -> Vector3:
	var p := Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.5
	return p.limit_length(1.2)

## Ein Vogel mit 1 m Spannweite, Schnabel nach +z, wenige klare Flächen. UV und UV2 siehe vogel.gdshader
static func _vogel() -> ArrayMesh:
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var dreieck := func(a: Vector3, b: Vector3, c: Vector3, ab: PackedFloat32Array, seite: float, hell: float) -> void:
		p.append_array([a, b, c])
		for i in 3:
			uv.append(Vector2(ab[i], seite))
			uv2.append(Vector2(hell, 0.0))
	# Körper: Doppelpyramide, Bauch hell, dazu Schwanzfächer und Schnabel
	var ring := [Vector3(0.08, 0.0, 0.05), Vector3(0.0, 0.08, 0.04), Vector3(-0.08, 0.0, 0.05), Vector3(0.0, -0.075, 0.05)]
	var null3 := PackedFloat32Array([0.0, 0.0, 0.0])
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		var bauch := 1.0 if i >= 2 else 0.0
		dreieck.call(a, b, Vector3(0.0, 0.025, 0.24), null3, 0.0, bauch)
		dreieck.call(b, a, Vector3(0.0, 0.01, -0.20), null3, 0.0, bauch)
	dreieck.call(Vector3(0.0, 0.015, -0.13), Vector3(0.085, 0.01, -0.33), Vector3(-0.085, 0.01, -0.33), null3, 0.0, 0.0)
	dreieck.call(Vector3(0.018, 0.02, 0.22), Vector3(-0.018, 0.02, 0.22), Vector3(0.0, 0.012, 0.29), null3, 0.0, 1.0)
	# Flügel: Arm und Hand, die Hand läuft spitz nach hinten aus. x steckt in UV.x, die z-Werte bleiben im Netz.
	for s: float in [-1.0, 1.0]:
		var teil := func(q: Array, hell: float) -> void:
			dreieck.call(Vector3(s * q[0].x, 0, q[0].y), Vector3(s * q[1].x, 0, q[1].y), Vector3(s * q[2].x, 0, q[2].y), PackedFloat32Array([q[0].x, q[1].x, q[2].x]), s, hell)
		teil.call([Vector2(0.0, 0.13), Vector2(0.27, 0.17), Vector2(0.27, -0.07)], 0.0)
		teil.call([Vector2(0.0, 0.13), Vector2(0.27, -0.07), Vector2(0.0, -0.13)], 0.0)
		teil.call([Vector2(0.27, 0.17), Vector2(0.39, 0.09), Vector2(0.27, -0.07)], 0.0)
		teil.call([Vector2(0.39, 0.09), Vector2(0.50, -0.09), Vector2(0.27, -0.07)], 1.0) # Flügelspitzen
	var f := []
	f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = p
	f[Mesh.ARRAY_TEX_UV] = uv
	f[Mesh.ARRAY_TEX_UV2] = uv2
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
	return netz

# --- Hochbau ---

func bau_setzen(plan: Dictionary, alt_hoch: float, grafik: int, _blitze: bool) -> void:
	_alt_hoch = alt_hoch
	var m: Dictionary = plan.marken
	var h := alt_hoch
	var x: float = plan.blick_x
	var sp: float = plan.spiegel
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 60
	# Kreisen im Auftakt ruhig neben dem Riss über der Krone, bis der Ruck kommt
	_bahn("kreis", 0.0, 5.5, [-1.0, m.ruck], sp, 0.0, [Vector3(-25, 15, 0), Vector3(-17, 17, -8), Vector3(-8, 18, -4), Vector3(-9, 18, 7), Vector3(-19, 17, 11), Vector3(-26, 17, 3)], r)
	# Vom Geländer hoch und über die Mauer weg aufs Feld
	_bahn("gelaender", m.ruck, 3.0, [-1.0, 5.0], sp, 0.0, [Vector3(0, 4, 13), Vector3(-6, 9, 12), Vector3(-15, 14, 6), Vector3(-28, 17, -6), Vector3(-44, 18, -20), Vector3(-62, 18, -34)], r)
	# Von den Zinnen auf, hinaus vors Feld und in Augenhöhe an der Mauer entlang davon, weg von der Kamera
	_bahn("zinnen", m.ruck, 3.5, [-1.0, 12.0 * plan.s], sp, x, [Vector3(-13, 3, -1), Vector3(-17, 5, -7), Vector3(-25, 3, -12), Vector3(-38, -1, -13), Vector3(-55, -4, -11), Vector3(-76, -2, -10)], r)
	# In der Einstellung von unten: quer vor der alten Mauer vorbei, unter der Fuge, damit der Aufbau frei bleibt
	_bahn("unten", 12.0 * plan.s - 0.3, 3.2, [12.0 * plan.s - 0.3, m.details], sp, x, [Vector3(36, h - 9, -8), Vector3(24, h - 7, -9), Vector3(10, h - 5, -9.5), Vector3(-4, h - 5.5, -9), Vector3(-18, h - 3.5, -8), Vector3(-34, h + 1, -9)], r)
	# In der Weiten: über die Dächer und vor der Dorfseite der Mauer entlang
	_bahn("weit", m.details - 0.5, 3.2, [m.details - 0.5, m.schluss], 1.0, 0.0, [Vector3(30, h - 5, 34), Vector3(20, h - 3.5, 29), Vector3(6, h - 3, 25), Vector3(-10, h - 3, 23), Vector3(-26, h - 1, 21), Vector3(-42, h + 5, 17)], r)
	# Schlussstein: aus dem Wald an der Mauer und auf beiden Seiten des Feldes
	_bahn("wald_mauer", m.schluss - 0.1, 1.7, [m.schluss - 0.1, m.licht], sp, 0.0, [Vector3(52, h + 7, -4), Vector3(45, h + 12, -5), Vector3(37, h + 15, -4), Vector3(28, h + 18, 0), Vector3(18, h + 21, 6), Vector3(6, h + 25, 16)], r)
	for seite: float in [-1.0, 1.0]:
		_bahn("wald_links" if seite < 0.0 else "wald_rechts", m.schluss + 0.05, 3.6, [m.schluss, m.ende], 1.0, 0.0, [Vector3(46 * seite, h, -46), Vector3(41 * seite, h + 8, -54), Vector3(33 * seite, h + 11, -68), Vector3(23 * seite, h + 11, -86), Vector3(14 * seite, h + 13, -108), Vector3(8 * seite, h + 18, -134)], r)
	# Belohnung: ein Zug großer Vögel zieht ruhig hoch über dem Wald durch das Licht, höher als die aufgescheuchten Schwärme
	_bahn("zug", m.licht, 2.5, [m.licht, m.ende], sp, 0.0, [Vector3(-31, 15, -36), Vector3(-28, 16, -42), Vector3(-24.5, 16.8, -48), Vector3(-20.5, 17.4, -54), Vector3(-16, 17.8, -60), Vector3(-11, 18, -66)], r)
	for name: String in _schwarm:
		var mm: MultiMesh = _schwarm[name].multimesh
		var anteil: float = 1.0 if plan.gross and grafik > 0 else ANTEIL[grafik]
		mm.visible_instance_count = maxi(3, int(mm.instance_count * anteil))

func _bahn(name: String, von: float, dauer: float, zu_sehen: Array, spiegel: float, versatz: float, punkte: Array, r: RandomNumberGenerator) -> void:
	var p := PackedVector3Array()
	for q: Vector3 in punkte: # je Stockwerk ein wenig anders
		p.append(q + Vector3(r.randf_range(-1.0, 1.0), r.randf_range(-0.5, 0.5), r.randf_range(-0.8, 0.8)))
	var stoff: ShaderMaterial = _schwarm[name].material_override
	stoff.set_shader_parameter("bahn", p)
	stoff.set_shader_parameter("von", von)
	stoff.set_shader_parameter("dauer", dauer)
	stoff.set_shader_parameter("spiegel", spiegel)
	stoff.set_shader_parameter("versatz_x", versatz)
	_zeiten[name] = zu_sehen

func bau_stellen(t: float) -> void:
	var boden := -(_alt_hoch + Plan.hub(t))
	for name: String in _zeiten:
		var k: MultiMeshInstance3D = _schwarm[name]
		k.visible = t >= _zeiten[name][0] and t < _zeiten[name][1]
		if k.visible:
			var stoff: ShaderMaterial = k.material_override
			stoff.set_shader_parameter("zeit", t)
			stoff.set_shader_parameter("boden_y", boden if SCHWAERME[name].has("boden") else 0.0)

func bau_ende() -> void:
	for name: String in _schwarm:
		_schwarm[name].visible = false
