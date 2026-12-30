extends Node3D
## Der Hochbau als Schauspiel: Die Krone hebt ab, Quader fliegen in Bögen heran und rasten ein, zuletzt der Schlussstein.
## Alles hängt an einer einzigen Uhr (zeit) und am Plan aus hochbau_plan.gd. Darum läuft es bei allen Mitspielern gleich,
## lässt sich überspringen, und die Steine sitzen am Ende genau im Verband der stehenden Mauer.

signal beben(staerke: float, dauer: float) ## für die Ich-Ansicht
signal marke(name: String) ## ruck, aufbau, details, stille, schluss, licht, titel, ende: jeweils einmal
signal fertig

const HINKT := 0.25 ## Sekunden, die der Film der Partie höchstens nachlaufen darf
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")
const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Mauerwerk := preload("res://src/oberflaeche/welt/mauerwerk.gd")
const Kamerafahrt := preload("res://src/oberflaeche/welt/kamerafahrt.gd")

const TIEFE := 1.4 ## so tief stecken die Verblendsteine in der Mauer
## Je Grafikstufe: bis zu diesem Abstand von der Mitte fliegt jeder Verblendstein einzeln. Weiter außen fährt je Block und Lage
## eine ganze Platte ein. Sie ist genauso bemalt (nach dem Ruheplatz), darum fehlt am Rand nichts und nichts springt auf.
const EINZELN_BIS := [44.8, 124.0, 124.0]
const SPLITTER_JE_BLOCK := [0, 5, 8] ## Brocken, die beim Einschlag eines nahen Kernblocks abplatzen
const SPLITTER_FERN := [0, 0, 3]
const SPLITTER_SCHLUSS := [8, 18, 30]
const HOECHSTENS := 2000 ## so viele Quader sind von Anfang an reserviert, damit beim Start des Films nichts angelegt wird
const KAMERA_TAKT := 0.1
const WELLE_TEMPO := 64.0 ## Meter je Sekunde, so schnell läuft die Druckwelle des Schlusssteins (auch über die Wiese)
const UEBERGABE := 2.05 ## so lange nach dem Schlussstein zeigen noch die Flugsteine das neue Stockwerk (die Druckwelle läuft durch sie), dann die stehende Mauer
const LOCH := 2.1 ## halbe Breite des Lochs im Verband, das der Schlussstein füllt (Reihen 1 bis 3 über der alten Kante)

var laeuft := false
var zeit := 0.0
var mindestens := Callable() ## so weit ist die Bauphase der Partie (Sekunden). Stockt das Bild, springt der Film hinterher.
var plan := {}
var alt_hoch := 17.0 ## Mauerhöhe vor dem Bau
var schlussstein: Node3D
var quader := 0 ## so viele Quader hat der laufende Bau (zum Nachzählen)
## Alles, was den Bau begleitet (Staub, Licht, Dorf, Details ...). Jedes Teil darf drei Aufrufe haben, alle freiwillig:
## bau_setzen(plan, alt_hoch, grafik, blitze) einmal zu Beginn, bau_stellen(t) in jedem Bild (reine Funktion der Zeit,
## t darf auch springen), bau_ende() am Schluss und nach dem Überspringen (fertiger Zustand).
var teile: Array = []

