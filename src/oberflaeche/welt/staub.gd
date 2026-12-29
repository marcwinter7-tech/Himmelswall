extends Node3D
## Staub und Funken: der Hochbau (alles aus dem Plan und der einen Uhr) und die Wolke beim Durchbruch. Vorgebaut, damit nichts ruckelt.
## Beim Hochbau liegt alles in zwei MultiMeshes in Metern über dem Mauerfuß, die Bewegung steckt in bauwolke.gdshader und baufunke.gdshader.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")

const MENGE := [0.34, 1.0, 1.4] ## je Grafikstufe
const SOHLE := 1.42 ## so weit reicht die Krone unter ihren Laufweg
const FELD := -0.35 ## knapp vor der Wand, Feldseite
const DORF := 12.35 ## Dorfseite

var _loch: MultiMeshInstance3D
var _staub: MultiMeshInstance3D
var _funken: MultiMeshInstance3D
var _wolke: ShaderMaterial
var _funke: ShaderMaterial

var _plan := {}
var _alt := 17.0
var _menge := 1.0
var _r := RandomNumberGenerator.new()
var _ps := PackedFloat32Array() ## Puffer der Ballen, 20 Zahlen je Stück
var _pf := PackedFloat32Array() ## Puffer der Funken

func bauen(unten: Node3D) -> void:
	_loch = _wolke_bauen(90, " loch", unten, func(r: RandomNumberGenerator, i: int) -> Vector3: return Vector3(r.randf_range(-6, 6), r.randf_range(0, 7), -1.0 if i % 3 else 13.5), 2.4, 6.0)
	_wolke = Netzbau.stoff("bauwolke")
	_wolke.render_priority = 2 # nach dem Licht aus der Fuge
	_funke = Netzbau.stoff("baufunke")
	_funke.render_priority = 3
	_staub = _schwarm(_wolke, unten)
	_funken = _schwarm(_funke, unten)

func _wolke_bauen(zahl: int, name_: String, eltern: Node3D, wo: Callable, groesse: float, steigen: float, netz := "ballen") -> MultiMeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = zahl
	var orte: Array[Transform3D] = []
	var zusatz := PackedColorArray()
	for i in zahl:
		orte.append(Transform3D(Basis(), wo.call(r, i)))
		zusatz.append(Color(r.randf(), r.randf(), groesse * r.randf_range(0.4, 1.25), r.randf() * 0.5 + (0.5 if orte[-1].origin.z > 6.0 else 0.0)))
	var m := Netzbau.menge(Modelle.netz(netz), orte, eltern, Netzbau.stoff("dunst", {"farbe": Color("#bda98c"), "steigen": steigen, "lauf": 0.0}, name_), false, PackedColorArray(), zusatz)
	m.custom_aabb = AABB(Vector3(-90, -30, -30), Vector3(180, 80, 80))
	m.visible = false
	return m

func _schwarm(stoff: ShaderMaterial, unten: Node3D) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	var r := MultiMeshInstance3D.new()
	r.multimesh = mm
	r.material_override = stoff
	r.custom_aabb = AABB(Vector3(-160, -10, -110), Vector3(320, 100, 240))
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.visible = false
	unten.add_child(r)
	return r

func durchbruch(x: float) -> void:
	_loch.position.x = x
	_loch.visible = true
	var s: ShaderMaterial = _loch.material_override
	var t := create_tween()
	t.tween_method(func(w: float) -> void: s.set_shader_parameter("lauf", w), 0.0, 1.0, 3.2)
	t.tween_callback(_loch.hide)

# --- Hochbau: der Anschluss an hochbau.gd ---

func bau_setzen(plan: Dictionary, alt_hoch: float, grafik: int, blitze: bool) -> void:
	_plan = plan
	_alt = alt_hoch
	_menge = MENGE[grafik]
	_r.seed = plan.saat + 2
	_ps.clear()
	_pf.clear()
	_rieseln()
	for k: Dictionary in plan.kerne:
		_stoss(k)
		_fuss(k)
	_finale()
	_funken_setzen(blitze)
	_fuellen(_staub, _ps)
	_fuellen(_funken, _pf)

