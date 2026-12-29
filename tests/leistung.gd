extends "res://tests/film.gd"
## Misst, was eine Szene kostet. Aufruf: tests/leistung.sh, Szenen: leer, brocken60, hochbau
## --foto=DATEI.png speichert das letzte Bild, um zu sehen, was gemessen wurde.
## Mit Fenster: Zeichenaufrufe, Dreiecke, Objekte und Shader, die mitten im Spiel erst übersetzt werden (das ruckelt).
## Ohne Fenster: Rechenzeit je Bild auf dem Prozessor. Bildrate einer echten Grafikkarte misst das nicht.

const MISCHUNG := ["laeufer", "laeufer", "laeufer", "panzerling", "laeufer", "werfer"] ## dazu ein Anführer

var _misst := false
var _zuletzt := 0
var _werte := {"zeit": [], "aufrufe": [], "dreiecke": [], "objekte": [], "shader": []}
var _shader := 0
var _uhr := 0.0

func _process(delta: float) -> void:
	super(delta)
	var jetzt := Time.get_ticks_usec()
	if _misst:
		_werte.zeit.append((jetzt - _zuletzt) / 1000.0)
		_werte.aufrufe.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		_werte.dreiecke.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		_werte.objekte.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
		var s := _uebersetzt()
		_werte.shader.append(s - _shader)
		_shader = s
	_zuletzt = Time.get_ticks_usec()

## Pipelines, die beim Zeichnen fehlten. Vorgeladene zählen nicht mit.
func _uebersetzt() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)

func messen(name: String) -> void:
	_misst = false
	var b := {"szene": name, "bilder": _werte.zeit.size(), "knoten": get_tree().get_node_count(), "speicher_mb": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0)}
	for k: String in _werte:
		var l: Array = _werte[k].duplicate()
		l.sort()
		b[k] = {"mitte": snappedf(l[l.size() / 2], 0.01), "p95": snappedf(l[int(l.size() * 0.95)], 0.01), "max": snappedf(l[-1], 0.01)}
		if k == "shader":
			b[k] = l.reduce(func(a: int, x: int) -> int: return a + x, 0)
	printerr("LEISTUNG ", JSON.stringify(b))

func _spielen() -> void:
	while spiel.mauer == null or not spiel.mauer.is_inside_tree():
		await get_tree().process_frame
	mauer = spiel.mauer
	sitzung = spiel.sitzung
	partie = sitzung._partie
	partie.zufall.seed = 11
	mauer.spieler.bot = true
	mauer.spieler.eingabe.blick = Vector2(0.0, -0.22)
	await warte(1.0)
	dreht = true
	var szene := arg("szene", "leer")
	if szene == "brocken60":
		await _sechzig()
	await warte(1.0) # was beim ersten Bild übersetzt wird, zählt nicht
	_shader = _uebersetzt()
	_misst = true
	if szene == "hochbau":
		partie.phase = "pause"
		sitzung.kaufen("stockwerk")
		await warte(0.3)
		while partie.phase == "bau":
			await get_tree().process_frame
	elif szene == "brocken60":
		await _gefecht(float(arg("sekunden", "8")))
	else:
		await warte(float(arg("sekunden", "8")))
	messen(szene)
	if arg("foto", "") != "":
		get_viewport().get_texture().get_image().save_png(arg("foto", ""))
	get_tree().quit()

func _sechzig() -> void:
	for i in 59:
		brocken(MISCHUNG[i % MISCHUNG.size()], -28.0 - i * 1.75, 1e6)
	brocken("anfuehrer1", -70.0, 1e6)
	await get_tree().process_frame

## Zehn Treffer je Sekunde, jede halbe Sekunde stirbt einer und ein neuer kommt
func _gefecht(dauer: float) -> void:
	var tot := 0.0
	var ende := _t + dauer
	while _t < ende:
		await warte(0.1)
		var b: RefCounted = partie.brocken[randi() % (partie.brocken.size() - 1)]
		if b.ist_anfuehrer():
			continue
		tot += 0.1
		if tot >= 0.5:
			tot = 0.0
			b.leben = 0.1
			brocken(MISCHUNG[randi() % MISCHUNG.size()], -110.0)
		treffen(b, randf() < 0.3)
