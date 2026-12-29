extends Node3D
## Alles, was man vom Kampf sieht: Brocken, Geschosse, Treffer, Explosionen, Münzen. Dazu die Klänge, die in der Welt entstehen.
## Entscheidet nichts, zeigt nur, was die Sitzung meldet.

signal beben(staerke: float, dauer: float)

const Werte := preload("res://src/daten/werte.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")
const Figur := preload("res://src/oberflaeche/kampf/brockenfigur.gd")
const Teilchen := preload("res://src/oberflaeche/kampf/teilchen.gd")
const Muenzflug := preload("res://src/oberflaeche/kampf/muenzflug.gd")
const Schadenszahlen := preload("res://src/oberflaeche/kampf/schadenszahlen.gd")
const Flugbahnen := preload("res://src/oberflaeche/kampf/flugbahnen.gd")
const KNALL := preload("res://assets/shader/knall.gdshader")
const WARNKREIS := preload("res://assets/shader/warnkreis.gdshader")

const STEIN := [Color("#a39a8d"), Color("#8f8a86"), Color("#6d6872")]
const MOOS := [Color("#6fae3a"), Color("#a5cf4d"), Color("#3f7a34")]
const LEHM := [Color("#b07150"), Color("#8a4f3d"), Color("#c9a03a")]
const SCHIEFER := [Color("#4e5468"), Color("#5f667c"), Color("#c98f3c")]
const STAUB := [Color("#e8dcc2"), Color("#d6c6a4"), Color("#cbb994")]
const ERDE := [Color("#7a5a3c"), Color("#5f432c"), Color("#8c6b47"), Color("#3f7a34")]
const GLUT := [Color("#ff7208"), Color("#ffb02e"), Color("#ffdf7a")]
const FARBEN := {"laeufer": [STEIN, MOOS], "panzerling": [SCHIEFER, MOOS], "werfer": [LEHM, LEHM], "anfuehrer1": [STEIN, MOOS], "anfuehrer2": [STEIN, MOOS], "anfuehrer3": [STEIN, MOOS]}
const KNALLE := 14
const KREISE := 10

var bauten: Node ## für den Start der Turmpfeile
var spieler: Node3D ## zu ihm fliegen die Münzen

var _sitzung: Node
var _einstellungen: RefCounted
var _klang: Node
var _figuren := {}
var _teilchen: Teilchen
var _muenzen: Muenzflug
var _zahlen: Schadenszahlen
var _bahnen: Flugbahnen
var _knalle: Array[Dictionary] = []
var _kreise: Array[Dictionary] = []
var _rauch := 0.0

func einrichten(sitzung: Node, einstellungen: RefCounted, klang: Node) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	_klang = klang
	_teilchen = Teilchen.new()
	_muenzen = Muenzflug.new()
	_zahlen = Schadenszahlen.new()
	_bahnen = Flugbahnen.new()
	for k: Node in [_teilchen, _muenzen, _zahlen, _bahnen]:
		add_child(k)
	_muenzen.angekommen.connect(func() -> void: _ton("muenze", null, -4.0, randf_range(0.95, 1.15)))
	_knalle_bauen()
	_vorwaermen()
	sitzung.ereignis.connect(_ereignis)
	sitzung.schuss.connect(func(_nr: int, waffe: String, ort: Vector3, tempo: Vector3, fall: float, ladung: float) -> void:
		schuss_zeigen(waffe, ort, tempo, fall, ladung, false)
		_ton("bogen_schuss" if waffe == "jagdbogen" else "pistole_schuss", ort, -5.0))
	einstellungen.geaendert.connect(_einstellung)
	_einstellung("")
	# Wer mitten in der Welle dazukommt, sieht die Brocken, die schon da sind
	for b: RefCounted in sitzung.brocken.values():
		_aufstellen(b, false)

func _einstellung(_name: String) -> void:
	_zahlen.visible = _einstellungen.werte.schadenszahlen
	Figur.blitze = _einstellungen.werte.blitze
	_teilchen.menge = [0.5, 1.0, 1.25][clampi(int(_einstellungen.werte.grafik), 0, 2)]

