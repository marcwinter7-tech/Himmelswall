extends Node3D
## Das Licht beim Hochbau: warmes Glühen aus der aufgebrochenen Fuge, das jeder Quader ein Stück weiter zumauert, bis der
## Schlussstein das letzte Leuchten schließt. Danach fallen Sonnenbalken durch den Staub. Alles reine Funktion der Zeit.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")
const Himmel := preload("res://src/oberflaeche/welt/himmel.gd")

const MENGE := [0.4, 1.0, 1.4] ## je Grafikstufe
const SOHLE := 1.42 ## so weit reicht die Krone unter ihren Laufweg
const WEIT := 124.0
const LAMPEN := 5 ## je Seite
const LAMPEN_ABSTAND := 15.0

var _an_mauer := Node3D.new() ## hängt an der sinkenden Welt, Meter über dem Mauerfuß
var _an_krone := Node3D.new() ## bleibt bei der Krone
var _bett: MeshInstance3D
var _nische: MeshInstance3D
var _wand: MultiMeshInstance3D
var _saum: Array[MeshInstance3D] = []
var _strahlen: MultiMeshInstance3D
var _balken: MultiMeshInstance3D
var _lampen: Array[OmniLight3D] = []
var _nischenlampe := OmniLight3D.new()
var _glut: Array[ShaderMaterial] = [] ## Fläche, Lichtwand, Saum, Nische
var _strahl: ShaderMaterial
var _sonne: ShaderMaterial

var _plan := {}
var _alt := 17.0
var _hell := 1.0
var _lampen_an := true
var _offen: PackedFloat32Array ## je Lampe: wann die Fuge vor ihr zu ist

func bauen(welt: Node3D) -> void:
	welt.unten.add_child(_an_mauer)
	add_child(_an_krone)
	for i in 4:
		_glut.append(Netzbau.stoff("glut", {"art": [0, 1, 2, 0][i], "steht": i == 3}, " %d" % i))
	var flaeche := PlaneMesh.new()
	flaeche.size = Vector2(WEIT * 2.0, 11.9)
	_bett = Netzbau.aufstellen(flaeche, _glut[0], _an_mauer, false)
	var sohle := Netzbau.aufstellen(flaeche, _glut[0], _an_krone, false)
	sohle.position = Vector3(0.0, -SOHLE - 0.02, 6.0)
	for z: float in [-0.16, 12.16]:
		_saum.append(Netzbau.aufstellen(Netzbau.bahn(WEIT * 2.0, 2.6, Vector3.RIGHT, Vector3.DOWN, 1, 1), _glut[2], _an_krone, false))
		_saum[-1].position = Vector3(0.0, -SOHLE, z)
	var platte := QuadMesh.new()
	platte.size = Vector2(6.6, 4.4)
	_nische = Netzbau.aufstellen(platte, _glut[3], _an_mauer, false)
	var feld := QuadMesh.new()
	_wand = _schwarm(feld, _glut[1], _an_mauer)
	var streif := Netzbau.bahn(1.0, 1.0, Vector3.RIGHT, Vector3.UP, 2, 6)
	_strahl = Netzbau.stoff("strahl", {}, " fuge")
	_strahl.render_priority = 1
	_sonne = Netzbau.stoff("strahl", {"streifen": 1.0, "farbe_nah": Color("#ffe6ae"), "farbe_fern": Color("#ffd08a")}, " sonne")
	_sonne.render_priority = 4
	_strahlen = _schwarm(streif, _strahl, _an_mauer)
	_balken = _schwarm(streif, _sonne, _an_krone)
	for i in LAMPEN * 2 + 1:
		var l := _nischenlampe if i == LAMPEN * 2 else OmniLight3D.new()
		l.light_color = Color("#ff9a3c")
		l.omni_range = 13.0
		l.omni_attenuation = 0.9
		l.light_specular = 0.0
		l.shadow_enabled = false
		_an_mauer.add_child(l)
		if i < LAMPEN * 2:
			_lampen.append(l)
	_zeigen(false, false)