func bau_stellen(t: float) -> void:
	var m: Dictionary = _plan.marken
	_staub.visible = t > 0.2 and t < m.ende - 0.05
	_funken.visible = t >= m.aufbau - 0.1 and t < m.ende - 0.05
	_wolke.set_shader_parameter("zeit", t)
	_funke.set_shader_parameter("zeit", t)
	var hub := Plan.hub(t)
	_wolke.set_shader_parameter("fuge_y", -SOHLE - maxf(hub - SOHLE, 0.0) * 0.5)
	_wolke.set_shader_parameter("glut", smoothstep(m.ruck, m.ruck + 0.15, t) * (1.0 - smoothstep(m.schluss, m.schluss + 0.12, t)) * 0.9)
	_wolke.set_shader_parameter("klar", smoothstep(m.licht - 0.1, m.licht + 1.9, t))

func bau_ende() -> void:
	_staub.visible = false
	_funken.visible = false

# --- Was wann wo staubt ---

func _zahl(n: float) -> int:
	return maxi(roundi(n * _menge), 1)

func _z(von: float, bis: float) -> float:
	return _r.randf_range(von, bis)

## Ein Ballen: ab t, dauer Sekunden, an ort, legt weg zurück, sinkt um fall Meter
func _ballen(t: float, dauer: float, ort: Vector3, groesse: float, weg: Vector3, fall: float, deckt: float, waechst := 1.7, traege := 1.0) -> void:
	_stueck(_ps, ort, Vector3(deckt, waechst, 0.0), traege, weg, fall, Color(t, dauer, groesse, _r.randf()))

## Ein Rieselfaden
func _faden(t: float, dauer: float, ort: Vector3, groesse: float, fall: float, deckt: float) -> void:
	_stueck(_ps, ort, Vector3(deckt, 1.0, 1.0), 0.0, Vector3(_z(-0.3, 0.3), 0.0, signf(ort.z - 6.0) * _z(0.0, 0.5)), fall, Color(t, dauer, groesse, _r.randf()))

func _stueck(p: PackedFloat32Array, o: Vector3, a: Vector3, b: float, weg: Vector3, fall: float, zusatz: Color) -> void:
	p.append_array([a.x, b, 0.0, o.x, a.y, 0.0, 0.0, o.y, a.z, 0.0, 1.0, o.z, weg.x, weg.y, weg.z, fall, zusatz.r, zusatz.g, zusatz.b, zusatz.a])

static func _fuellen(m: MultiMeshInstance3D, p: PackedFloat32Array) -> void:
	m.multimesh.instance_count = p.size() / 20
	m.multimesh.buffer = p

## Unterkante der Krone zur Zeit t, in Metern über dem Mauerfuß
func _sohle(t: float) -> float:
	return _alt + Plan.hub(t) - SOHLE

func _seite() -> float:
	return DORF if _r.randf() < 0.5 else FELD

func _rieseln() -> void:
	var m: Dictionary = _plan.marken
	# Auftakt: erst einzelne Fäden, dann immer mehr
	for i in _zahl(170):
		var t: float = 0.3 + (m.ruck - 0.35) * sqrt(_r.randf())
		var ort := Vector3(_z(-1.0, 1.0) * _z(8.0, 62.0), _sohle(0.0) + _z(-0.1, 0.5), _seite())
		_faden(t, _z(0.9, 1.5), ort, _z(1.2, 2.6), _z(4.0, 9.0), _z(0.7, 1.0))
		if i % 3 == 0:
			_ballen(t, _z(0.8, 1.4), ort, _z(0.2, 0.42), Vector3(_z(-0.3, 0.3), 0.0, signf(ort.z - 6.0) * _z(0.2, 0.6)), _z(1.0, 2.5), 0.5)
	# Ruck: die Fuge bricht auf ganzer Länge auf
	for i in _zahl(300):
		var x: float = _plan.blick_x * 0.5 + _z(-64.0, 64.0)
		var ort := Vector3(x, _sohle(0.0) + _z(-0.1, 0.15), _seite())
		var t: float = m.ruck + _r.randf() * 0.12 + absf(x - _plan.blick_x) * 0.003
		if i % 5 < 3:
			_faden(t + _r.randf() * 0.35, _z(0.8, 1.5), ort, _z(1.0, 2.3), _z(5.0, 11.0), _z(0.6, 1.0))
		else:
			_ballen(t, _z(0.8, 1.5), ort, _z(0.25, 0.58), Vector3(_z(-0.5, 0.5), _z(-0.2, 0.2), signf(ort.z - 6.0) * _z(0.6, 1.8)), _z(1.5, 4.0), _z(0.6, 0.9))
	# Die Krone steigt: feine Fäden fallen von ihrer Kante
	for i in _zahl(170):
		var t: float = m.ruck + 0.4 + _r.randf() * 5.2
		var ort := Vector3(_plan.blick_x + _z(-50.0, 50.0), _sohle(t), _seite())
		_faden(t, _z(0.9, 1.6), ort, _z(0.7, 1.5), _z(5.0, 11.0), _z(0.4, 0.75))

