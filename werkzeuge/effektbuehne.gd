extends "res://werkzeuge/brockenbuehne.gd"
## Bühne für Treffer- und Tod-Effekte: das echte Kampfbild, feste Reihenfolge, gleicher Zufall. Für Vergleiche alt gegen neu.
## Aufruf wie werkzeuge/brockenbuehne.gd, dazu:
##   --szene=treffer --art=ART  aus der Nähe: Treffer, Treffer vorn, Schwachstelle, dann drei Arten zu sterben
##   --szene=riese --art=ART    ein Anführer: Treffer, Platte bricht, Tod
##   --szene=welle              gemischte Welle von der Mauer aus, einer nach dem anderen fällt
##   --szene=einschlag          ein geworfener Lehmbrocken klatscht auf den Laufweg
##   --szene=sturm --zahl=60    viele Brocken, viele Treffer, laufend Tote: misst die Leistung (ohne --fixed-fps)
##   --ab=2 --bis=3 --takt=4    nur diesen Zeitraum und nur jedes vierte Bild zeichnen und ablegen (schnelle Probe)

const MISCHUNG := ["laeufer", "panzerling", "laeufer", "werfer"]

var _steht := false
var _zeigen := true
var _lauf := 0

func _initialize() -> void:
	await super()
	match arg.get("szene", ""):
		"treffer": _szene_treffer()
		"riese": _szene_riese()
		"welle": _szene_welle()
		"einschlag": _szene_einschlag()
		"sturm": _szene_sturm()
	_ablauf.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

func _process(delta: float) -> bool:
	if arg.get("szene", "") == "sturm" and zeit > 0.0:
		_messen()
	elif arg.has("bilder"):
		# Was niemand sieht, wird nicht gezeichnet. Geht nur mit --fixed-fps, die Effekte hängen an der Uhr des Spiels.
		_lauf += 1
		_zeigen = zeit < 0.35 or zeit >= float(arg.get("ab", "0")) and zeit <= float(arg.get("bis", "999")) and _lauf % int(arg.get("takt", "1")) == 0
		RenderingServer.render_loop_enabled = _zeigen
	return super(delta)

func _bewegen(b: Brocken, delta: float) -> void:
	if not _steht:
		super(b, delta)

func _knipsen() -> void:
	if _zeigen and zeit >= float(arg.get("ab", "0")):
		await super()

func _stellen(von: Vector3, nach: Vector3, fov := 50.0) -> void:
	kamera.fov = fov
	kamera.position = von
	kamera.look_at(nach)

func _szene_treffer() -> void:
	var art: String = arg.get("art", "laeufer")
	var gr := float(Werte.BROCKEN[art].koerper[0][3]) / 1.25
	var d := []
	_dann(0.1, func() -> void:
		for i in 3:
			var x := 6.0 + (i - 1) * 4.2 * gr
			var b := _neu(art, x, x, -58.0)
			b.wurf = 0.0
			b.leben *= 4.0 # hält alle gezeigten Treffer aus
			b.leben_max *= 4.0
			d.append(b)
		_steht = true # auf der Stelle, damit die Kamera nah dran bleiben kann
		var m := Vector3(6.0, Gelaende.boden(6.0, -58.0, sitzung.hoehe()), -58.0)
		_stellen(m + Vector3(0.6 * gr, 2.7 * gr, 9.5 * gr), m + Vector3(0, 1.5 * gr, 0), 48.0))
	_dann(0.9, func() -> void: _treffen(d[1], "treffer", 7.0))
	_dann(1.5, func() -> void: _treffen(d[1], "treffer", 12.0))
	_dann(2.1, func() -> void: _treffen(d[1], "front", 4.0))
	_dann(2.7, func() -> void: _treffen(d[1], "schwach", 14.0))
	_dann(3.8, func() -> void: _treffen(d[1], "treffer", 999.0))
	_dann(5.4, func() -> void: _treffen(d[0], "schwach", 999.0))
	_dann(7.0, func() -> void:
		sitzung.ereignis.emit("explosion", [d[2].mitte(), 3.0])
		_treffen(d[2], "explosion", 999.0))
	arg["dauer"] = arg.get("dauer", "9.4")