func _knalle_bauen() -> void:
	var kugel := SphereMesh.new()
	kugel.radius = 0.5
	kugel.height = 1.0
	kugel.radial_segments = 24
	kugel.rings = 12
	var stoff := ShaderMaterial.new()
	stoff.shader = KNALL
	for i in KNALLE:
		var m := _knoten(kugel, stoff)
		_knalle.append({"knoten": m, "alter": 9.0, "dauer": 1.0, "groesse": 1.0})
	var flach := PlaneMesh.new()
	flach.size = Vector2(1, 1)
	var rot := ShaderMaterial.new()
	rot.shader = WARNKREIS
	for i in KREISE:
		_kreise.append({"knoten": _knoten(flach, rot), "alter": 99.0})

func _knoten(netz: Mesh, stoff: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = netz
	m.material_override = stoff
	m.visible = false
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

## Alles einmal kurz zeigen, damit später beim ersten Treffer nichts stockt
func _vorwaermen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var weg: Array[Node] = []
	for art: String in Werte.BROCKEN:
		var m := Figur.Bau.bauen(art)
		m.position = Vector3(0, -1.0, -40)
		m.scale = Vector3.ONE * 0.01
		add_child(m)
		weg.append(m)
	for s: String in Teilchen.SORTEN:
		_teilchen.neu(s, Vector3(0, 0, -40), Vector3.ZERO, 0.01, 0.2, Color.WHITE)
	_knall(Vector3(0, 0, -40), 0.02, 0.1, Color.WHITE)
	_bahnen.neu("pfeil", Vector3(0, 0, -300), Vector3(0, 0, -1), 0.0, 0.1)
	_bahnen.neu("kugel", Vector3(0, 0, -300), Vector3(0, 0, -1), 0.0, 0.1)
	_bahnen.neu("felsen", Vector3(0, 0, -300), Vector3(0, 0, -1), 0.0, 0.1)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		for k in weg:
			k.queue_free())

# --- Jedes Bild ---

func _process(delta: float) -> void:
	if _sitzung == null or (_sitzung.angehalten and _sitzung.allein):
		return
	_teilchen.hoehe = _sitzung.hoehe()
	for b: RefCounted in _sitzung.brocken.values():
		if not _figuren.has(b.id):
			_aufstellen(b, b.z < -Werte.LAUFWEG + 4.0)
	for id: int in _figuren.keys():
		if not _sitzung.brocken.has(id):
			var f: Figur = _figuren[id]
			_puff(f.position + Vector3(0, 1, 0), 5, 1.4)
			_abbauen(id)
	if spieler:
		_muenzen.schritt(delta, spieler.kamera.global_position + Vector3(0, -0.7, 0) if spieler.get("kamera") else Vector3(0, 1, 2))
	for k in _knalle:
		if k.alter < k.dauer:
			k.alter += delta
			var t: float = clampf(k.alter / k.dauer, 0.0, 1.0)
			k.knoten.visible = t < 1.0
			k.knoten.set_instance_shader_parameter("t", t)
			k.knoten.scale = Vector3.ONE * k.groesse * (0.35 + 0.65 * (1.0 - pow(1.0 - t, 3.0)))
	for k in _kreise:
		if k.alter < Werte.WURF_FLUG:
			k.alter += delta
			k.knoten.visible = k.alter < Werte.WURF_FLUG
			k.knoten.set_instance_shader_parameter("t", clampf(k.alter / Werte.WURF_FLUG, 0.0, 1.0))
	_rauch -= delta
	if _rauch <= 0.0:
		_rauch = 0.12
		for b: RefCounted in _sitzung.brocken.values():
			if b.brennt > 0.0:
				_teilchen.neu("funke", b.mitte() + Vector3(randf_range(-1, 1), randf_range(-0.5, 1.0), randf_range(-0.5, 1)) * 0.9, Vector3(randf_range(-0.5, 0.5), 3.0, 0), 0.5, 0.7, GLUT.pick_random(), 1.0, -2.0)

func _aufstellen(b: RefCounted, frisch: bool) -> void:
	var f := Figur.new()
	add_child(f)
	f.stampft.connect(_stampft)
	f.laut.connect(_laut.bind(f))
	f.erde.connect(_erde)
	f.einrichten(b, frisch)
	_figuren[b.id] = f
	if frisch:
		_puff(b.ort + Vector3(0, 0.8, 0), 7, 2.2 if not b.ist_anfuehrer() else 5.0)
		_teilchen.wolke("stein", 6, b.ort, 1.0, 7.0, 0.8, 1.0, STEIN)
		if not _stimme("auftauchen", b, b.ort):
			_ton("splitter_fall", b.ort)
		if b.ist_anfuehrer() and not _stimme("ruf", b, b.ort):
			_ton("anfuehrer_ruf", b.ort, 2.0)

