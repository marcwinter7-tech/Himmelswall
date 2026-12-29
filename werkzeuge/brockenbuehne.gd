extends SceneTree
## Bühne für Brocken: das echte Kampfbild mit einer nachgestellten Sitzung. Für Videos, Vergleiche und Leistungsmessung.
## Aufruf: xvfb-run -a godot --path . --fixed-fps 30 -s werkzeuge/brockenbuehne.gd --resolution 1280x720 -- --szene=nah --bilder=/tmp/nah
##   --szene=nah     ein Brocken aus der Nähe: auftauchen, laufen, Treffer, an der Mauer zuschlagen, besiegt werden
##   --szene=mauer   eine kleine Welle, vom Laufweg auf der Mauer gesehen, wird nach und nach abgeschossen
##   --szene=menge   --zahl=60 Brocken zugleich, misst die Leistung (ohne --fixed-fps aufrufen) und schreibt MESSUNG {...}
##   --art=laeufer   welche Art gezeigt wird        --arten=laeufer,panzerling  Mischung für die Menge
##   --bilder=ORDNER jedes Bild als PNG ablegen     --kahl  nur Wiese statt der ganzen Welt (schnell)
##   --grafik=1      Grafikstufe 0 bis 2            --saat=1  anderer Zufall      --dauer=20  Sekunden
##   --lupe=0.3      Zeitlupe für die Szene nah     --ohne_blitze  Einstellung "Helle Blitze" aus

const Werte := preload("res://src/daten/werte.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")
const Brocken := preload("res://src/logik/brocken.gd")
const Kampfbild := preload("res://src/oberflaeche/kampf/kampfbild.gd")
const Einstellungen := preload("res://src/speichern/einstellungen.gd")
const Welt := preload("res://src/oberflaeche/welt/welt.gd")

## Was das Kampfbild von der Sitzung braucht
class Sitzung extends Node:
	signal ereignis(name: String, werte: Array)
	signal schuss(nr: int, waffe: String, ort: Vector3, tempo: Vector3, fall: float, ladung: float)
	var brocken := {}
	var spieler := {}
	var ich := 1
	var allein := true
	var angehalten := false
	var phase := "welle"
	func hoehe() -> float:
		return 17.0

class Schuetze extends Node3D:
	var kamera: Camera3D

const AUGE := Vector3(0.0, 1.7, 2.6) ## hier steht der Spieler auf der Mauer

var arg := {}
var sitzung: Sitzung
var bild: Kampfbild
var kamera: Camera3D
var zeit := 0.0
var _ablauf: Array = [] ## [Zeit, Callable], nach Zeit geordnet
var _id := 0
var _nummer := 0
var _bilder := 0
var _blick := Callable()
var _zufall := RandomNumberGenerator.new()
var _mess_ab := 0
var _mess_zeit := 0
var _mess_bilder := 0
var _mess_skript := 0.0
var _mess_aufrufe := 0
var _mess_ecken := 0

func _initialize() -> void:
	await process_frame # vorher hängt noch nichts im Baum
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	_zufall.seed = int(arg.get("saat", "1"))
	seed(int(arg.get("saat", "1")))
	var e := Einstellungen.new()
	e.werte.grafik = int(arg.get("grafik", "1"))
	e.werte.blitze = not arg.has("ohne_blitze")
	if arg.has("kahl"):
		_wiese()
	else:
		var w := Welt.new()
		root.add_child(w)
		w.einrichten(null, e)
		w.stock_setzen(1)
	sitzung = Sitzung.new()
	root.add_child(sitzung)
	kamera = Camera3D.new()
	kamera.fov = float(arg.get("fov", "50"))
	kamera.far = 900.0
	root.add_child(kamera)
	kamera.make_current()
	var ich := Schuetze.new()
	ich.kamera = Camera3D.new()
	ich.add_child(ich.kamera)
	ich.kamera.position = AUGE
	root.add_child(ich)
	kamera.make_current()
	bild = Kampfbild.new()
	root.add_child(bild)
	bild.einrichten(sitzung, e, null)
	bild.spieler = ich
	if arg.has("bilder"):
		DirAccess.make_dir_recursive_absolute(arg.bilder)
	match arg.get("szene", "nah"):
		"nah": _szene_nah()
		"mauer": _szene_mauer()
		"menge": _szene_menge()
	_ablauf.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

