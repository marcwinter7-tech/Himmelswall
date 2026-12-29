extends Node3D
## Himmel, Sonne, Umgebungslicht, Nebel und Wolken samt Grafikstufen. Bleibt beim Hochbauen stehen.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Riss := preload("res://src/oberflaeche/welt/riss.gd")

const ZUR_SONNE := Vector3(0.62, 0.70, 0.36) ## von links hinter der Mauer: Brocken und Dorf sind von vorn beleuchtet

var umgebung := Environment.new()
var sonne := DirectionalLight3D.new()
var _wolken: Array[MeshInstance3D] = []
var _wolkenstoff: ShaderMaterial
var _schein: ShaderMaterial
var _aufhellung: MeshInstance3D
var _bau := {} ## Plan des laufenden Hochbaus

func bauen() -> void:
	var h := ShaderMaterial.new()
	h.shader = load("res://assets/shader/himmel.gdshader")
	h.set_shader_parameter("rauschen", Netzbau.RAUSCHEN)
	h.set_shader_parameter("riss_richtung", Riss.richtung())
	var sky := Sky.new()
	sky.sky_material = h
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	umgebung.background_mode = Environment.BG_SKY
	umgebung.sky = sky
	umgebung.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	umgebung.ambient_light_color = Color("#8d95dd")
	umgebung.ambient_light_sky_contribution = 0.45
	umgebung.ambient_light_energy = 0.62
	umgebung.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	umgebung.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	umgebung.tonemap_exposure = 1.0
	umgebung.fog_enabled = true
	umgebung.fog_mode = Environment.FOG_MODE_DEPTH
	umgebung.fog_light_color = Color("#a9c4e6")
	umgebung.fog_light_energy = 0.92
	umgebung.fog_sun_scatter = 0.12
	umgebung.fog_density = 0.78
	umgebung.fog_depth_begin = 120.0
	umgebung.fog_depth_end = 1500.0
	umgebung.fog_depth_curve = 0.75
	umgebung.fog_sky_affect = 0.0
	umgebung.glow_hdr_threshold = 1.0
	umgebung.glow_intensity = 0.55
	umgebung.glow_bloom = 0.0
	umgebung.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	umgebung.ssao_radius = 1.4
	umgebung.ssao_intensity = 1.6
	umgebung.ssao_power = 1.6
	umgebung.ssao_light_affect = 0.15
	umgebung.adjustment_enabled = true
	umgebung.adjustment_saturation = 1.08
	umgebung.adjustment_contrast = 1.03
	var u := WorldEnvironment.new()
	u.environment = umgebung
	add_child(u)
	sonne.transform.basis = Basis.looking_at(-ZUR_SONNE.normalized())
	sonne.light_color = Color("#ffe9c4")
	sonne.light_energy = 1.12
	sonne.shadow_enabled = true
	sonne.shadow_blur = 0.8
	sonne.shadow_normal_bias = 1.6
	sonne.directional_shadow_blend_splits = false
	add_child(sonne)
	_wolken_bauen()

