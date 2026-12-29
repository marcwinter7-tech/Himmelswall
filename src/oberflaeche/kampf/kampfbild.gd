extends Node3D
## Alles, was man vom Kampf sieht: Brocken, Geschosse, Treffer, Explosionen, Münzen. Dazu die Klänge, die in der Welt entstehen.
## Entscheidet nichts, zeigt nur, was die Sitzung meldet. Wie Treffer und Tod aussehen, steht in wucht.gd.

signal beben(staerke: float, dauer: float)

const Werte := preload("res://src/daten/werte.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")
const Figur := preload("res://src/oberflaeche/kampf/brockenfigur.gd")
const Wucht := preload("res://src/oberflaeche/kampf/wucht.gd")
const Muenzflug := preload("res://src/oberflaeche/kampf/muenzflug.gd")
const Schadenszahlen := preload("res://src/oberflaeche/kampf/schadenszahlen.gd")
const Flugbahnen := preload("res://src/oberflaeche/kampf/flugbahnen.gd")
const WARNKREIS := preload("res://assets/shader/warnkreis.gdshader")

const ERDE := [Color("#7a5a3c"), Color("#5f432c"), Color("#8c6b47"), Color("#3f7a34")]
const KREISE := 10
const GUTER_SCHUSS := 14.0
const RUF_HOLT_LUFT := 0.8 ## Sekunden vom Luftholen des Anführers bis zum Schrei

var bauten: Node ## für den Start der Turmpfeile
var spieler: Node3D ## zu ihm fliegen die Münzen

var _sitzung: Node
var _einstellungen: RefCounted
var _klang: Node
var _figuren := {}
var _wucht: Wucht
var _muenzen: Muenzflug
var _zahlen: Schadenszahlen
var _bahnen: Flugbahnen
var _kreise: Array[Dictionary] = []
var _sterbend: Array = [] ## [Figur, Sekunden, Pause bis zum nächsten Funken]
var _aufgeschoben: Array[Callable] = [] ## Tode, die in eine Pause fielen
var _rauch := 0.0

func einrichten(sitzung: Node, einstellungen: RefCounted, klang: Node) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	_klang = klang
	_wucht = Wucht.new()
	_wucht.beben.connect(func(staerke: float, dauer: float) -> void: beben.emit(staerke, dauer))
	_muenzen = Muenzflug.new()
	_zahlen = Schadenszahlen.new()
	_bahnen = Flugbahnen.new()
	for k: Node in [_wucht, _muenzen, _zahlen, _bahnen]:
		add_child(k)
	_muenzen.angekommen.connect(func() -> void: _ton("muenze", null, -4.0, randf_range(0.95, 1.15)))
	_kreise_bauen()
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
	_wucht.blitze = _einstellungen.werte.blitze
	_wucht.teilchen.blitze = _einstellungen.werte.blitze
	_wucht.teilchen.grafik(int(_einstellungen.werte.grafik))

func _kreise_bauen() -> void:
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
	for s: String in Wucht.Teilchen.SORTEN:
		if s != "stern":
			_wucht.teilchen.neu(s, Vector3(0, 0, -40), Vector3.ZERO, Vector3.ONE * 0.01, 0.2, Color.WHITE)
	_wucht.teilchen.zeichen(0, Vector3(0, 0, -40), 0.01, 0.2, Color.WHITE)
	_wucht.knall(Vector3(0, 0, -40), 0.02, 0.6, Color.WHITE)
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
	_wucht.teilchen.hoehe = _sitzung.hoehe()
	while not _aufgeschoben.is_empty():
		_aufgeschoben.pop_back().call()
	var kamera := get_viewport().get_camera_3d()
	if kamera:
		_wucht.auge = kamera.global_position
	_wucht.schritt(delta)
	_zahlen.schritt(delta)
	for i in range(_sterbend.size() - 1, -1, -1):
		var x: Array = _sterbend[i]
		if not is_instance_valid(x[0]) or x[0].is_queued_for_deletion():
			_sterbend.remove_at(i)
			continue
		x[1] += delta
		x[2] -= delta
		if x[2] <= 0.0:
			x[2] = 0.045
			_wucht.stirbt(x[0].brocken.art, x[0].mitte(), clampf(x[1], 0.0, 1.0))
	for b: RefCounted in _sitzung.brocken.values():
		if not _figuren.has(b.id):
			_aufstellen(b, b.z < -Werte.LAUFWEG + 4.0)
	for id: int in _figuren.keys():
		if not _sitzung.brocken.has(id):
			var f: Figur = _figuren[id]
			_wucht.bodenwelle(f.position, 6.0, 2.5, 1.0, 0.8, Wucht.STAUB)
			_abbauen(id)
	if spieler:
		_muenzen.schritt(delta, spieler.kamera.global_position + Vector3(0, -0.7, 0) if spieler.get("kamera") else Vector3(0, 1, 2))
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
				_wucht.brennt(b.mitte())