func _process(delta: float) -> bool:
	if _ablauf.is_empty() and zeit == 0.0:
		return false # die Bühne steht noch nicht
	if arg.get("szene", "nah") == "menge":
		_messen()
	zeit += delta
	for b: Brocken in sitzung.brocken.values():
		_bewegen(b, delta)
	while not _ablauf.is_empty() and _ablauf[0][0] <= zeit:
		(_ablauf.pop_front()[1] as Callable).call()
	if _blick.is_valid():
		_blick.call(delta)
	if arg.has("bilder") and zeit > 0.2:
		_knipsen.call_deferred()
	if zeit >= float(arg.get("dauer", "20")):
		_bericht()
		return true
	return false

func _knipsen() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%05d.png" % [arg.bilder, _bilder])
	_bilder += 1

# --- Nachgestellte Regeln: so wie in partie.gd ---

func _neu(art: String, start_x: float, ziel_x: float, z: float, phase := 0.0) -> Brocken:
	var w: Dictionary = Werte.BROCKEN[art]
	var b := Brocken.new()
	_id += 1
	b.id = _id
	b.art = art
	b.leben = w.leben
	b.leben_max = w.leben
	b.muenzen = w.muenzen
	b.schaden = w.schaden
	b.wurf = w.get("wurf", 0.0)
	b.wurf_rest = w.get("wurf_takt", 0.0) * 0.5
	b.start_x = start_x
	b.ziel_x = ziel_x
	b.phase = phase
	b.z = z
	b.einordnen(sitzung.hoehe())
	sitzung.brocken[b.id] = b
	sitzung.ereignis.emit("erscheint", [b.als_liste()])
	return b

func _bewegen(b: Brocken, delta: float) -> void:
	var w: Dictionary = Werte.BROCKEN[b.art]
	if b.schub > 0.0:
		var weg := minf(b.schub, delta * 14.0)
		b.schub -= weg
		b.z = maxf(b.z - weg, -Werte.LAUFWEG)
	elif b.z < b.stand_z():
		b.z = minf(b.z + w.tempo * delta, b.stand_z())
	b.steht = b.z >= b.stand_z() - 0.01
	b.einordnen(sitzung.hoehe())
	if b.wurf > 0.0 and (b.steht or b.ist_anfuehrer()) and b.z > -115.0:
		b.wurf_rest -= delta
		if b.wurf_rest <= 0.0:
			b.wurf_rest += w.wurf_takt
			var ziel := Vector3(clampf(b.ort.x * 0.3, -20.0, 20.0), 0.0, 3.0)
			sitzung.ereignis.emit("wurf", [b.id, b.mitte() + Vector3(0.0, 2.0, 0.0), ziel])

## Ein Treffer wie aus partie.gd: erst "schaden", bei leerem Leben "besiegt"
func _treffen(b: Brocken, wie: String, menge: float, nr := 1) -> void:
	if not sitzung.brocken.has(b.id):
		return
	menge = minf(menge, b.leben)
	b.leben -= menge
	var von := AUGE if nr == 1 else Vector3(-10.0, 5.6, 3.0)
	var ort := b.schwachpunkt() if wie == "schwach" else b.mitte() + (von - b.mitte()).normalized() * float(Werte.BROCKEN[b.art].koerper[0][3]) * 0.8
	if wie == "explosion":
		ort = b.mitte()
	sitzung.ereignis.emit("schaden", [b.id, menge, wie, ort, nr])
	var w: Dictionary = Werte.BROCKEN[b.art]
	if w.has("front_bis") and not b.front_weg and b.leben <= b.leben_max * w.front_bis:
		b.front_weg = true
		sitzung.ereignis.emit("panzer_bricht", [b.id])
	if b.leben <= 0.05:
		sitzung.brocken.erase(b.id)
		sitzung.ereignis.emit("besiegt", [b.id, b.muenzen, wie, nr])