func _wolken_bauen() -> void:
	var stoff := Netzbau.stoff("wolke", {"zur_sonne": ZUR_SONNE.normalized(), "mitte": Riss.richtung()})
	_wolkenstoff = stoff
	var r := RandomNumberGenerator.new()
	r.seed = 12
	# [Richtung in Grad, Höhe über dem Horizont in Grad, Entfernung, Größe, violetter Schein]
	for w: Array in [[-58, 13, 520, 2.3], [-40, 23, 460, 1.7], [-33, 9, 760, 2.6], [-20, 12, 700, 1.6, 0.5], [24, 10, 740, 2.2, 0.4], [33, 25, 520, 1.6, 0.25], [47, 12, 560, 2.4], [66, 20, 460, 2.0], [84, 11, 620, 2.6],
			[-80, 24, 430, 1.8], [-98, 12, 600, 2.6], [105, 27, 420, 1.7], [122, 13, 640, 2.6], [143, 21, 500, 2.0], [160, 11, 760, 2.8], [180, 24, 480, 1.9], [-164, 13, 660, 2.4], [-146, 26, 450, 1.7], [-122, 15, 580, 2.5], [6, 58, 420, 1.3], [-70, 48, 400, 1.4], [150, 50, 400, 1.5]]:
		var a := deg_to_rad(w[0])
		var e := deg_to_rad(w[1])
		var m := Netzbau.aufstellen(Modelle.netz(["wolke_a", "wolke_b", "wolke_c"][r.randi() % 3]), stoff, self, false)
		m.position = Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)) * float(w[2])
		m.rotation.y = -a + r.randf_range(-0.3, 0.3)
		m.scale = Vector3.ONE * float(w[3])
		if w.size() > 4:
			m.set_instance_shader_parameter("violett", w[4])
		_wolken.append(m)
	# Hellt nach dem Hochbau den Himmel über dem Tal auf. Eigene Fläche statt himmel.gdshader: der bleibt fest, sonst wird das Umgebungslicht neu berechnet.
	var q := QuadMesh.new()
	q.size = Vector2(3600.0, 1500.0)
	_schein = Netzbau.stoff("schein", {"farbe": Color("#ffe2a8"), "farbe_rand": Color("#ffb468"), "strahlen": 0.35}, " himmel")
	_schein.render_priority = -2
	_aufhellung = Netzbau.aufstellen(q, _schein, self, false)
	_aufhellung.position = Vector3(120.0, 160.0, -1900.0)
	_aufhellung.visible = false

func grafik(stufe: int) -> void:
	umgebung.glow_enabled = stufe > 0
	umgebung.ssao_enabled = stufe > 1
	sonne.directional_shadow_mode = [DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][stufe]
	sonne.directional_shadow_max_distance = [90.0, 170.0, 230.0][stufe]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192][stufe], true)
	if not is_inside_tree():
		await tree_entered
	var v := get_viewport()
	var glaettung: int = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][stufe]
	# Godot übersetzt Shader nur für die Kantenglättung aus den Projekteinstellungen im Voraus. Ohne diese Zeile wird auf
	# hoher Grafik alles erst beim ersten Auftauchen übersetzt, und es ruckelt (gemessen: 38 Mal allein im Hochbau).
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", glaettung)
	v.msaa_3d = glaettung
	v.scaling_3d_scale = [0.8, 1.0, 1.0][stufe]

func _process(delta: float) -> void:
	for w in _wolken: # gemächlich nach rechts um die Welt
		w.position = w.position.rotated(Vector3.UP, -delta * 0.0012)
		w.rotation.y -= delta * 0.0012

# --- Hochbau: die Druckwelle drückt die Wolken weg, danach wird der Himmel hell ---

func bau_setzen(plan: Dictionary, _alt_hoch: float, _grafik: int, _blitze: bool) -> void:
	_bau = plan

func bau_stellen(t: float) -> void:
	var m: Dictionary = _bau.marken
	var tau: float = t - m.schluss - 0.12 # so lange braucht die Welle bis zu ihnen
	var stoss := 0.0
	if tau > 0.0: # weichen schnell und kommen langsam zurück
		stoss = 85.0 * (1.0 - exp(-tau * 3.0)) * (1.0 - smoothstep(m.licht + 0.4, m.ende - 0.02, t))
	_wolkenstoff.set_shader_parameter("stoss", stoss)
	var hell: float = smoothstep(m.licht, m.licht + 0.7, t) * (1.0 - smoothstep(m.ende - 1.2, m.ende - 0.05, t))
	_aufhellung.visible = hell > 0.002
	_schein.set_shader_parameter("staerke", 0.42 * hell)
	_schein.set_shader_parameter("dreh", t * 0.01)

func bau_ende() -> void:
	_wolkenstoff.set_shader_parameter("stoss", 0.0)
	_aufhellung.visible = false
