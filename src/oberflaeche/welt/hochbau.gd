extends Node3D
## Der Hochbau als Schauspiel: Die Krone hebt ab, Quader fliegen in Bögen heran und rasten ein, zuletzt der Schlussstein.
## Alles hängt an einer einzigen Uhr (zeit) und am Plan aus hochbau_plan.gd. Darum läuft es bei allen Mitspielern gleich,
## lässt sich überspringen, und die Steine sitzen am Ende genau im Verband der stehenden Mauer.

signal beben(staerke: float, dauer: float) ## für die Ich-Ansicht
signal marke(name: String) ## ruck, aufbau, details, stille, schluss, licht, ende: jeweils einmal
signal fertig

const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")
const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Mauerwerk := preload("res://src/oberflaeche/welt/mauerwerk.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")

const TIEFE := 1.4 ## so tief stecken die Verblendsteine in der Mauer
const STEINE_BIS := [70.0, 124.0, 124.0] ## je Grafikstufe: so weit links und rechts fliegen einzelne Steine
const STAUB_JE_SCHLAG := [3, 7, 10]

var laeuft := false
var zeit := 0.0
var plan := {}
var alt_hoch := 17.0 ## Mauerhöhe vor dem Bau
var schlussstein: Node3D
## Alles, was den Bau begleitet (Staub, Licht, Dorf, Details ...). Jedes Teil darf drei Aufrufe haben, alle freiwillig:
## bau_setzen(plan, alt_hoch, grafik, blitze) einmal zu Beginn, bau_stellen(t) in jedem Bild (reine Funktion der Zeit,
## t darf auch springen), bau_ende() am Schluss und nach dem Überspringen (fertiger Zustand).
var teile: Array = []

var _unten: Node3D
var _krone: Node3D
var _mauerwerk: Node3D
var _teile := Node3D.new() ## hängt an der Mauer (unten), in Metern über dem Mauerfuß
var _steine: MultiMeshInstance3D
var _kerne: MultiMeshInstance3D
var _vorlagen: MultiMeshInstance3D ## die flachen Wandvorlagen des neuen Stockwerks wachsen als Detail hoch
var _staub: MultiMeshInstance3D
var _bett: MeshInstance3D
var _sohle: MeshInstance3D
var _vorhang: Array[MeshInstance3D] = []
var _flug: ShaderMaterial
var _glut: Array[ShaderMaterial] = []
var _wolke: ShaderMaterial
var _wuerfel := BoxMesh.new()
var _grafik := 1
var _wackeln := true
var _blitze := true
var _naechste_marke := 0
var _naechster_schlag := 0
var _marken := []
var _ruhe := Vector3.ZERO ## Ruheplatz des Schlusssteins

func bauen(unten: Node3D, krone: Node3D, mauerwerk: Node3D) -> void:
	_unten = unten
	_krone = krone
	_mauerwerk = mauerwerk
	unten.add_child(_teile)
	_flug = Netzbau.stoff("flugstein")
	_wolke = Netzbau.stoff("bauwolke")
	_steine = _menge(_wuerfel, _flug, true)
	_kerne = _menge(_wuerfel, _flug, true)
	_vorlagen = _menge(_wuerfel, _flug, true)
	_staub = _menge(Modelle.netz("ballen_klein"), _wolke, false)
	# Glühendes Bett auf der alten Mauerkante, glühende Unterseite der Krone, Lichtvorhänge in der Fuge
	for art in 2:
		var g := ShaderMaterial.new()
		g.shader = load("res://assets/shader/glut.gdshader")
		g.set_shader_parameter("rauschen", Netzbau.RAUSCHEN)
		g.set_shader_parameter("art", art)
		_glut.append(g)
	var flaeche := PlaneMesh.new()
	flaeche.size = Vector2(248.0, 11.6)
	_bett = Netzbau.aufstellen(flaeche, _glut[0], _teile, false)
	_sohle = Netzbau.aufstellen(flaeche, _glut[0], krone, false)
	_sohle.position = Vector3(0.0, -1.42, 6.0)
	for z: float in [0.25, 11.75]:
		_vorhang.append(Netzbau.aufstellen(Netzbau.bahn(248.0, 1.0, Vector3.RIGHT, Vector3.UP, 1, 1), _glut[1], _teile, false))
		_vorhang[-1].position.z = z
	_zeigen(false)