var _unten: Node3D
var _krone: Node3D
var _mauerwerk: Node3D
var _teile := Node3D.new() ## hängt an der Mauer (unten), in Metern über dem Mauerfuß
var _steine: MultiMeshInstance3D ## alle fliegenden Quader in einem Zeichenaufruf: erst die Splitter, dann Kerne, Vorlagen, Verblendsteine
var _flug: ShaderMaterial
var _wuerfel := BoxMesh.new()
var _puffer := PackedFloat32Array()
var _zahl := 0
var _splitter := 0
var _offen := [] ## [Seite, Reihe]: Verblendsteine, die noch gesetzt werden. Das geschieht im Auftakt, je Bild eine Reihe, damit der Start nicht ruckt.
var _kamera := PackedVector3Array() ## wo die Filmkamera alle KAMERA_TAKT Sekunden steht: kein Stein fliegt durch sie hindurch
var _wann := PackedFloat32Array() ## (j + BLOECKE / 2) * 2 + lage: Landezeit des Kernblocks
var konflikte := 0 ## Quader, die trotz allem zu nah an der Kamera vorbeikommen (zum Prüfen, soll 0 sein)
var _warm := 3 ## so viele Bilder lang wird nach dem Laden ein unsichtbarer Quader gezeichnet: dann ist der Shader fertig übersetzt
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
	_flug.set_shader_parameter("zeit", -1000.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _wuerfel
	mm.instance_count = HOECHSTENS
	mm.visible_instance_count = 1
	_puffer.resize(HOECHSTENS * 20)
	_steine = MultiMeshInstance3D.new()
	_steine.multimesh = mm
	_steine.material_override = _flug
	_steine.custom_aabb = AABB(Vector3(-240, -10, -200), Vector3(480, 140, 420))
	_teile.add_child(_steine)

func einstellen(grafik: int, wackeln: bool, blitze: bool) -> void:
	_grafik = grafik
	_wackeln = wackeln
	_blitze = blitze
	_flug.set_shader_parameter("glimmen", 1.0 if blitze else 0.0)

# --- Aufbau einer Szene ---

## Beginnt den Bau des Stockwerks stock. von_hoch ist die Mauerhöhe davor.
func starten(stock: int, von_hoch: float) -> void:
	plan = Plan.plan(stock)
	alt_hoch = von_hoch
	_zahl = 0
	_splitter_setzen()
	_splitter = _zahl
	_kamera = Kamerafahrt.hochbau_orte(plan, alt_hoch, KAMERA_TAKT)
	konflikte = 0
	_kerne_setzen()
	_vorlagen_setzen()
	_offen.clear()
	for seite in 2:
		for reihe in Plan.REIHEN:
			_offen.append([seite, reihe])
		_offen.append([seite, -1])
	_offen.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1]) # von unten nach oben: unten landet zuerst
	quader = _zahl
	_steine.multimesh.buffer = _puffer
	_flug.set_shader_parameter("ruhe", plan.marken.schluss + UEBERGABE)
	_flug.set_shader_parameter("wucht", plan.flug.wucht)
	_flug.set_shader_parameter("dreh", plan.flug.dreh)
	schlussstein = _mauerwerk.schlussstein(stock, alt_hoch)
	_ruhe = Vector3(0.0, alt_hoch + Plan.SCHLUSS_HOEHE[0], 0.0)
	_marken = plan.marken.keys()
	_marken.sort_custom(func(a: String, b: String) -> bool: return plan.marken[a] < plan.marken[b])
	_naechste_marke = 0
	_naechster_schlag = 0
	_warm = 0
	zeit = 0.0
	laeuft = true
	for teil: Object in teile:
		if teil.has_method("bau_setzen"):
			teil.bau_setzen(plan, alt_hoch, _grafik, _blitze)
	stellen(0.0)

## Ein Quader: Maße, Ruheplatz (Mitte), COLOR und INSTANCE_CUSTOM für den Flugstein-Shader
func _dazu(mass: Vector3, ort: Vector3, farbe: Color, zusatz: Color) -> void:
	if _zahl >= HOECHSTENS:
		return
	var i := _zahl * 20
	_zahl += 1
	_puffer[i] = mass.x
	_puffer[i + 3] = ort.x
	_puffer[i + 5] = mass.y
	_puffer[i + 7] = ort.y
	_puffer[i + 10] = mass.z
	_puffer[i + 11] = ort.z
	_puffer[i + 12] = farbe.r
	_puffer[i + 13] = farbe.g
	_puffer[i + 14] = farbe.b
	_puffer[i + 15] = farbe.a
	_puffer[i + 16] = zusatz.r
	_puffer[i + 17] = zusatz.g
	_puffer[i + 18] = zusatz.b
	_puffer[i + 19] = zusatz.a

## Setzt die nächste Reihe Verblendsteine (oder alle auf einmal). Vor dem Ruck ist alles gesetzt.
func _weiter_setzen(alle := false) -> void:
	if _offen.is_empty():
		return
	while not _offen.is_empty():
		var o: Array = _offen.pop_front()
		if o[1] < 0:
			_platten_setzen(o[0])
		else:
			_steine_setzen(o[0], o[1])
		if not alle:
			break
	quader = _zahl
	_steine.multimesh.buffer = _puffer