## Staubstoß an den Fugen eines Kernblocks, genau wenn er sitzt: schnell heraus, dann langsam sinkend
func _stoss(k: Dictionary) -> void:
	var x: float = (k.j + 0.5) * Plan.BLOCK_BREITE
	if absf(x) > 110.0:
		return
	var von: float = _alt + Plan.LAGEN[k.lage][0]
	var bis: float = _alt + Plan.LAGEN[k.lage][1]
	if not k.nah: # in der Ferne wenige, aber große
		for i in _zahl(5):
			var s: float = k.seite if i % 4 != 3 else -k.seite
			_ballen(k.t + _r.randf() * 0.05, _z(0.8, 1.4), Vector3(x + _z(-3.2, 3.2), von + _z(0.0, 0.8), FELD if s < 0.0 else DORF), _z(0.6, 1.1), Vector3(_z(-1.0, 1.0), _z(0.0, 0.8), s * _z(1.5, 3.5)), _z(1.0, 3.0), 0.7)
		return
	var fein := 0.72 if k.t < 12.0 * Plan.S else 1.0 # in der Großaufnahme kleiner, damit man den Stein sieht
	for i in _zahl(26):
		var s: float = k.seite if i % 4 != 3 else -k.seite
		var kraft := fein * (1.0 if s == k.seite else 0.6)
		# auf den Fugen: unten entlang, manche an den beiden Seiten
		var ort := Vector3(x + _z(-3.2, 3.2), von + _z(-0.1, 0.25), FELD if s < 0.0 else DORF)
		if i % 3 == 2:
			ort = Vector3(x + (3.2 if _r.randf() < 0.5 else -3.2), _z(von, bis), ort.z)
		var weg := Vector3(signf(ort.x - x) * _z(0.2, 1.8), _z(-0.5, 0.7), s * _z(1.2, 3.8)) * kraft
		_ballen(k.t + _r.randf() * 0.04, _z(0.65, 1.2), ort, _z(0.28, 0.72) * kraft, weg, _z(0.8, 2.4), _z(0.7, 0.95))
	# Die Verblendsteine davor prasseln kurz danach ein
	for i in _zahl(5):
		var ort := Vector3(x + _z(-3.0, 3.0), _z(von, bis), FELD if i % 2 else DORF)
		_ballen(k.t + _z(0.2, 0.52), _z(0.45, 0.8), ort, _z(0.18, 0.34), Vector3(_z(-0.5, 0.5), _z(-0.2, 0.4), signf(ort.z - 6.0) * _z(0.4, 1.0)), _z(0.4, 1.2), 0.8)
	for i in _zahl(4): # und aus der Fuge rieselt es nach
		_faden(k.t + _r.randf() * 0.4, _z(0.9, 1.4), Vector3(x + _z(-3.2, 3.2), von, FELD if k.seite < 0.0 else DORF), _z(0.8, 1.6), _z(4.0, 9.0), _z(0.4, 0.7))