func einstellen(grafik: int, wackeln: bool, blitze: bool) -> void:
	_grafik = grafik
	_wackeln = wackeln
	_blitze = blitze
	_flug.set_shader_parameter("glimmen", 1.0 if blitze else 0.0)

func _menge(netz: Mesh, stoff: Material, schatten: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = netz
	var r := MultiMeshInstance3D.new()
	r.multimesh = mm
	r.material_override = stoff
	r.custom_aabb = AABB(Vector3(-140, -10, -90), Vector3(280, 90, 200))
	if not schatten:
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_teile.add_child(r)
	return r

func _zeigen(an: bool) -> void:
	for k: Node3D in [_steine, _kerne, _vorlagen, _staub, _bett, _sohle, _vorhang[0], _vorhang[1]]:
		k.visible = an

# --- Aufbau einer Szene ---

## Beginnt den Bau des Stockwerks stock. von_hoch ist die Mauerhöhe davor.
func starten(stock: int, von_hoch: float) -> void:
	plan = Plan.plan(stock)
	alt_hoch = von_hoch
	_steine_setzen()
	_kerne_setzen()
	_vorlagen_setzen()
	_staub_setzen()
	_bett.position = Vector3(0.0, alt_hoch + 0.02, 6.0)
	schlussstein = _mauerwerk.schlussstein(stock, alt_hoch)
	_ruhe = Vector3(0.0, alt_hoch + Plan.SCHLUSS_HOEHE[0], 0.0)
	_marken = plan.marken.keys()
	_marken.sort_custom(func(a: String, b: String) -> bool: return plan.marken[a] < plan.marken[b])
	_naechste_marke = 0
	_naechster_schlag = 0
	zeit = 0.0
	laeuft = true
	_zeigen(true)
	for teil: Object in teile:
		if teil.has_method("bau_setzen"):
			teil.bau_setzen(plan, alt_hoch, _grafik, _blitze)
	stellen(0.0)

## Verblendsteine: je Zelle des Verbands ein Quader, genau wie ihn der Mauerstein-Shader malt
func _steine_setzen() -> void:
	var wann := {} ## "j lage": Landezeit des Kernblocks
	for k: Dictionary in plan.kerne:
		wann["%d %d" % [k.j, k.lage]] = k.t
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat
	var bis: float = STEINE_BIS[_grafik]
	var orte: Array[Transform3D] = []
	var farben := PackedColorArray()
	var zusatz := PackedColorArray()
	for seite in 2:
		var n := -1.0 if seite == 0 else 1.0
		for reihe in Plan.REIHEN:
			var wand_reihe := int(alt_hoch) + reihe
			var lage := 0 if reihe + 1.0 <= Plan.LAGEN[0][1] else 1
			for spalte in range(-53, 53):
				var links: float = Mauerwerk._fuge(spalte, wand_reihe) * 2.4
				var rechts: float = Mauerwerk._fuge(spalte + 1, wand_reihe) * 2.4
				var x := (links + rechts) / 2.0
				if absf(x) > bis:
					continue
				if seite == 0 and im_schlussloch(links, rechts, reihe):
					continue
				var j := clampi(floori(x / Plan.BLOCK_BREITE), -Plan.BLOECKE / 2, Plan.BLOECKE / 2 - 1)
				var im_block := x / Plan.BLOCK_BREITE - j
				var t: float = wann["%d %d" % [j, lage]] + 0.16 + (reihe - (0 if lage == 0 else 3)) * 0.11 + im_block * 0.10 + r.randf() * 0.04
				orte.append(Transform3D(Basis.from_scale(Vector3(rechts - links, 1.0, TIEFE)), Vector3(x, wand_reihe + 0.5, 6.0 + n * (6.0 - TIEFE / 2.0))))
				zusatz.append(Color(t, r.randf_range(0.8, 1.2), r.randf(), float(seite)))
				# Start am Boden vor der Mauer, mit Bogen
				farben.append(Color(r.randf_range(-7.0, 7.0), -(wand_reihe - 0.5), n * r.randf_range(7.0, 21.0), r.randf_range(2.5, 6.5)))
	_fuellen(_steine, orte, farben, zusatz)

## Der Schlussstein sitzt auf der Feldseite in der Mitte: dort bleibt ein Loch
static func im_schlussloch(links: float, rechts: float, reihe: int) -> bool:
	return links > -3.0 and rechts < 3.0 and reihe >= 1 and reihe <= 3

func _kerne_setzen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 1
	var orte: Array[Transform3D] = []
	var farben := PackedColorArray()
	var zusatz := PackedColorArray()
	for k: Dictionary in plan.kerne:
		var von: float = Plan.LAGEN[k.lage][0]
		var bis: float = Plan.LAGEN[k.lage][1]
		var x: float = (k.j + 0.5) * Plan.BLOCK_BREITE
		if _grafik == 0 and absf(x) > 96.0:
			continue
		orte.append(Transform3D(Basis.from_scale(Vector3(Plan.BLOCK_BREITE - 0.12, bis - von, 12.0 - 2.0 * TIEFE - 0.3)), Vector3(x, alt_hoch + (von + bis) / 2.0, 6.0)))
		zusatz.append(Color(k.t, k.flug, r.randf(), 2.0))
		# Start am Boden weit vor der Mauer. Nahe Blöcke vom Feld starten auf der Seite ohne Kamera und ziehen knapp an ihr vorbei.
		var dx: float = -plan.spiegel * r.randf_range(2.0, 9.0) if k.nah and k.seite < 0.0 else r.randf_range(-9.0, 9.0)
		farben.append(Color(dx, -(alt_hoch + von - 1.0), k.seite * r.randf_range(40.0, 56.0), r.randf_range(7.0, 12.0)))
	_fuellen(_kerne, orte, farben, zusatz)

## Wandvorlagen alle 12,8 m: wachsen hoch, sobald die Blöcke links und rechts sitzen. Gleiche Maße wie in mauerwerk.gd.
func _vorlagen_setzen() -> void:
	var spaet := {} ## Block j: wann seine obere Lage sitzt
	for k: Dictionary in plan.kerne:
		spaet[k.j] = maxf(spaet.get(k.j, 0.0), k.t)
	var hoch: float = Plan.STOCK_HOEHE + Mauerwerk.KANTE
	var orte: Array[Transform3D] = []
	var farben := PackedColorArray()
	var zusatz := PackedColorArray()
	for i in range(-9, 9):
		var x := i * 12.8 + 6.4
		var j := floori(x / Plan.BLOCK_BREITE)
		var t: float = minf(maxf(spaet.get(j, 0.0), spaet.get(j - 1, 0.0)) + 0.35, plan.marken.schluss - 0.75)
		for seite in 2:
			orte.append(Transform3D(Basis.from_scale(Vector3(1.8, hoch, 0.42)), Vector3(x, alt_hoch + hoch / 2.0, -0.21 if seite == 0 else 12.21)))
			zusatz.append(Color(t, 0.55, 0.5, 4.0))
			farben.append(Color(0.0, 0.0, -1.0 if seite == 0 else 1.0, 0.0))
	_fuellen(_vorlagen, orte, farben, zusatz)

## Staubstöße an jeder Fuge, in die ein Kernblock fährt, und unten, wo die Steine abheben
func _staub_setzen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 2
	var orte: Array[Transform3D] = []
	var farben := PackedColorArray()
	var zusatz := PackedColorArray()
	var zahl: int = STAUB_JE_SCHLAG[_grafik]
	for k: Dictionary in plan.kerne:
		var x: float = (k.j + 0.5) * Plan.BLOCK_BREITE
		if absf(x) > 100.0:
			continue
		var y: float = alt_hoch + Plan.LAGEN[k.lage][0]
		for i in zahl:
			# Stoß aus der Fuge: auf der Seite, von der der Block kam, und gegenüber
			var s: float = k.seite if i % 3 != 2 else -k.seite
			var z := 6.0 + s * 6.2
			orte.append(Transform3D(Basis(), Vector3(x + r.randf_range(-3.2, 3.2), y + r.randf_range(0.0, 0.6), z)))
			zusatz.append(Color(k.t + r.randf() * 0.05, r.randf_range(0.7, 1.2), r.randf_range(0.3, 0.7) * (1.0 if k.nah else 1.5), r.randf()))
			farben.append(Color(r.randf_range(-1.5, 1.5), r.randf_range(-0.2, 1.0), s * r.randf_range(1.5, 4.5), r.randf_range(0.5, 2.5)))
	# Ruck: Staub rieselt aus der aufbrechenden Fuge
	var ruck: float = plan.marken.ruck
	for i in zahl * 14:
		var s := -1.0 if i % 2 == 0 else 1.0
		orte.append(Transform3D(Basis(), Vector3(r.randf_range(-58.0, 58.0), alt_hoch + 0.1, 6.0 + s * 6.25)))
		zusatz.append(Color(ruck + r.randf() * 0.5, r.randf_range(1.2, 2.2), r.randf_range(0.25, 0.6), r.randf()))
		farben.append(Color(r.randf_range(-0.6, 0.6), 0.2, s * r.randf_range(0.6, 2.0), r.randf_range(4.0, 9.0)))
	# Schlussstein: Staub schießt an der Mauer entlang nach beiden Seiten und am Fuß auf
	var schluss: float = plan.marken.schluss
	for i in zahl * 12:
		var s := -1.0 if i % 2 == 0 else 1.0
		orte.append(Transform3D(Basis(), Vector3(s * r.randf_range(3.6, 6.0), alt_hoch + r.randf_range(0.5, 4.5), -0.5)))
		zusatz.append(Color(schluss + r.randf() * 0.06, r.randf_range(0.9, 1.6), r.randf_range(0.5, 1.2), r.randf()))
		farben.append(Color(s * r.randf_range(6.0, 34.0), r.randf_range(-1.0, 2.5), -r.randf_range(0.5, 5.0), r.randf_range(0.0, 3.0)))
	for i in zahl * 10:
		var s := -1.0 if i % 2 == 0 else 1.0
		orte.append(Transform3D(Basis(), Vector3(r.randf_range(-60.0, 60.0), r.randf_range(0.5, 2.0), 6.0 + s * 7.0)))
		zusatz.append(Color(schluss + 0.05 + absf(orte[-1].origin.x) / 140.0, r.randf_range(1.4, 2.2), r.randf_range(0.9, 1.8), r.randf()))
		farben.append(Color(r.randf_range(-2.0, 2.0), r.randf_range(1.0, 4.0), s * r.randf_range(4.0, 12.0), -1.0))
	_fuellen(_staub, orte, farben, zusatz)

func _fuellen(m: MultiMeshInstance3D, orte: Array[Transform3D], farben: PackedColorArray, zusatz: PackedColorArray) -> void:
	var mm := m.multimesh
	mm.instance_count = orte.size()
	for i in orte.size():
		mm.set_instance_transform(i, orte[i])
		mm.set_instance_color(i, farben[i])
		mm.set_instance_custom_data(i, zusatz[i])

# --- Ablauf ---

func _process(delta: float) -> void:
	if not laeuft:
		return
	zeit += delta
	while _naechste_marke < _marken.size() and zeit >= plan.marken[_marken[_naechste_marke]]:
		_naechste_marke += 1
		_marke(_marken[_naechste_marke - 1])
	while _naechster_schlag < plan.schlaege.size() and zeit >= plan.schlaege[_naechster_schlag].t:
		var s: Dictionary = plan.schlaege[_naechster_schlag]
		_naechster_schlag += 1
		if s.gewicht >= 0.7 and s.art == "stein":
			beben.emit(0.35 * clampf(1.0 - absf(s.ort.x) / 60.0, 0.25, 1.0), 0.22)
	stellen(zeit)
	if zeit >= plan.dauer:
		_ende()

func _marke(name: String) -> void:
	match name:
		"ruck": beben.emit(1.1, 0.5)
		"schluss": beben.emit(1.8, 0.9)
	marke.emit(name)

## Springt sofort ans Ende (Überspringen). Die Marken werden nachgeholt, damit nichts fehlt.
func ueberspringen() -> void:
	if not laeuft:
		return
	while _naechste_marke < _marken.size():
		_naechste_marke += 1
		marke.emit(_marken[_naechste_marke - 1])
	_ende()

func _ende() -> void:
	laeuft = false
	zeit = plan.dauer
	stellen(zeit)
	_zeigen(false)
	for teil: Object in teile:
		if teil.has_method("bau_ende"):
			teil.bau_ende()
	fertig.emit()

## Stellt alles auf den Zeitpunkt t. Reine Funktion der Zeit.
func stellen(t: float) -> void:
	var hub := Plan.hub(t)
	var boden := -(alt_hoch + hub)
	_unten.position.y = boden
	var sitzt: bool = t >= plan.marken.schluss + 0.09 # die Krone liegt auf: ab hier zeigt die stehende Mauer alles selbst
	# Die stehende Mauer endet an der alten Kante, bis die Krone aufliegt
	var details := smoothstep(plan.marken.details, plan.marken.schluss - 0.4, t)
	_mauerwerk.kante_setzen(Mauerwerk.KANTE if sitzt else boden + alt_hoch + 0.01, Mauerwerk.KANTE if sitzt else boden + alt_hoch + 0.01 + details * Plan.STOCK_HOEHE)
	for k: Node3D in [_steine, _kerne, _vorlagen, _bett, _sohle, _vorhang[0], _vorhang[1]]:
		k.visible = not sitzt
	_staub.visible = true
	_flug.set_shader_parameter("zeit", t)
	_flug.set_shader_parameter("boden_y", boden)
	_wolke.set_shader_parameter("zeit", t)
	# Licht aus der Fuge: flammt beim Ruck auf, atmet, und erlischt mit dem Schlussstein
	var ruck: float = plan.marken.ruck
	var licht := 0.0
	if t >= ruck and not sitzt:
		licht = 1.0 + (1.6 if _blitze else 0.4) * exp(-(t - ruck) * 3.5) + 0.12 * sin(t * 5.1)
	for g in _glut:
		g.set_shader_parameter("staerke", licht)
	for v in _vorhang:
		v.position.y = alt_hoch
		v.scale.y = maxf(hub - 1.4, 0.01)
	_schlussstein_stellen(t)
	for teil: Object in teile:
		if teil.has_method("bau_stellen"):
			teil.bau_stellen(t)
	# Druckwelle über Wiese und Gras
	var tau: float = t - plan.marken.schluss
	var welle := Vector4(0.0, 0.0, -100.0, 0.0)
	if tau > 0.0 and tau < 2.6:
		welle = Vector4(0.0, 0.0, 64.0 * tau, 1.0 - smoothstep(1.6, 2.6, tau))
	for n: String in ["gras", "boden"]:
		for m in Netzbau.alle(n):
			m.set_shader_parameter("druckwelle", welle)

## Wie hell das ganze Bild zur Zeit t ist (1 = normal): Blitz beim Ruck und beim Schlussstein, danach bricht das Licht durch
func helligkeit(t: float) -> float:
	var m: Dictionary = plan.marken
	var blitz := 1.0 if _blitze else 0.25
	var h := 1.0
	if t >= m.ruck:
		h += 0.22 * blitz * exp(-(t - m.ruck) * 6.0)
	if t >= m.schluss:
		h += 0.6 * blitz * exp(-(t - m.schluss) * 7.0)
	if t >= m.licht:
		h += 0.14 * exp(-(t - m.licht) * 0.9) * smoothstep(0.0, 0.5, t - m.licht)
	return h

## Der Schlussstein steigt hinter der Mauer auf, zieht über die Krone, bleibt vor der Lücke stehen, holt aus und schlägt ein
func _schlussstein_stellen(t: float) -> void:
	var m: Dictionary = plan.marken
	var los: float = 15.5 * plan.s
	var holt_aus: float = m.schluss - 0.2
	schlussstein.visible = t >= los
	var vor := _ruhe + Vector3(0.0, 0.9, -9.0) # hier schwebt er in der Stille
	if t >= m.schluss:
		var tau: float = t - m.schluss
		schlussstein.position = _ruhe + Vector3(0.0, 0.0, (0.2 if _wackeln else 0.0) * exp(-tau * 9.0) * sin(tau * 24.0))
		schlussstein.basis = Basis()
	elif t >= holt_aus:
		var w: float = (t - holt_aus) / (m.schluss - holt_aus)
		schlussstein.position = (vor + Vector3(0.0, 0.25, -2.2)).lerp(_ruhe, w * w * w)
		schlussstein.basis = Basis()
	elif t >= m.stille:
		var w := smoothstep(m.stille, holt_aus, t)
		schlussstein.position = vor + Vector3(0.0, 0.25 * w, -2.2 * w * w)
		schlussstein.basis = Basis.from_euler(Vector3(-0.10 * sin(w * PI), 0.0, 0.0))
	else:
		var u := clampf((t - los) / (m.stille - los), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - u, 2.2) # schießt los und wird oben schwer und langsam
		var a := Vector3(27.0, 3.0, 86.0)
		var b := Vector3(22.0, alt_hoch + 38.0, 60.0)
		var c := Vector3(0.0, alt_hoch + 30.0, -30.0)
		var f := 1.0 - e
		schlussstein.position = a * f * f * f + b * 3.0 * f * f * e + c * 3.0 * f * e * e + vor * e * e * e
		schlussstein.basis = Basis.from_euler(Vector3(2.6, 0.7, 1.9) * f * f * 2.0)