## Ein Pfeil fliegt los und trifft so, wie es der Spieler täte
func _pfeil(b: Brocken, wie: String, menge: float) -> void:
	if not sitzung.brocken.has(b.id):
		return
	var ziel := b.schwachpunkt() if wie == "schwach" else b.mitte()
	var flug := AUGE.distance_to(ziel) / 92.0
	ziel += b.bewegung() * flug
	_nummer += 1
	var n := _nummer
	bild.schuss_zeigen("jagdbogen", AUGE + Vector3(0.3, -0.2, -0.5), (ziel - AUGE).normalized() * 92.0, 0.0, 1.0, true, n)
	create_timer(flug, false).timeout.connect(func() -> void:
		if sitzung.brocken.has(b.id):
			bild.schuss_endet(n, "brocken", b.schwachpunkt() if wie == "schwach" else b.mitte())
			_treffen(b, wie, menge))

func _dann(wann: float, was: Callable) -> void:
	_ablauf.append([wann * float(arg.get("strecken", "1")), was])

# --- Szenen ---

## Kamera, die einem Brocken folgt. versatz gilt vom Brocken aus, Blick auf seine Mitte.
func _folgen(b: Brocken, versatz: Vector3, hoch := 1.4, hart := false) -> void:
	var erst := [true]
	_blick = func(delta: float) -> void:
		var ziel := b.ort + versatz
		ziel.z = minf(ziel.z, -2.5) # nie in der Mauer stehen
		var z := 1.0 if erst[0] or hart else 1.0 - exp(-delta * 5.0)
		erst[0] = false
		kamera.position = kamera.position.lerp(ziel, z)
		kamera.look_at(b.ort + Vector3(0.0, hoch, 0.0))

func _szene_nah() -> void:
	var art: String = arg.get("art", "laeufer")
	var gr := float(Werte.BROCKEN[art].koerper[0][3]) / 1.25
	var lupe := float(arg.get("lupe", "1"))
	Engine.time_scale = lupe
	# Teil 1: draußen auftauchen, laufen, Treffer
	var h := [null]
	_dann(0.5, func() -> void:
		h[0] = _neu(art, 6.0, -10.0, -Werte.LAUFWEG, 0.8)
		_folgen(h[0], Vector3(3.2, 1.9, 7.5) * gr, 1.3 * gr))
	_dann(3.3, func() -> void: _treffen(h[0], "treffer", 4.0))
	_dann(4.4, func() -> void: _treffen(h[0], "treffer", 4.0))
	_dann(5.7, func() -> void: _treffen(h[0], "schwach", 8.0))
	# Teil 2: an der Mauer zuschlagen, von der Seite gesehen
	var m := [null]
	_dann(7.6, func() -> void:
		m[0] = _neu(art, -6.0, -6.0, -11.0, 0.0)
		_folgen(m[0], Vector3(7.5, 1.6, 1.0) * gr, 1.2 * gr))
	_dann(11.6, func() -> void: _treffen(m[0], "treffer", 4.0))
	_dann(12.8, func() -> void: _treffen(m[0], "schwach", 8.0))
	_dann(14.3, func() -> void: _treffen(m[0], "treffer", 99.0))
	# Teil 3: drei nebeneinander, jeder wird anders besiegt
	var d := [null, null, null]
	_dann(15.4, func() -> void:
		for i in 3:
			d[i] = _neu(art, 16.0 + (i - 1) * 3.4 * gr, 16.0 + (i - 1) * 3.4 * gr, -34.0 - absf(i - 1) * 1.5, 0.0)
		_folgen(d[1], Vector3(1.0, 2.3, 9.5) * gr, 1.2 * gr, true))
	_dann(17.6, func() -> void: _treffen(d[0], "schwach", 99.0))
	_dann(18.6, func() -> void:
		sitzung.ereignis.emit("explosion", [d[2].mitte(), 2.5])
		_treffen(d[2], "explosion", 99.0))
	_dann(19.6, func() -> void: _treffen(d[1], "turm", 99.0, -1))
	arg["dauer"] = str(float(arg.get("dauer", "21.2")) * lupe)