## Wo die Mitte eines Quaders zur Zeit t ist, in Metern über dem Mauerfuß. Gleiche Bahn wie im Flugstein-Shader.
static func flugort(ruhe: Vector3, start: Vector3, bogen: float, t0: float, dauer: float, kern: bool, t: float) -> Vector3:
	var u := (t - t0) / dauer + 1.0
	if u >= 1.0:
		return ruhe
	var warte := Vector3(0.0, 0.5 if kern else 0.0, signf(start.z) * (11.6 if kern else 2.4))
	if u >= 0.8:
		var w := (u - 0.8) / 0.2
		return ruhe + warte * (1.0 - w * w * w)
	var e := 1.0 - pow(1.0 - maxf(u, 0.0) / 0.8, 1.6)
	return ruhe + start.lerp(warte, e) + Vector3(0.0, bogen * 4.0 * e * (1.0 - e), 0.0)

## Kommt der Quader auf seinem Flug der Kamera nie näher als abstand?
func _frei(ruhe: Vector3, start: Vector3, bogen: float, t0: float, dauer: float, kern: bool, abstand: float) -> bool:
	var schritt := 0.07 if kern else 0.1
	var u := 0.04
	while u < 1.0:
		var t := t0 + (u - 1.0) * dauer
		var k: Vector3 = _kamera[clampi(roundi(t / KAMERA_TAKT), 0, _kamera.size() - 1)]
		if k.distance_squared_to(flugort(ruhe, start, bogen, t0, dauer, kern, t)) < abstand * abstand:
			return false
		u += schritt
	return true

## Verblendsteine einer Reihe: je Zelle des Verbands ein Quader, genau wie ihn der Mauerstein-Shader malt.
func _steine_setzen(seite: int, reihe: int) -> void:
	var m: Dictionary = plan.marken
	var halb: int = Plan.BLOECKE / 2
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 100 + seite * 10 + reihe
	var bis: float = EINZELN_BIS[_grafik]
	var bogen: float = plan.flug.bogen
	var weite: float = plan.flug.weite
	var zug: float = plan.flug.zug * 9.0
	var n := -1.0 if seite == 0 else 1.0
	var z := 6.0 + n * (6.0 - TIEFE / 2.0)
	var wand_reihe := int(alt_hoch) + reihe
	var lage := 0 if reihe + 1.0 <= Plan.LAGEN[0][1] else 1
	var stufe: float = (reihe - (0 if lage == 0 else 3)) * 0.11
	# Nur wo die Kamera in der Nähe ist, muss die Flugbahn geprüft werden
	var k_von := 1e9
	var k_bis := -1e9
	for k in _kamera:
		if k.y < 1e5 and signf(k.z - 6.0) == n:
			k_von = minf(k_von, k.x)
			k_bis = maxf(k_bis, k.x)
	for spalte in range(-53, 53):
		var links: float = Mauerwerk._fuge(spalte, wand_reihe) * 2.4
		var rechts: float = Mauerwerk._fuge(spalte + 1, wand_reihe) * 2.4
		var x := (links + rechts) / 2.0
		var j := clampi(floori(x / Plan.BLOCK_BREITE), -halb, halb - 1)
		if absf(j + 0.5) * Plan.BLOCK_BREITE > bis:
			continue # dort fährt eine Platte ein
		var im_block := x / Plan.BLOCK_BREITE - j
		if seite == 0 and reihe >= 1 and reihe <= 3 and rechts > -LOCH and links < LOCH:
			# Das Loch für den Schlussstein: Steine am Rand werden gekappt, die Bemalung bleibt, wo sie ist
			if links < -LOCH:
				rechts = -LOCH
			elif rechts > LOCH:
				links = LOCH
			else:
				continue
			x = (links + rechts) / 2.0
		var kt: float = _wann[(j + halb) * 2 + lage]
		# gegen Ende prasseln die Steine dichter nach, damit vor dem Schlussstein wirklich Stille ist
		var enge := lerpf(1.0, 0.42, smoothstep(m.details, m.stille, kt))
		var t: float = kt + (0.16 + stufe + im_block * 0.10 + r.randf() * 0.04) * enge
		var dauer := r.randf_range(0.8, 1.2)
		var ruhe := Vector3(x, wand_reihe + 0.5, z)
		# Start am Boden vor der Mauer, mit Bogen
		var start := Vector3(r.randf_range(-7.0, 7.0) + zug, -(wand_reihe - 0.5), n * r.randf_range(7.0, 21.0) * weite)
		var hoch := r.randf_range(2.5, 6.5) * bogen
		if x > k_von - 30.0 and x < k_bis + 30.0:
			var versuch := 0
			while not _frei(ruhe, start, hoch, t, dauer, false, 2.6):
				versuch += 1
				if versuch > 8:
					konflikte += 1
					break
				# neue Bahn, mit jedem Versuch ein höherer Bogen: dann kommt der Stein von oben
				start = Vector3(r.randf_range(-9.0, 9.0) + zug, start.y, n * r.randf_range(7.0, 21.0) * weite)
				hoch = r.randf_range(2.5, 7.5) * bogen + versuch * 1.6
		_dazu(Vector3(rechts - links, 1.0, TIEFE), ruhe, Color(start.x, start.y, start.z, hoch), Color(t, dauer, r.randf(), float(seite)))