func _abbauen(id: int) -> void:
	_figuren[id].queue_free()
	_figuren.erase(id)

## Jede Art hat ihre eigene Stimme, die der Klang selbst auswählt und begrenzt. false: Der Klang kennt das noch nicht.
func _stimme(was: String, b: RefCounted, ort: Variant, staerke := 1.0) -> bool:
	if _klang == null or not _klang.has_method("brocken"):
		return false
	_klang.brocken(was, b, ort, staerke)
	return true

func _laut(was: String, staerke: float, f: Figur) -> void:
	# "stampft" ist ein schwerer Schritt: Staub und Beben kommen über _stampft, hier nur der Klang
	_stimme("schritt" if was == "stampft" else was, f.brocken, f.position, staerke)
	# Wer nah an der Mauer landet, wirbelt beim Aufsetzen ein wenig Staub auf
	if (was == "schritt" and f.position.z > -45.0) or was == "landet":
		_teilchen.wolke("staub", 1 if was == "schritt" else 4, f.position, 0.3, 1.2, 0.55 if was == "schritt" else 1.2, 0.5, STAUB)

func _erde(ort: Vector3, staerke: float) -> void:
	_teilchen.wolke("stein", 2, ort + Vector3(0, 0.3 + 1.5 * (1.0 - staerke), 0), 0.7, 4.0 + 2.0 * staerke, 0.3, 0.8, ERDE)
	if staerke > 0.9:
		_teilchen.wolke("staub", 1, ort + Vector3(0, 0.3, 0), 0.8, 2.0, 1.3, 0.7, STAUB)

func _stampft(ort: Vector3, wucht: float) -> void:
	var nah := clampf(1.0 - (-ort.z) / 110.0, 0.0, 1.0)
	if _klang == null or not _klang.has_method("brocken"):
		_ton("brocken_schritt", ort, -2.0 if wucht < 0.6 else 1.0, 1.15 if wucht < 0.6 else 0.8)
	_teilchen.wolke("staub", 1 if wucht < 0.6 else 4, ort, 0.8 * wucht, 2.0 * wucht, 0.9 + wucht * 0.6, 0.8, STAUB)
	if wucht >= 0.9 and nah > 0.15:
		beben.emit(0.10 + 0.22 * nah * wucht, 0.22)

func _puff(ort: Vector3, zahl: int, groesse: float) -> void:
	_teilchen.wolke("staub", zahl, ort, groesse * 0.5, 3.0, groesse, 0.9, STAUB)

func _knall(ort: Vector3, groesse: float, dauer: float, farbe: Color) -> void:
	var k: Dictionary = _knalle[0]
	for x in _knalle:
		if x.alter - x.dauer > k.alter - k.dauer:
			k = x
	k.alter = 0.0
	k.dauer = dauer
	k.groesse = groesse
	k.knoten.position = ort
	k.knoten.rotation = Vector3(randf(), randf(), randf()) * TAU
	k.knoten.set_instance_shader_parameter("farbe", Vector3(farbe.r, farbe.g, farbe.b))

func _ton(name: String, ort: Variant, laut := 0.0, hoehe := 1.0) -> void:
	if _klang:
		_klang.spiele(name, ort, laut, hoehe)

# --- Schüsse ---

func schuss_zeigen(waffe: String, ort: Vector3, tempo: Vector3, fall: float, _ladung: float, eigenes: bool, nummer := 0) -> void:
	var sorte := "pfeil" if waffe == "jagdbogen" else "kugel"
	if sorte == "kugel":
		_teilchen.wolke("funke", 4, ort + tempo.normalized() * 0.25, 0.02, 1.6, 0.022, 0.16, GLUT, 1.0)
	var dauer: float = Werte.WAFFEN[waffe].reichweite / tempo.length()
	if not eigenes:
		# Bei Schüssen der anderen kennt nur ihr Rechner den Treffer: bis zum Boden fliegen lassen
		var p := ort
		var v := tempo
		dauer = 0.0
		while dauer < 4.0 and p.y > Gelaende.boden(p.x, minf(p.z, 0.0), _sitzung.hoehe()) + 0.8:
			v.y -= fall * 0.05
			p += v * 0.05
			dauer += 0.05
	_bahnen.neu(sorte, ort, tempo, fall, dauer, nummer)