func _schwarm(netz: Mesh, stoff: ShaderMaterial, eltern: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = netz
	var r := MultiMeshInstance3D.new()
	r.multimesh = mm
	r.material_override = stoff
	r.custom_aabb = AABB(Vector3(-160, -40, -120), Vector3(320, 140, 240))
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(r)
	return r

func _zeigen(fuge: bool, sonne: bool) -> void:
	_an_mauer.visible = fuge
	_an_krone.visible = fuge or sonne
	for k: Node3D in _an_krone.get_children():
		k.visible = sonne if k == _balken else fuge

# --- Der Anschluss an hochbau.gd ---

func bau_setzen(plan: Dictionary, alt_hoch: float, grafik: int, blitze: bool) -> void:
	_plan = plan
	_alt = alt_hoch
	_hell = 1.0 if blitze else 0.4
	_lampen_an = grafik > 0
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 3
	_bett.position = Vector3(0.0, alt_hoch + 0.02, 6.0)
	_nische.position = Vector3(0.0, alt_hoch + 2.5, 1.35)
	var zu := {} ## "j lage": wann der Kernblock sitzt
	for k: Dictionary in plan.kerne:
		zu["%d %d" % [k.j, k.lage]] = k.t
	_wand_setzen(zu)
	_strahlen_setzen(zu, r, MENGE[grafik], blitze)
	_balken_setzen(r, MENGE[grafik])
	_offen.clear()
	for i in _lampen.size():
		var x: float = clampf(plan.blick_x, -40.0, 40.0) + (i / 2 - (LAMPEN - 1) / 2.0) * LAMPEN_ABSTAND
		_lampen[i].position = Vector3(x, alt_hoch, -3.2 if i % 2 == 0 else 15.2)
		var j := floori(x / Plan.BLOCK_BREITE)
		_offen.append(zu.get("%d 1" % j, plan.marken.stille))
	_nischenlampe.position = Vector3(0.0, alt_hoch + 2.5, -1.6)

## Lichtwand mitten in der Fuge: je Kernblock ein Feld, das erlischt, sobald er sitzt. Darüber ein Streifen, der bis zum Schluss offen bleibt.
func _wand_setzen(zu: Dictionary) -> void:
	var p := PackedFloat32Array()
	var ende: float = _plan.marken.schluss + 0.04
	for j in range(-Plan.BLOECKE / 2 - 1, Plan.BLOECKE / 2 + 1):
		for lage in 3:
			var von: float = Plan.LAGEN[lage][0] if lage < 2 else Plan.LAGEN[1][1]
			var bis: float = Plan.LAGEN[lage][1] if lage < 2 else Plan.LAGEN[1][1] + 1.0
			_stueck(p, Vector3((j + 0.5) * Plan.BLOCK_BREITE, _alt + (von + bis) / 2.0, 6.0), Vector3(Plan.BLOCK_BREITE, 0.0, 0.0), Vector3(0.0, bis - von, 0.0), Color(), Color(zu.get("%d %d" % [j, lage], ende), 0.0, 0.0, 0.0))
	_fuellen(_wand, p)

func _strahlen_setzen(zu: Dictionary, r: RandomNumberGenerator, menge: float, blitze: bool) -> void:
	var p := PackedFloat32Array()
	var ruck: float = _plan.marken.ruck
	var schluss: float = _plan.marken.schluss
	for i in roundi(150 * menge): # fächern aus der Fuge nach beiden Seiten
		var s := -1.0 if i % 2 == 0 else 1.0
		var x: float = clampf(_plan.blick_x * 0.6 + r.randf_range(-62.0, 62.0), -WEIT, WEIT)
		var hoch := r.randf()
		var j := floori(x / Plan.BLOCK_BREITE)
		var lage := 0 if hoch * (Plan.STOCK_HOEHE + Plan.UEBER - SOHLE) < Plan.LAGEN[0][1] else 1
		var weg := Vector3(r.randf_range(-0.30, 0.30), (hoch - 0.55) * 1.1 + r.randf_range(-0.15, 0.15), s).normalized()
		_strahl_dazu(p, Vector3(x, _alt, 6.0 + s * 5.9), weg, r.randf_range(0.25, 0.7), r.randf_range(4.0, 7.0), r.randf_range(5.0, 11.0), r.randf_range(0.18, 0.42), hoch, 0.18,
			ruck + absf(x - _plan.blick_x) * 0.004, zu.get("%d %d" % [j, lage], schluss), r.randf())
	# Die Nische des Schlusssteins: das letzte offene Licht, zur Stille hin immer heller
	var mitte := _alt + (Plan.SCHLUSS_HOEHE[0] + Plan.SCHLUSS_HOEHE[1]) / 2.0
	for i in maxi(roundi(16 * menge), 7):
		var o := Vector2(r.randf_range(-2.4, 2.4), r.randf_range(-1.5, 1.5))
		_strahl_dazu(p, Vector3(o.x, mitte + o.y, 0.2), Vector3(o.x * 0.22, o.y * 0.25, -1.0).normalized(), r.randf_range(0.5, 1.1), r.randf_range(2.5, 4.0), r.randf_range(9.0, 16.0), r.randf_range(0.22, 0.4), 0.0, 0.25,
			_plan.marken.stille - r.randf_range(0.2, 0.9), schluss - 0.22, r.randf())
	if blitze: # Beim Einschlag spritzt das Licht noch einmal aus den Rändern
		for i in maxi(roundi(26 * menge), 12):
			var a := (i + r.randf() * 0.7) * TAU / maxi(roundi(26 * menge), 12)
			var q := Vector2(cos(a), sin(a))
			var kante := q / maxf(absf(q.x) / 3.0, absf(q.y) / 2.25)
			_strahl_dazu(p, Vector3(kante.x, mitte + kante.y, -0.3), Vector3(q.x, q.y, -0.35).normalized(), r.randf_range(0.3, 0.7), r.randf_range(1.5, 3.0), r.randf_range(5.0, 12.0), r.randf_range(0.7, 1.2), 0.0, 0.06, schluss - 0.03, schluss + r.randf_range(0.10, 0.2), r.randf())
	_fuellen(_strahlen, p)

## Sonnenbalken, die schräg von rechts hinten über die neue Krone auf Mauer und Feld fallen
func _balken_setzen(r: RandomNumberGenerator, menge: float) -> void:
	var p := PackedFloat32Array()
	var her := Himmel.ZUR_SONNE.normalized()
	var an: float = _plan.marken.licht
	var zahl := maxi(roundi(15 * menge), 7)
	for i in zahl:
		var ziel := Vector3(-62.0 + 124.0 * (i + r.randf_range(0.1, 0.9)) / zahl, r.randf_range(-22.0, -6.0), r.randf_range(-62.0, -12.0))
		var weit := r.randf_range(75.0, 95.0)
		_strahl_dazu(p, ziel + her * weit, -her, r.randf_range(3.5, 9.0), r.randf_range(1.1, 1.4), weit, r.randf_range(0.5, 1.0), 0.0, 0.7, an + r.randf_range(-0.05, 0.5), _plan.marken.ende - r.randf_range(0.75, 1.1), r.randf())
	for i in 4: # ein paar fallen auf den Laufweg selbst
		var ziel := Vector3(-15.0 + i * 9.0 + r.randf_range(-2.0, 2.0), 0.0, r.randf_range(-1.0, 6.0))
		_strahl_dazu(p, ziel + her * 60.0, -her, r.randf_range(1.6, 3.2), 1.2, 61.0, r.randf_range(0.5, 0.8), 0.0, 0.7, an + 0.15 * i, _plan.marken.ende - 1.0, r.randf())
	_fuellen(_balken, p)

func _strahl_dazu(p: PackedFloat32Array, ort: Vector3, weg: Vector3, breit: float, auf: float, lang: float, hell: float, hoch: float, weich: float, an: float, aus: float, saat: float) -> void:
	_stueck(p, ort, Vector3(hell, auf, 0.0), Vector3(hoch, weich, 0.0), Color(weg.x, weg.y, weg.z, breit), Color(an, aus, lang, saat))

func _stueck(p: PackedFloat32Array, o: Vector3, a: Vector3, b: Vector3, farbe: Color, zusatz: Color) -> void:
	p.append_array([a.x, b.x, 0.0, o.x, a.y, b.y, 0.0, o.y, a.z, b.z, 1.0, o.z, farbe.r, farbe.g, farbe.b, farbe.a, zusatz.r, zusatz.g, zusatz.b, zusatz.a])

static func _fuellen(m: MultiMeshInstance3D, p: PackedFloat32Array) -> void:
	m.multimesh.instance_count = p.size() / 20
	m.multimesh.buffer = p

## Wie stark die Fuge glüht: sickert vor dem Ruck, flammt auf, atmet, wird in der Stille noch einmal stärker und ist mit dem Schlussstein aus
func _glimmen(t: float) -> float:
	var m: Dictionary = _plan.marken
	if t >= m.schluss + 0.09:
		return 0.0
	if t < m.ruck: # es sickert schon
		var w := smoothstep(m.ruck - 0.75, m.ruck, t)
		return 0.35 * w * (0.7 + 0.3 * sin(t * 19.0) * _hell)
	var a: float = t - m.ruck
	var g := 0.86 + 0.75 * _hell * exp(-a * 3.2) + 0.09 * sin(t * 2.3) + 0.04 * sin(t * 5.9 + 1.0)
	g += 0.25 * smoothstep(m.stille, m.schluss, t)
	return g * smoothstep(m.ruck - 0.02, m.ruck + 0.06, t) * (1.0 - smoothstep(m.schluss, m.schluss + 0.09, t))

func bau_stellen(t: float) -> void:
	var m: Dictionary = _plan.marken
	var hub := Plan.hub(t)
	var g := _glimmen(t)
	var spritzt: bool = t < m.schluss + 0.35 # die Strahlen des Einschlags laufen noch kurz nach
	_zeigen((g > 0.001 or t >= m.schluss) and spritzt, t > m.licht - 0.1 and t < m.ende)
	_strahl.set_shader_parameter("zeit", t)
	_sonne.set_shader_parameter("zeit", t)
	_sonne.set_shader_parameter("staerke", 0.46 * smoothstep(m.licht - 0.05, m.licht + 0.4, t) * (1.0 - smoothstep(m.ende - 1.1, m.ende - 0.1, t)))
	if not spritzt:
		return
	var offen := maxf(hub - SOHLE, 0.0)
	var sitzt: bool = t >= m.schluss + 0.09
	for i in 3:
		_glut[i].set_shader_parameter("zeit", t)
		_glut[i].set_shader_parameter("bett_y", -hub)
		_glut[i].set_shader_parameter("fuge", offen)
	_glut[0].set_shader_parameter("staerke", g * smoothstep(0.0, 0.3, offen))
	_glut[1].set_shader_parameter("staerke", g * smoothstep(0.0, 0.3, offen))
	# Der Saum leckt über die Wand, solange die Krone sie noch umfasst, danach bleibt nur ein Hauch
	_glut[2].set_shader_parameter("staerke", g * lerpf(1.0, 0.0, smoothstep(0.1, 1.2, offen)))
	_glut[3].set_shader_parameter("zeit", t)
	_glut[3].set_shader_parameter("bett_y", -hub)
	var nische := smoothstep(4.4, 6.0, t) * g
	_glut[3].set_shader_parameter("staerke", nische)
	_strahl.set_shader_parameter("staerke", 1.0 if t >= m.schluss - 0.1 else g)
	_strahl.set_shader_parameter("laenge", 0.75 + 0.9 * _hell * exp(-maxf(t - m.ruck, 0.0) * 2.2) * smoothstep(m.ruck, m.ruck + 0.18, t))
	_strahl.set_shader_parameter("fuge", offen if offen > 0.0 else hub - SOHLE)
	for i in _lampen.size():
		var l := _lampen[i]
		var kraft := 0.0 if sitzt else g * (1.0 - 0.8 * smoothstep(_offen[i] - 0.2, _offen[i] + 0.4, t))
		l.visible = _lampen_an and kraft > 0.01
		l.light_energy = 1.5 * kraft
		l.position.y = _alt + (hub - SOHLE) * (0.5 if hub > SOHLE else 1.0)
	_nischenlampe.visible = _lampen_an and nische > 0.01
	_nischenlampe.light_energy = 1.3 * nische * (1.0 + smoothstep(m.stille, m.schluss, t))

func bau_ende() -> void:
	_zeigen(false, false)
	_strahl.set_shader_parameter("staerke", 0.0)
	_sonne.set_shader_parameter("staerke", 0.0)