## Platten weit außen: je Block und Lage eine, sie fährt gleich nach ihrem Kernblock ein
func _platten_setzen(seite: int) -> void:
	var halb: int = Plan.BLOECKE / 2
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 200 + seite
	var bis: float = EINZELN_BIS[_grafik]
	var n := -1.0 if seite == 0 else 1.0
	var z := 6.0 + n * (6.0 - TIEFE / 2.0)
	for j in range(-halb, halb):
		var mitte := (j + 0.5) * Plan.BLOCK_BREITE
		if absf(mitte) <= bis:
			continue
		# die erste Platte neben den einzelnen Steinen reicht ein Stück unter sie, sonst bliebe an der Grenze ein Spalt
		var innen := 1.7 if absf(mitte) - Plan.BLOCK_BREITE <= bis else 0.0
		var x := mitte - signf(mitte) * innen / 2.0
		for lage in 2:
			var von: float = Plan.LAGEN[lage][0]
			var hoch: float = Plan.LAGEN[lage][1] - von
			var y := int(alt_hoch) + von + hoch / 2.0
			_dazu(Vector3(Plan.BLOCK_BREITE + innen, hoch, TIEFE), Vector3(x, y, z),
				Color(r.randf_range(-5.0, 5.0) + plan.flug.zug * 9.0, -(y - 1.0), n * r.randf_range(12.0, 24.0) * plan.flug.weite, r.randf_range(4.0, 7.0) * plan.flug.bogen),
				Color(_wann[(j + halb) * 2 + lage] + 0.2 + r.randf() * 0.1, 1.3, r.randf(), float(seite)))

func _kerne_setzen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 1
	var bogen: float = plan.flug.bogen
	var weite: float = plan.flug.weite
	var zug: float = plan.flug.zug * 16.0
	var halb: int = Plan.BLOECKE / 2
	_wann.resize(Plan.BLOECKE * 2)
	for k: Dictionary in plan.kerne:
		_wann[(k.j + halb) * 2 + k.lage] = k.t
		var von: float = Plan.LAGEN[k.lage][0]
		var bis: float = Plan.LAGEN[k.lage][1]
		var ruhe := Vector3((k.j + 0.5) * Plan.BLOCK_BREITE, alt_hoch + (von + bis) / 2.0, 6.0)
		var saat := r.randf()
		var start := Vector3.ZERO
		var hoch := 0.0
		# Start am Boden weit vor der Mauer. Nahe Blöcke ziehen knapp an der Kamera vorbei, aber nie durch sie hindurch.
		for versuch in 28:
			if versuch == 14: # steht die Kamera dort, wo der Block vor der Lücke wartet, kommt er von der anderen Seite
				k.seite = -k.seite
				for sch: Dictionary in plan.schlaege:
					if sch.art == "stein" and (is_equal_approx(sch.t, k.t) or is_equal_approx(sch.t, k.t + 0.5 * plan.s)):
						sch.ort.z = 0.0 if k.seite < 0.0 else 12.0
			# die ersten Versuche starten auf der Seite ohne Kamera, danach überall
			var dx: float = -plan.spiegel * r.randf_range(2.0, 9.0) if k.nah and versuch < 4 else r.randf_range(-11.0, 11.0) + zug
			start = Vector3(dx, -(alt_hoch + von - 1.0), k.seite * r.randf_range(40.0, 56.0) * weite)
			hoch = r.randf_range(7.0, 12.0) * bogen * (1.0 + 0.12 * maxi(versuch % 14 - 6, 0))
			if _frei(ruhe, start, hoch, k.t, k.flug, true, 9.5):
				break
			if versuch == 27:
				konflikte += 1
		_dazu(Vector3(Plan.BLOCK_BREITE - 0.12, bis - von, 12.0 - 2.0 * TIEFE - 0.3), ruhe, Color(start.x, start.y, start.z, hoch), Color(k.t, k.flug, saat, 2.0))