func _szene_mauer() -> void:
	var art: String = arg.get("art", "laeufer")
	kamera.fov = 66.0
	kamera.position = AUGE
	kamera.look_at(Vector3(0.0, -13.0, -38.0))
	var alle: Array = []
	for i in 12:
		var x := _zufall.randf_range(-24.0, 24.0)
		alle.append(_neu(art, x, x * 0.4, -25.0 - i * 7.0 - _zufall.randf() * 4.0, _zufall.randf() * TAU))
	for i in 5:
		_dann(1.0 + i * 1.3, func() -> void:
			var x := _zufall.randf_range(-20.0, 20.0)
			alle.append(_neu(art, x, x * 0.4, -Werte.LAUFWEG, _zufall.randf() * TAU)))
	# Der Schütze nimmt sich immer den vordersten vor
	for i in 40:
		_dann(1.5 + i * 0.62, func() -> void:
			var vorn: Brocken = null
			for b: Brocken in sitzung.brocken.values():
				if vorn == null or b.z > vorn.z:
					vorn = b
			if vorn:
				_pfeil(vorn, "schwach" if i % 3 == 1 else "treffer", 12.0))

func _szene_menge() -> void:
	var arten: PackedStringArray = arg.get("arten", arg.get("art", "laeufer")).split(",")
	var zahl := int(arg.get("zahl", "60"))
	kamera.fov = 66.0
	kamera.position = AUGE
	kamera.look_at(Vector3(0.0, -13.0, -38.0))
	for i in zahl:
		var x := _zufall.randf_range(-30.0, 30.0)
		var b := _neu(arten[i % arten.size()], x, x * 0.4, -14.0 - 90.0 * i / zahl, _zufall.randf() * TAU)
		b.leben = 1e9
		b.leben_max = 1e9
	# Dauernd Treffer, damit auch die Trefferbewegung mitgemessen wird
	for i in 400:
		_dann(1.0 + i * 0.1, func() -> void:
			var alle: Array = sitzung.brocken.values()
			_treffen(alle[_zufall.randi() % alle.size()], "schwach" if i % 4 == 0 else "treffer", 5.0))
	Engine.max_fps = 0
	arg["dauer"] = arg.get("dauer", "14")

func _messen() -> void:
	if zeit < 4.0:
		return
	if _mess_bilder == 0:
		_mess_zeit = Time.get_ticks_usec()
	_mess_bilder += 1
	_mess_skript += Performance.get_monitor(Performance.TIME_PROCESS)
	_mess_aufrufe = maxi(_mess_aufrufe, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	_mess_ecken = maxi(_mess_ecken, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))

func _bericht() -> void:
	if _mess_bilder > 1:
		var ms := (Time.get_ticks_usec() - _mess_zeit) / 1000.0 / (_mess_bilder - 1)
		print("MESSUNG ", JSON.stringify({"brocken": sitzung.brocken.size(), "bilder": _mess_bilder, "bild_ms": snappedf(ms, 0.01),
			"skript_ms": snappedf(_mess_skript / _mess_bilder * 1000.0, 0.001), "zeichenaufrufe": _mess_aufrufe, "dreiecke": _mess_ecken}))

# --- Schlichte Wiese, wenn die Welt zu langsam wäre ---

func _wiese() -> void:
	var u := WorldEnvironment.new()
	u.environment = Environment.new()
	u.environment.background_mode = Environment.BG_COLOR
	u.environment.background_color = Color("#9cc7e8")
	u.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.environment.ambient_light_color = Color("#8f9be0")
	u.environment.ambient_light_energy = 0.5
	u.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(u)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-46, 38, 0)
	l.light_color = Color("#fff0d0")
	l.light_energy = 1.7
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 160.0
	root.add_child(l)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 80
	for iz in n:
		for ix in n:
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var x := (ix + e.x - n / 2.0) * 2.0
				var z := -(iz + e.y) * 2.0
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x, Gelaende.boden(x, z, 17.0), z))
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var s := StandardMaterial3D.new()
	s.albedo_color = Color("#7fae5a")
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = s
	root.add_child(m)
	var mauer := MeshInstance3D.new()
	mauer.mesh = BoxMesh.new()
	mauer.mesh.size = Vector3(200, 17, 12)
	mauer.position = Vector3(0, -8.5, 6)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color("#a39a8d")
	mauer.material_override = ms
	root.add_child(mauer)