## Wo die Steine abheben, wälzt sich eine große, träge Wolke: am Mauerfuß und weit draußen, wo die Kernblöcke liegen
func _fuss(k: Dictionary) -> void:
	var x: float = (k.j + 0.5) * Plan.BLOCK_BREITE
	if absf(x) > 90.0:
		return
	for i in _zahl(4.0 if k.nah else 2.0):
		var s := -1.0 if i % 2 == 0 else 1.0
		var g := _z(1.5, 2.7)
		_ballen(k.t - _z(0.7, 1.3), _z(2.4, 3.6), Vector3(x + _z(-5.0, 5.0), g * 0.35, 6.0 + s * _z(8.5, 17.0)), g, Vector3(_z(-2.0, 2.0), _z(0.2, 1.2), s * _z(0.5, 3.0)), 0.0, _z(0.6, 0.85), 1.8, 0.6)
	for i in _zahl(3.0):
		var g := _z(2.0, 3.4)
		var weg := Vector2.from_angle(_r.randf() * TAU) * _z(2.0, 6.0)
		_ballen(k.t - k.flug + _r.randf() * 0.15, _z(1.8, 2.8), Vector3(x + _z(-3.0, 3.0), g * 0.4, 6.0 + k.seite * _z(45.0, 51.0)), g, Vector3(weg.x, _z(0.3, 1.5), weg.y), 0.0, _z(0.6, 0.85), 1.7, 0.7)

func _finale() -> void:
	var t: float = _plan.marken.schluss
	var unten: float = _alt + Plan.SCHLUSS_HOEHE[0]
	var oben: float = _alt + Plan.SCHLUSS_HOEHE[1]
	var halb := 3.0
	# Zwei Strahlen, die flach an der Mauer davonschießen
	for i in _zahl(150):
		var s := -1.0 if i % 2 == 0 else 1.0
		var w := pow(_r.randf(), 0.8)
		_ballen(t + _r.randf() * 0.10, _z(0.9, 1.5) + w * 0.5, Vector3(s * (halb + _z(0.0, 0.6)), _z(unten, oben), FELD - 0.15), _z(0.35, 0.7) + w * 0.6,
			Vector3(s * lerpf(3.0, 46.0, w), _z(-1.2, 1.6) + w * _z(-0.5, 2.0), -_z(0.1, 1.0) - w * 1.6), _z(0.5, 2.5), _z(0.55, 0.9), 2.0)
	# Kranz um den Stein
	for i in _zahl(54):
		var a := _r.randf() * TAU
		var r := Vector2(cos(a), sin(a))
		var kante := r / maxf(absf(r.x) / halb, absf(r.y) / ((oben - unten) / 2.0)) # Punkt auf dem Rand des Steins
		_ballen(t + _r.randf() * 0.04, _z(0.6, 1.1), Vector3(kante.x, (unten + oben) / 2.0 + kante.y, FELD - 0.1), _z(0.3, 0.6), Vector3(r.x * _z(1.5, 4.5), r.y * _z(1.0, 3.5), -_z(1.0, 3.0)), _z(0.6, 1.6), _z(0.6, 0.9))
	# Die Krone setzt auf: aus der ganzen Fuge pufft es
	for i in _zahl(150):
		var x := _z(-95.0, 95.0)
		var ort := Vector3(x, _alt + Plan.STOCK_HOEHE - SOHLE + _z(-0.2, 0.1), _seite())
		if absf(x) < 5.5 and ort.z < 0.0: # der Schlussstein bleibt frei
			continue
		_ballen(t + 0.09 + absf(x) / 320.0 + _r.randf() * 0.03, _z(0.7, 1.3), ort, _z(0.3, 0.7), Vector3(_z(-0.8, 0.8), _z(-0.3, 0.5), signf(ort.z - 6.0) * _z(1.0, 3.2)), _z(1.0, 3.0), _z(0.5, 0.8))
	for i in _zahl(60):
		_faden(t + 0.1 + _r.randf() * 0.7, _z(0.9, 1.5), Vector3(_z(-60.0, 60.0), _alt + Plan.STOCK_HOEHE - SOHLE, _seite()), _z(1.0, 2.0), _z(5.0, 11.0), _z(0.4, 0.7))
	# Der Mauerfuß: eine große, träge Wolke wälzt sich hinaus
	for i in _zahl(96):
		var s := -1.0 if i % 3 != 0 else 1.0
		var x := _z(-80.0, 80.0)
		var g := _z(2.4, 5.0)
		_ballen(t + 0.05 + absf(x) / 170.0, _z(2.2, 3.4), Vector3(x, g * 0.4, 6.0 + s * _z(8.0, 11.0)), g, Vector3(_z(-3.0, 3.0), _z(0.5, 3.0), s * _z(5.0, 17.0)), 0.0, _z(0.7, 0.95), 1.7, 0.8)
	# und mit der Druckwelle ein Saum weit über die Wiese
	for i in _zahl(80):
		var a := _z(-1.25, 1.25)
		var weit := _z(52.0, 82.0)
		var g := _z(1.8, 3.6)
		_ballen(t + 0.05, _z(1.9, 2.9), Vector3(sin(a) * 9.0, g * 0.4, -6.0), g, Vector3(sin(a) * weit * 1.5, _z(0.0, 1.5), -cos(a) * weit), 0.0, _z(0.35, 0.6), 1.8, 0.55)