func schuss_endet(nummer: int, art: String, ort: Vector3) -> void:
	_bahnen.beenden(nummer, art, ort)
	if art == "boden":
		_teilchen.wolke("staub", 1, ort, 0.2, 2.0, 0.8, 0.5, STAUB)
		_teilchen.wolke("stein", 2, ort, 0.1, 4.0, 0.25, 0.6, STEIN)

# --- Was die Sitzung meldet ---

func _ereignis(name: String, w: Array) -> void:
	match name:
		"schaden": _schaden(w[0], w[1], w[2], w[3], w[4])
		"besiegt": _besiegt(w[0], w[1], w[2], w[3] if w.size() > 3 else -1)
		"panzer_bricht":
			if _figuren.has(w[0]):
				var f: Figur = _figuren[w[0]]
				f.platte_weg()
				_teilchen.wolke("stein", 26, f.position + Vector3(0, 5.5, 2.5), 2.4, 9.0, 2.2, 1.8, SCHIEFER)
				_puff(f.position + Vector3(0, 5, 3), 8, 4.0)
				_ton("panzer_bricht", f.position, 3.0)
				_ton("anfuehrer_ruf", f.position)
				beben.emit(0.6, 0.5)
		"explosion":
			_knall(w[0], w[1] * 2.0, 0.42, Color(1.0, 0.45, 0.08))
			_teilchen.wolke("funke", 9, w[0], w[1] * 0.3, 9.0, 0.5, 0.6, GLUT, 1.0)
			_ton("explosion", w[0], -2.0)
		"querschlaeger":
			_bahnen.neu("kugel", w[0], (w[1] - w[0]).normalized() * 90.0, 0.0, maxf(0.03, w[0].distance_to(w[1]) / 90.0))
			_teilchen.wolke("funke", 4, w[0], 0.1, 5.0, 0.3, 0.3, GLUT, 1.0)
		"wurf": _wurf(w[0], w[1], w[2])
		"einschlag":
			_ton("einschlag", w[0], 2.0)
			_puff(w[0] + Vector3(0, 0.4, 0), 7, 1.7)
			_teilchen.wolke("stein", 12, w[0] + Vector3(0, 0.2, 0), 0.4, 6.0, 0.45, 1.1, LEHM)
			if spieler:
				beben.emit(clampf(1.1 - spieler.kamera.global_position.distance_to(w[0]) * 0.07, 0.15, 1.0), 0.35)
		"turmschuss": _turmschuss(w[0], w[1], w[2], w[3])
		"hochbau", "durchbruch": _bahnen.alles_weg()

func _schaden(id: int, menge: float, wie: String, ort: Vector3, nr: int) -> void:
	var f: Figur = _figuren.get(id)
	_zahlen.zeigen(id, ort + Vector3(0, 0.6, 0), menge, wie)
	if f == null:
		return
	f.treffer(wie, _schuetze(nr, f.brocken, wie))
	var eigen: bool = nr == _sitzung.ich
	var farben: Array = FARBEN[f.brocken.art]
	match wie:
		"schwach":
			_knall(ort, 2.2 if not f.brocken.ist_anfuehrer() else 4.0, 0.22, Color(1.0, 0.62, 0.15))
			_teilchen.wolke("funke", 8, ort, 0.3, 8.0, 0.4, 0.5, GLUT, 1.0)
			if not _stimme("schwach", f.brocken, null if eigen else ort):
				_ton("treffer_schwach", null if eigen else ort, -1.0)
		"front":
			_teilchen.wolke("funke", 3, ort, 0.15, 6.0, 0.25, 0.3, [Color("#cfd6ea")], 0.8)
			if not _stimme("front", f.brocken, null if eigen else ort):
				_ton("treffer_front", null if eigen else ort, -4.0)
		"explosion": _teilchen.wolke("stein", 3, ort, 0.6, 6.0, 0.45, 0.8, farben[0])
		_:
			_teilchen.wolke("stein", 4, ort, 0.2, 5.0, 0.38, 0.7, farben[0])
			_teilchen.wolke("fetzen", 3, ort, 0.2, 4.0, 0.35, 0.8, farben[1])
			if not _stimme("treffer", f.brocken, null if eigen else ort):
				_ton("treffer", null if eigen else ort, -4.0 if eigen else -3.0)