func _szene_riese() -> void:
	var art: String = arg.get("art", "anfuehrer3")
	var gr := float(Werte.BROCKEN[art].koerper[0][3]) / 4.4
	var h := [null]
	_dann(0.1, func() -> void:
		h[0] = _neu(art, 0.0, 0.0, -46.0)
		h[0].wurf = 0.0
		var m := Vector3(0.0, Gelaende.boden(0.0, -40.0, sitzung.hoehe()), -40.0)
		_stellen(m + Vector3(5.0, 7.0, 25.0) * gr, m + Vector3(0, 6.5 * gr, 0), 60.0))
	_dann(0.9, func() -> void: _treffen(h[0], "treffer", 12.0))
	_dann(1.4, func() -> void: _treffen(h[0], "schwach", 24.0))
	_dann(2.0, func() -> void: _treffen(h[0], "treffer", h[0].leben - h[0].leben_max * 0.49))
	_dann(3.8, func() -> void: _treffen(h[0], "schwach", 24.0))
	_dann(4.8, func() -> void: _treffen(h[0], "schwach", 9999.0))
	arg["dauer"] = arg.get("dauer", "9.5")

func _szene_welle() -> void:
	_stellen(Vector3(0.0, 2.6, -0.4), Vector3(0.0, -11.0, -30.0), 70.0)
	for i in 14:
		var x := _zufall.randf_range(-20.0, 20.0)
		var b := _neu(MISCHUNG[i % 4], x, x * 0.5, -22.0 - i * 6.0, _zufall.randf() * TAU)
		b.wurf = 0.0
	for i in 24:
		_dann(0.5 + i * 0.4, func() -> void:
			var vorn: Brocken = null
			for b: Brocken in sitzung.brocken.values():
				if vorn == null or b.z > vorn.z:
					vorn = b
			if vorn:
				_pfeil(vorn, "schwach" if i % 3 == 1 else "treffer", 24.0))
	arg["dauer"] = arg.get("dauer", "10")

func _szene_einschlag() -> void:
	_stellen(Vector3(-6.0, 2.6, 9.0), Vector3(0.5, 0.6, 2.5), 55.0)
	_dann(0.2, func() -> void: sitzung.ereignis.emit("wurf", [0, Vector3(4, -12, -60), Vector3(0.0, 0.0, 4.0)]))
	_dann(0.2 + Werte.WURF_FLUG, func() -> void: sitzung.ereignis.emit("einschlag", [Vector3(0.0, 0.0, 4.0)]))
	arg["dauer"] = arg.get("dauer", "5")

## Schlimmster Fall: 60 Brocken, 12 Treffer und 2 Tote je Sekunde, wer fällt, kommt sofort nach
func _szene_sturm() -> void:
	_stellen(AUGE, Vector3(0.0, -13.0, -38.0), 66.0)
	var zahl := int(arg.get("zahl", "60"))
	var neu := func(z: float) -> void:
		var x := _zufall.randf_range(-30.0, 30.0)
		var b := _neu(MISCHUNG[_id % 4], x, x * 0.4, z, _zufall.randf() * TAU)
		b.leben = 1e6
		b.leben_max = 1e6
		b.wurf = 0.0
	for i in zahl:
		neu.call(-14.0 - 90.0 * i / zahl)
	for i in 240:
		_dann(1.0 + i / 12.0, func() -> void:
			var alle: Array = sitzung.brocken.values()
			var b: Brocken = alle[_zufall.randi() % alle.size()]
			_treffen(b, "schwach" if i % 4 == 0 else "treffer", 9e6 if i % 6 == 0 else 12.0)
			if i % 6 == 0:
				neu.call(-14.0 - 90.0 * _zufall.randf()))
	Engine.max_fps = 0
	arg["dauer"] = arg.get("dauer", "12")