# --- Funken ---

func _funken_setzen(blitze: bool) -> void:
	var hell := 1.0 if blitze else 0.45
	var zahl := 1.0 if blitze else 0.4
	var schlag := {} ## Zeiten der hörbaren Einschläge
	for s: Dictionary in _plan.schlaege:
		if s.gewicht >= 0.75:
			schlag[snappedf(s.t, 0.01)] = s.gewicht
	for k: Dictionary in _plan.kerne:
		var x: float = (k.j + 0.5) * Plan.BLOCK_BREITE
		if absf(x) > 90.0:
			continue
		var schwer: float = schlag.get(snappedf(k.t, 0.01), 0.55) if k.nah else 0.3
		var von: float = _alt + Plan.LAGEN[k.lage][0]
		for i in _zahl(70.0 * schwer * schwer * zahl):
			var s: float = k.seite if i % 5 != 4 else -k.seite
			var ort := Vector3(x + _z(-3.2, 3.2), von + _z(0.0, 0.2), 6.0 + s * 6.15)
			if i % 3 == 0: # auch an den Stoßfugen
				ort = Vector3(x + (3.2 if i % 2 else -3.2), von + _z(0.0, 2.2), ort.z)
			_funke_dazu(k.t + _r.randf() * 0.03, _z(0.35, 0.8), ort, _z(0.035, 0.075), Vector3(_z(-5.0, 5.0), _z(0.5, 7.0), s * _z(3.0, 11.0)) * lerpf(0.7, 1.15, schwer), 13.0, hell)
	# Schlussstein: eine große Garbe rundum und an der Mauer entlang
	var t: float = _plan.marken.schluss
	var mitte: float = _alt + (Plan.SCHLUSS_HOEHE[0] + Plan.SCHLUSS_HOEHE[1]) / 2.0
	for i in _zahl(230 * zahl):
		var a := _r.randf() * TAU
		var r := Vector2(cos(a), sin(a))
		var kante := r / maxf(absf(r.x) / 3.0, absf(r.y) / 2.25)
		var v := _z(5.0, 24.0)
		_funke_dazu(t + _r.randf() * 0.05, _z(0.5, 1.3), Vector3(kante.x, mitte + kante.y, -0.4), _z(0.035, 0.085), Vector3(r.x * v * 1.3, r.y * v * 0.7 + 3.0, -_z(1.0, 10.0)), 12.0, hell)
	# Belohnung: Goldstaub schwebt über der neuen Krone im Licht
	t = _plan.marken.licht
	for i in _zahl(110):
		var ort := Vector3(_z(-16.0, 16.0), _alt + Plan.STOCK_HOEHE + _z(0.5, 9.0), _z(-14.0, 7.0))
		_stueck(_pf, ort, Vector3(0.8 * hell + 0.2, 0.0, 1.0), 0.0, Vector3(_z(-0.5, 0.2), _z(0.1, 0.5), _z(-0.4, 0.1)), 0.0, Color(t + _z(0.0, 0.8), _z(1.2, 1.9), _z(0.018, 0.045), _r.randf()))

func _funke_dazu(t: float, dauer: float, ort: Vector3, dick: float, tempo: Vector3, fall: float, hell: float) -> void:
	_stueck(_pf, ort, Vector3(hell, 0.075, 0.0), 0.0, tempo, fall, Color(t, dauer, dick, _r.randf()))