## Wandvorlagen alle 12,8 m: wachsen hoch, sobald die Blöcke links und rechts sitzen. Gleiche Maße und Plätze wie in mauerwerk.gd.
func _vorlagen_setzen() -> void:
	var spaet := {} ## Block j: wann seine obere Lage sitzt
	for k: Dictionary in plan.kerne:
		spaet[k.j] = maxf(spaet.get(k.j, 0.0), k.t)
	var hoch: float = Plan.STOCK_HOEHE + Mauerwerk.KANTE
	for i in range(-8, 9):
		var x := i * 12.8 + 6.4
		var j := floori(x / Plan.BLOCK_BREITE)
		var t: float = minf(maxf(spaet.get(j, 0.0), spaet.get(j - 1, 0.0)) + 0.35, plan.marken.schluss - 0.75)
		for seite in 2:
			_dazu(Vector3(1.8, hoch, 0.42), Vector3(x, alt_hoch + hoch / 2.0, -0.21 if seite == 0 else 12.21),
				Color(0.0, 0.0, -1.0 if seite == 0 else 1.0, 0.0), Color(t, 0.55, 0.5, 4.0))

## Splitter: Wo ein naher Kernblock einfährt, platzen Brocken von den Kanten ab und fallen. Beim Schlussstein ein ganzer Schwall.
func _splitter_setzen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 3
	for k: Dictionary in plan.kerne:
		var zahl: int = SPLITTER_JE_BLOCK[_grafik] if k.nah else SPLITTER_FERN[_grafik]
		var x: float = (k.j + 0.5) * Plan.BLOCK_BREITE
		if not k.nah and absf(x) > 80.0:
			continue
		for i in zahl:
			var oben := i % 2 == 0
			var y: float = alt_hoch + Plan.LAGEN[k.lage][1 if oben else 0]
			var g := r.randf_range(0.22, 0.6)
			_dazu(Vector3(g, g * r.randf_range(0.5, 0.9), g * r.randf_range(0.6, 1.0)), Vector3(x + r.randf_range(-3.1, 3.1), y, 6.0 + k.seite * 6.3),
				Color(r.randf_range(-3.0, 3.0), r.randf_range(1.5, 6.0), k.seite * r.randf_range(2.0, 7.5), r.randf_range(15.0, 22.0)),
				Color(k.t + r.randf() * 0.04, r.randf_range(1.0, 1.7), r.randf(), 5.0))
	for i in SPLITTER_SCHLUSS[_grafik]:
		var g := r.randf_range(0.3, 0.85)
		var w := r.randf() * TAU
		_dazu(Vector3(g, g * r.randf_range(0.5, 0.9), g * r.randf_range(0.6, 1.0)),
			Vector3(cos(w) * 2.7, alt_hoch + Plan.SCHLUSS_HOEHE[0] + 2.25 + sin(w) * 2.3, -0.5),
			Color(cos(w) * r.randf_range(3.0, 11.0), sin(w) * r.randf_range(2.0, 7.0) + 3.0, -r.randf_range(3.0, 12.0), r.randf_range(15.0, 22.0)),
			Color(plan.marken.schluss + r.randf() * 0.03, r.randf_range(1.2, 2.0), r.randf(), 5.0))

# --- Ablauf ---