func _aufstellen(b: RefCounted, frisch: bool) -> void:
	var f := Figur.new()
	add_child(f)
	f.stampft.connect(_stampft)
	f.laut.connect(_laut.bind(f))
	f.erde.connect(_erde)
	f.einrichten(b, frisch)
	_figuren[b.id] = f
	if frisch:
		var gross := 1.0 if not b.ist_anfuehrer() else 2.4
		_wucht.bodenwelle(b.ort, 6.0 * gross, 3.2 * gross, 1.3 * gross, 0.9 * sqrt(gross), Wucht.STAUB)
		_wucht.teilchen.wolke("splitter", 7 * gross, b.ort + Vector3(0, 0.4, 0), 1.0 * gross, 6.5 * sqrt(gross), 0.6 * gross, 1.4, ERDE)
		if not _stimme("auftauchen", b, b.ort):
			_ton("splitter_fall", b.ort)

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
	# "stampft" ist ein schwerer Schritt: Staub und Beben kommen über _stampft, hier nur der Klang. "landet" ist nur Staub.
	if was != "landet" and not _stimme("schritt" if was == "stampft" else was, f.brocken, f.position, staerke) and was == "ruf":
		_ton("anfuehrer_ruf", f.position, 2.0)
	if was == "ruf":
		# Erst holt der Anführer Luft, beim Schrei fegt der Staub in zwei Wellen über die Wiese
		var b := f.brocken
		for i in 2:
			_wucht.spaeter(RUF_HOLT_LUFT + i * 0.35, func() -> void:
				if _sitzung.brocken.has(b.id):
					_wucht.bodenwelle(b.ort, 16.0, 13.0 * staerke, 1.7 * staerke, 1.3, Wucht.STAUB))
	# Wer nah an der Mauer landet, wirbelt beim Aufsetzen ein wenig Staub auf
	if (was == "schritt" and f.position.z > -45.0) or was == "landet":
		_wucht.teilchen.wolke("staub", 1 if was == "schritt" else 4, f.position, 0.3, 1.2, 0.55 if was == "schritt" else 1.2, 0.5, Wucht.STAUB)

func _erde(ort: Vector3, staerke: float) -> void:
	_wucht.teilchen.wolke("splitter", 2, ort + Vector3(0, 0.3 + 1.5 * (1.0 - staerke), 0), 0.7, 4.0 + 2.0 * staerke, 0.3, 0.8, ERDE)
	if staerke > 0.9:
		_wucht.teilchen.wolke("staub", 1, ort + Vector3(0, 0.3, 0), 0.8, 2.0, 1.3, 0.7, Wucht.STAUB)

func _stampft(ort: Vector3, wucht: float) -> void:
	var nah := clampf(1.0 - (-ort.z) / 110.0, 0.0, 1.0)
	if _klang == null or not _klang.has_method("brocken"):
		_ton("brocken_schritt", ort, -2.0 if wucht < 0.6 else 1.0, 1.15 if wucht < 0.6 else 0.8)
	_wucht.teilchen.wolke("staub", 1 if wucht < 0.6 else 4, ort, 0.8 * wucht, 2.0 * wucht, 0.9 + wucht * 0.6, 0.8, Wucht.STAUB)
	if wucht >= 0.9 and nah > 0.15:
		beben.emit(0.10 + 0.22 * nah * wucht, 0.22)

func _ton(name: String, ort: Variant, laut := 0.0, hoehe := 1.0) -> void:
	if _klang:
		_klang.spiele(name, ort, laut, hoehe)

# --- Schüsse ---

func schuss_zeigen(waffe: String, ort: Vector3, tempo: Vector3, fall: float, _ladung: float, eigenes: bool, nummer := 0) -> void:
	var sorte := "pfeil" if waffe == "jagdbogen" else "kugel"
	if sorte == "kugel":
		_wucht.teilchen.wolke("funke", 4, ort + tempo.normalized() * 0.25, 0.02, 1.6, 0.03, 0.16, Wucht.GLUT, 1.0)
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
		_wucht.boden(ort)

# --- Was die Sitzung meldet ---