## Wo der steht, der getroffen hat: Danach richtet sich, wohin der Körper zuckt
func _schuetze(nr: int, b: RefCounted, wie: String) -> Vector3:
	if wie == "explosion":
		return b.mitte() + Vector3(0.0, -1.0, 0.4)
	if wie == "turm":
		return Vector3(clampf(b.ort.x, -12.0, 12.0), 5.6, 3.0)
	if nr == _sitzung.ich and spieler and spieler.get("kamera"):
		return spieler.kamera.global_position
	if _sitzung.spieler.has(nr):
		return _sitzung.spieler[nr].ort + Vector3(0.0, 1.5, 0.0)
	return Vector3(b.ort.x * 0.5, 1.5, 2.0)

## Besiegt: Die Regeln haben ihn schon gestrichen. Er bäumt sich noch kurz auf oder sackt zusammen, dann platzt er.
func _besiegt(id: int, muenzen: float, wie: String, nr: int) -> void:
	var f: Figur = _figuren.get(id)
	if f == null:
		return
	_figuren.erase(id)
	if f.sterben(wie, _schuetze(nr, f.brocken, wie)):
		f.geplatzt.connect(_platzen.bind(f, muenzen, wie), CONNECT_ONE_SHOT)
	else:
		_platzen(f, muenzen, wie)

func _platzen(f: Figur, muenzen: float, wie: String) -> void:
	var b: RefCounted = f.brocken
	var gross := 1.0
	match b.art:
		"panzerling": gross = 1.5
		"werfer": gross = 1.7
		"anfuehrer1", "anfuehrer2", "anfuehrer3": gross = 3.6
	var m: Vector3 = f.mitte()
	var farben: Array = FARBEN[b.art]
	_teilchen.wolke("stein", 12 + int(gross * 7), m, 0.6 * gross, 6.5 + gross * 2.0, 0.75 * gross, 1.5, farben[0])
	_teilchen.wolke("fetzen", 8 + int(gross * 5), m + Vector3(0, 0.5, 0) * gross, 0.6 * gross, 5.0 + gross * 1.5, 0.6 * gross, 1.4, farben[1])
	_puff(m, 5 + int(gross * 2), 1.7 * gross)
	_knall(m, 3.0 * gross, 0.3, Color(1.0, 0.85, 0.5) if wie != "schwach" else Color(1.0, 0.6, 0.15))
	_muenzen.werfen(m, clampi(3 + int(sqrt(muenzen) * (1.6 if gross > 3.0 else 0.8)), 3, 24), 0.4 * gross)
	var stimme := _stimme("tot", b, b.ort)
	if b.ist_anfuehrer():
		if not stimme:
			_ton("anfuehrer_tot", b.ort, 3.0)
		_teilchen.wolke("funke", 40, m, 2.5, 16.0, 1.1, 1.6, GLUT, 1.0)
		_knall(m + Vector3(0, 2, 0), 17.0, 0.6, Color(1.0, 0.5, 0.1))
		beben.emit(1.0, 0.8)
	elif not stimme:
		_ton("brocken_tot", b.ort, 0.0, 1.15 - gross * 0.15)
	# Ein Bild lang bleibt er noch stehen: Die Stücke erscheinen erst im nächsten
	get_tree().process_frame.connect(f.queue_free, CONNECT_ONE_SHOT)

func _wurf(id: int, von: Vector3, nach: Vector3) -> void:
	var f: Figur = _figuren.get(id)
	if f:
		f.werfen()
	_ton("wurf", von)
	_bahnen.felsen(von, nach, Werte.WURF_FLUG, Callable())
	var k: Dictionary = _kreise[0]
	for x in _kreise:
		if x.alter > k.alter:
			k = x
	k.alter = 0.0
	k.knoten.position = nach + Vector3(0, 0.06, 0)
	k.knoten.scale = Vector3(Werte.WURF_RADIUS * 2.0, 1, Werte.WURF_RADIUS * 2.0)

func _turmschuss(platz: int, id: int, trifft: bool, flug: float) -> void:
	var b: RefCounted = _sitzung.brocken.get(id)
	if b == null:
		return
	var von: Vector3 = bauten.pfeil_ort(platz) if bauten else Vector3(-10, 5.6, 3)
	var nach: Vector3 = b.mitte() + b.bewegung() * flug
	if not trifft:
		nach += Vector3(randf_range(1.5, 3.0) * (1.0 if randf() < 0.5 else -1.0), -1.0, randf_range(-3.0, 1.0))
	flug = maxf(flug, 0.05)
	var fall := 6.0
	_bahnen.neu("pfeil", von, (nach - von) / flug + Vector3(0, 0.5 * fall * flug, 0), fall, flug)
