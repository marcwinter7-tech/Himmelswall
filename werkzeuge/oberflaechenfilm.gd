extends "res://werkzeuge/menuebild.gd"
## Spielt der Oberfläche einen festen Ablauf vor, mit sichtbarer Maus, zum Filmen und Prüfen.
## Aufruf: xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy -s werkzeuge/oberflaechenfilm.gd --windowed --resolution 1920x1080 --fixed-fps 30 --write-movie /tmp/film.avi -- --film=kaeufe
## --film: kaeufe (Knöpfe, Schmiede, viele Käufe schnell, neue Waffe, neuer Turm, Skills), sieg (Anführer fällt, Beute, nächste Ansage)
## oder echt (dasselbe in der richtigen Welt, dazu --regie --bot=1 --kaeufer=0 --stand={"welle":2,"schmiede":9} angeben)
## --ohne=wackeln,blitze schaltet Einstellungen ab. --takt schreibt am Ende die Rechenzeit je Bild (ohne Film). Dazu alles aus menuebild.gd.

var _maus: Polygon2D
var _uhr := 0.0
var _dauern: Array[float] = []

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	if arg.film == "echt":
		await _echt()
		quit()
		return
	var kaeufe: bool = arg.film == "kaeufe"
	arg.merge({"was": "stand" if kaeufe else "anzeige", "stock": "2", "welle": "2", "muenzen": "900" if kaeufe else "84", "punkte": "3" if kaeufe else "0", "schmiede": "3", "besiegt": "2" if kaeufe else "1", "lage": "pause"})
	Eingaben.anlegen()
	einstellungen.werte.name = "Tom"
	for aus: String in arg.get("ohne", "").split(",", false):
		einstellungen.werte[aus] = false
	_hintergrund()
	ebene.layer = 5
	root.add_child(ebene)
	_sitzung_stellen()
	await process_frame
	var oben := CanvasLayer.new()
	oben.layer = 90
	root.add_child(oben)
	_maus = Polygon2D.new()
	_maus.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 34), Vector2(8, 27), Vector2(14, 40), Vector2(20, 37), Vector2(14, 25), Vector2(25, 25)])
	_maus.color = Color.WHITE
	_maus.position = Vector2(960, 900)
	_maus.visible = kaeufe
	oben.add_child(_maus)
	if kaeufe:
		await _kaeufe()
	else:
		await _sieg()
	if arg.has("takt"):
		_dauern.sort()
		printerr("TAKT Bilder %d, Mitte %.2f ms, 99 von 100 unter %.2f ms, längstes %.2f ms" % [_dauern.size(), _dauern[_dauern.size() / 2], _dauern[_dauern.size() * 99 / 100], _dauern[-1]])
	quit()

func _process(_delta: float) -> bool:
	if arg.has("takt"):
		_dauern.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	return false

func _warte(s: float) -> void:
	await create_timer(s).timeout

func _maus_nach(ziel: Vector2, dauer := 0.35) -> void:
	var von := _maus.position
	var t := 0.0
	while t < dauer:
		await process_frame
		t += root.get_process_delta_time()
		_maus.position = von.lerp(ziel, smoothstep(0.0, 1.0, t / dauer))
		var e := InputEventMouseMotion.new()
		e.position = _maus.position
		e.global_position = e.position
		root.push_input(e)

func _klick(halten := 0.08) -> void:
	for an: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = an
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if an else 0
		e.position = _maus.position
		e.global_position = e.position
		root.push_input(e)
		await _warte(halten)

func _auf(c: Control) -> Vector2:
	return c.get_global_rect().get_center() + Vector2(30, 8)

func _kaeufe() -> void:
	var m: Control = await _stand_auf()
	var schmiede: Button = m._waffen.ausbau.knopf
	await _maus_nach(_auf(schmiede))
	await _warte(0.4)
	await _klick()
	await _warte(1.5)
	for i in 8: # so schnell, wie jemand klicken kann
		await _klick(0.055)
	await _warte(1.4)
	for k: Node in m._waffen._kacheln:
		if k.ware == "waffe:pistole":
			await _maus_nach(_auf(k))
	await _warte(0.25)
	await _klick()
	await _warte(2.8)
	await _maus_nach(_auf(m._reiter[1]))
	await _klick()
	await _warte(0.4)
	for k: Node in m._tuerme._kacheln:
		if k.ware == "turm:schuetzenturm":
			await _maus_nach(_auf(k))
	await _klick()
	await _warte(2.8)
	sitzung.team.d.muenzen = 3.0
	sitzung.team_geaendert.emit()
	await _maus_nach(_auf(m._tuerme.ausbau.knopf))
	await _klick()
	await _warte(1.2)
	await _maus_nach(_auf(m._reiter[3]))
	await _klick()
	await _warte(1.1)
	for id: String in ["schnelle_finger", "zwei_finger", "adleraugen"]:
		var o: Vector2 = m.karte._flaeche.global_position + m.karte._verschiebung() + m.karte._maler.lage.knoten[id].ort * m.karte._zoom
		await _maus_nach(o)
		await _klick()
		await _warte(0.75)
	await _warte(1.0)

func _stand_auf() -> Control:
	var m: Control = _aufbauen()
	sitzung._partie.rest = 900.0 # nichts soll dazwischenkommen
	await _warte(0.7)
	return m

func _sieg() -> void:
	_aufbauen()
	var p: RefCounted = sitzung._partie
	sitzung.team.d.welle = sitzung.team.wellen_zahl() - 1
	p.welle_starten()
	for i in 220:
		p.schritt(0.1)
		p.mauer = sitzung.team.mauer_max()
	for b: Brocken in p.brocken.duplicate():
		if not b.ist_anfuehrer():
			p.brocken.erase(b)
	p.kommen.clear()
	var boss: Brocken = p.brocken[0]
	boss.leben = boss.leben_max * 0.5
	await _warte(0.1)
	for k: Node in root.find_children("*", "Control", true, false): # die alten Ansagen der übersprungenen Welle weglassen
		if k.get_script() and str(k.get_script().resource_path).ends_with("ankuendigung.gd"):
			k._reihe.clear()
			k._jetzt = []
			k.visible = false
	await _warte(0.8)
	for i in 4:
		p._verletzen(boss, boss.leben_max * 0.1, 1, "schwach", boss.schwachpunkt())
		await _warte(0.35)
	p._verletzen(boss, boss.leben_max, 1, "schwach", boss.schwachpunkt())
	await _warte(6.5)

## Das ganze Spiel mit einem automatischen Spieler. Der Anführer kommt sofort und steht schon nahe an der Mauer.
func _echt() -> void:
	var spiel: Node = load("res://src/spiel.tscn").instantiate()
	root.add_child(spiel)
	while spiel.mauer == null:
		await process_frame
	var p: RefCounted = spiel.sitzung._partie
	p.welle_starten()
	while not p.brocken.any(func(b: Brocken) -> bool: return b.ist_anfuehrer()):
		p.schritt(0.5)
		for b: Brocken in p.brocken.duplicate():
			if not b.ist_anfuehrer():
				p.brocken.erase(b)
	p.kommen.clear()
	for b: Brocken in p.brocken:
		b.z = -46.0
		b.leben = b.leben_max * 0.45
	await _warte(float(arg.get("sekunden", "13")))