func _ereignis(name: String, w: Array) -> void:
	match name:
		"schaden": _schaden(w[0], w[1], w[2], w[3], w[4])
		"besiegt": _besiegt(w[0], w[1], w[2], w[3] if w.size() > 3 else -1)
		"panzer_bricht":
			if _figuren.has(w[0]):
				var f: Figur = _figuren[w[0]]
				f.platte_weg()
				var vorn := Vector3(0, 0, 1).rotated(Vector3.UP, f.rotation.y)
				_wucht.platte_bricht(f.position + Vector3(0, 5.5, 0) + vorn * 2.8, vorn)
				_ton("panzer_bricht", f.position, 3.0)
				beben.emit(0.6, 0.5)
		"explosion":
			_wucht.explosion(w[0], w[1])
			_ton("explosion", w[0], -2.0)
		"querschlaeger":
			_bahnen.neu("kugel", w[0], (w[1] - w[0]).normalized() * 90.0, 0.0, maxf(0.03, w[0].distance_to(w[1]) / 90.0))
			_wucht.teilchen.wolke("funke", 4, w[0], 0.1, 5.0, 0.3, 0.3, Wucht.GLUT, 1.0)
		"wurf": _wurf(w[0], w[1], w[2])
		"einschlag":
			_ton("einschlag", w[0], 2.0)
			_wucht.einschlag(w[0])
			if spieler:
				beben.emit(clampf(1.1 - spieler.kamera.global_position.distance_to(w[0]) * 0.07, 0.15, 1.0), 0.35)
		"turmschuss": _turmschuss(w[0], w[1], w[2], w[3])
		"hochbau", "durchbruch":
			_bahnen.alles_weg()
			_wucht.alles_weg()

func _schaden(id: int, menge: float, wie: String, ort: Vector3, nr: int) -> void:
	var f: Figur = _figuren.get(id)
	_zahlen.zeigen(id, ort + Vector3(0, 0.6, 0), menge, wie)
	if f == null:
		return
	var von := _schuetze(nr, f.brocken, wie)
	f.treffer(wie, von)
	# Ein guter Bogenschuss zählt 1, eine Pistolenkugel gut die Hälfte. Viel mehr als 1 gibt es nicht, sonst wird es unruhig.
	_wucht.treffer(f.brocken.art, wie, ort, (ort - von).normalized(), clampf(sqrt(menge / GUTER_SCHUSS), 0.55, 1.5))
	var eigen: bool = nr == _sitzung.ich
	match wie:
		"schwach":
			if not _stimme("schwach", f.brocken, null if eigen else ort):
				_ton("treffer_schwach", null if eigen else ort, -1.0)
		"front":
			if not _stimme("front", f.brocken, null if eigen else ort):
				_ton("treffer_front", null if eigen else ort, -4.0)
		"explosion": pass
		_:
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
	_zahlen.letzter(id)
	var von := _schuetze(nr, f.brocken, wie)
	var hin: Vector3 = (f.brocken.mitte() - von).normalized()
	if f.sterben(wie, von):
		_sterbend.append([f, 0.0, 0.0])
		f.geplatzt.connect(_platzen.bind(f, muenzen, wie, hin), CONNECT_ONE_SHOT)
	else:
		_platzen(f, muenzen, wie, hin)

func _platzen(f: Figur, muenzen: float, wie: String, hin: Vector3) -> void:
	if _sitzung.angehalten and _sitzung.allein:
		_aufgeschoben.append(_platzen.bind(f, muenzen, wie, hin)) # in der Pause bleibt auch das Platzen stehen
		return
	var b: RefCounted = f.brocken
	var gross: float = {"laeufer": 1.0, "panzerling": 1.5, "werfer": 1.7}.get(b.art, 3.6)
	var m: Vector3 = f.mitte()
	_wucht.platzt(b.art, m, wie, hin)
	_muenzen.werfen(m, clampi(3 + int(sqrt(muenzen) * (1.6 if gross > 3.0 else 0.8)), 3, 24), 0.4 * gross)
	var stimme := _stimme("tot", b, b.ort)
	if b.ist_anfuehrer():
		if not stimme:
			_ton("anfuehrer_tot", b.ort, 3.0)
	elif not stimme:
		_ton("brocken_tot", b.ort, 0.0, 1.15 - gross * 0.15)
	# Ein Bild lang bleibt er noch stehen: Die Stücke erscheinen erst im nächsten
	get_tree().process_frame.connect(f.queue_free, CONNECT_ONE_SHOT)

func _wurf(id: int, von: Vector3, nach: Vector3) -> void:
	var f: Figur = _figuren.get(id)
	if f:
		f.werfen()
		if f.bewegung.has_method("abwurf"): # der Stein verlässt die Hand dort, wo man sie sieht
			von = f.figur.to_global(f.bewegung.abwurf())
	if f == null or not _stimme("wurf", f.brocken, von):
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