func _process(delta: float) -> void:
	if _warm > 0: # nach dem Laden kurz mitzeichnen, dann ist beim ersten Hochbau alles übersetzt
		_warm -= 1
		_steine.visible = _warm > 0
	if not laeuft:
		return
	_weiter_setzen()
	zeit += delta
	if mindestens.is_valid():
		var soll: float = mindestens.call()
		if soll - zeit > HINKT:
			zeit = soll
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
		"schluss": beben.emit(1.8 * plan.flug.wucht, 0.9)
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
	_abschliessen()
	fertig.emit()

## Bricht den Bau ohne Meldung ab und räumt auf: wenn die Welt mitten im Film verschwindet (Partie verlassen, Verbindung weg).
## Die Stoffe der Welt werden geteilt und überleben sie, darum müssen ihre Werte zurück in den Ruhezustand.
func abbrechen() -> void:
	if laeuft:
		_abschliessen()

func _abschliessen() -> void:
	laeuft = false
	zeit = plan.dauer
	stellen(zeit)
	_steine.visible = false
	for teil: Object in teile:
		if is_instance_valid(teil) and teil.has_method("bau_ende"):
			teil.bau_ende()

## Stellt alles auf den Zeitpunkt t. Reine Funktion der Zeit.
func stellen(t: float) -> void:
	if t > 1.0:
		_weiter_setzen(true)
	var hub := Plan.hub(t)
	var boden := -(alt_hoch + hub)
	_unten.position.y = boden
	var tau: float = t - plan.marken.schluss
	# Bis zur Übergabe zeigen die Flugsteine das neue Stockwerk, die stehende Mauer endet solange an der alten Kante.
	# Bei der Übergabe ruht jeder Stein genau dort, wo die Mauer ihn malt: man sieht keinen Wechsel.
	var sitzt: bool = tau >= UEBERGABE
	var details := smoothstep(plan.marken.details, plan.marken.schluss - 0.4, t)
	var alt := boden + alt_hoch + 0.01
	_mauerwerk.kante_setzen(Mauerwerk.KANTE if sitzt else alt, Mauerwerk.KANTE if sitzt else minf(alt + details * Plan.STOCK_HOEHE, Mauerwerk.KANTE))
	_steine.multimesh.visible_instance_count = _zahl
	_steine.visible = not sitzt
	# Druckwelle: läuft vom Schlussstein als Ring durch die Steine des neuen Stockwerks
	var stoss := Vector4(0.0, alt_hoch + (Plan.SCHLUSS_HOEHE[0] + Plan.SCHLUSS_HOEHE[1]) / 2.0, -100.0, 0.0)
	if tau > 0.0 and not sitzt:
		stoss.z = WELLE_TEMPO * tau
		stoss.w = (1.0 - smoothstep(1.5, 1.95, tau)) * plan.flug.wucht
	_flug.set_shader_parameter("stoss", stoss)
	_flug.set_shader_parameter("zeit", t)
	_flug.set_shader_parameter("boden_y", boden)
	_schlussstein_stellen(t)
	for teil: Object in teile:
		if teil.has_method("bau_stellen"):
			teil.bau_stellen(t)

## Wie hell das ganze Bild zur Zeit t ist (1 = normal): Blitz beim Ruck und beim Schlussstein, danach bricht das Licht durch
func helligkeit(t: float) -> float:
	var m: Dictionary = plan.marken
	var blitz := 1.0 if _blitze else 0.25
	var h := 1.0
	if t >= m.ruck:
		h += 0.22 * blitz * exp(-(t - m.ruck) * 6.0)
	if t >= m.schluss:
		h += 0.6 * blitz * plan.flug.wucht * exp(-(t - m.schluss) * 7.0)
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
		var hoehe := 1.7 if plan.gross else 1.0 # in der Sonderfassung kommt er aus viel größerer Höhe herab
		var b := Vector3(22.0, alt_hoch + 38.0 * hoehe, 60.0)
		var c := Vector3(0.0, alt_hoch + 30.0 * hoehe, -30.0)
		var f := 1.0 - e
		schlussstein.position = a * f * f * f + b * 3.0 * f * f * e + c * 3.0 * f * e * e + vor * e * e * e
		schlussstein.basis = Basis.from_euler(Vector3(2.6, 0.7, 1.9) * f * f * 2.0)
