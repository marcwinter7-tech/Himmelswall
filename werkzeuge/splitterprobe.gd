extends SceneTree
## Misst, ob der sichtbare Splitter dort bleibt, wo die Regeln die Schwachstelle treffen.
## Zeichnet nur den Splitter mit dem echten Bewegungs-Shader der Art, von vorn und von der Seite, und vergleicht
## seinen Schwerpunkt in jedem Bild mit Brocken.schwachpunkt(). Dabei läuft er, wird getroffen, taumelt und schlägt zu.
## Aufruf: xvfb-run -a godot --path . --fixed-fps 30 -s werkzeuge/splitterprobe.gd -- --art=laeufer [--grenze=0.3]
## Schreibt SPLITTER {...} und endet mit Rückgabe 1, wenn er nach dem Auftauchen weiter als die Grenze (Meter) abweicht.

const Werte := preload("res://src/daten/werte.gd")
const Brocken := preload("res://src/logik/brocken.gd")
const Figur := preload("res://src/oberflaeche/kampf/brockenfigur.gd")
const Arten := preload("res://src/oberflaeche/kampf/bewegung/arten.gd")
const PUNKTE := 256

var arg := {}
var art := "laeufer"
var b: Brocken
var figur: Figur
var zeit := 0.0
var sicht: Array[SubViewport] = []
var augen: Array[Camera3D] = []
var feld := 3.0
var summe := 0.0 ## für die mittlere Abweichung nach dem Auftauchen
var gezaehlt := 0
var mittel := Vector3.ZERO
var weit := {"auftauchen": 0.0, "laufen": 0.0, "mauer": 0.0}
var wo := {}
var bilder := 0
var ohne := 0
var _naechster := 1.6
var _zahl := 0
var _sprung := 1e9
var _da := 1.5 ## ab dann ist er aufgetaucht

func _initialize() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	art = arg.get("art", "laeufer")
	seed(int(arg.get("saat", "3")))
	var w: Dictionary = Werte.BROCKEN[art]
	feld = float(w.schwach[3]) * 4.0 + 1.5
	# Nur der Splitter wird gezeichnet, alles andere fällt aus dem Bild. Die Bewegung ist die echte der Art.
	if Arten.fuer(art).FIGUR == Arten.Alt.FIGUR:
		print("SPLITTER: Die Art %s bewegt sich noch auf die alte Weise, die Probe misst nur Arten mit eigener Bewegung." % art)
		quit(2)
		return
	var pfad: String = (Arten.fuer(art).FIGUR as Shader).resource_path.replace(".gdshader", ".gdshaderinc")
	var probe := Shader.new()
	probe.code = "shader_type spatial;\nrender_mode unshaded;\n#include \"%s\"\nvoid vertex() {\n\tfloat teil = UV2.x;\n\tbewegen(UV2, VERTEX, NORMAL);\n\tif (int(teil + 0.5) != 7) VERTEX = vec3(0.0, -9999.0, 0.0);\n}\nvoid fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }\n" % pfad
	var stoff := ShaderMaterial.new()
	stoff.shader = probe
	b = Brocken.new()
	b.id = 1
	b.art = art
	b.leben = 1e9
	b.leben_max = 1e9
	b.schaden = w.schaden
	b.start_x = 14.0
	b.ziel_x = -9.0
	b.phase = 1.0
	b.z = -Werte.LAUFWEG
	b.einordnen(17.0)
	figur = Figur.new()
	root.add_child(figur)
	figur.einrichten(b, true)
	_da = figur.bewegung.auftauch_dauer + 0.25
	figur.figur.material_override = stoff
	figur.figur.extra_cull_margin = 9999.0
	for i in 2:
		var v := SubViewport.new()
		v.size = Vector2i(PUNKTE, PUNKTE)
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		v.transparent_bg = false
		root.add_child(v)
		var k := Camera3D.new()
		k.projection = Camera3D.PROJECTION_ORTHOGONAL
		k.size = feld
		k.near = 0.1
		k.far = 60.0
		v.add_child(k)
		sicht.append(v)
		augen.append(k)

func _process(delta: float) -> bool:
	if figur == null:
		return false
	# Regeln wie in partie.gd: laufen bis zur Mauer, dort stehen und zuschlagen
	zeit += delta
	if zeit > 9.0 and zeit < 9.1:
		b.z = b.stand_z() - 6.0 # die lange Strecke abkürzen
		_sprung = zeit
	if b.z < b.stand_z():
		b.z = minf(b.z + Werte.BROCKEN[art].tempo * delta, b.stand_z())
	b.steht = b.z >= b.stand_z() - 0.01
	b.einordnen(17.0)
	if zeit > _naechster:
		_naechster = zeit + randf_range(0.25, 0.9)
		_zahl += 1
		var von := Vector3(randf_range(-30.0, 30.0), 1.7, 2.6) if _zahl % 5 != 0 else b.mitte() + Vector3(randf_range(-3, 3), -1, randf_range(-3, 3))
		figur.treffer(["treffer", "schwach", "treffer", "explosion", "schwach", "front"][_zahl % 6], von)
	var ziel := b.schwachpunkt()
	augen[0].global_transform = Transform3D(Basis.IDENTITY, ziel + Vector3(0, 0, 20))
	augen[1].global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0), ziel + Vector3(20, 0, 0))
	# Nach dem Sprung dreht die Figur weich in die neue Richtung nach, im Spiel springt niemand: diese Bilder zählen nicht
	_messen.call_deferred(ziel, zeit if zeit < _sprung or zeit > _sprung + 1.3 else -1.0)
	if zeit >= float(arg.get("dauer", "22")):
		var grenze := float(arg.get("grenze", str(float(Werte.BROCKEN[art].schwach[3]) * 0.45)))
		var schlimm: float = maxf(weit.laufen, weit.mauer)
		print("SPLITTER ", JSON.stringify({"art": art, "bilder": bilder, "ohne_splitter_im_bild": ohne, "mittlere_abweichung_m": snappedf(summe / maxi(gezaehlt, 1), 0.001), "mittlere_lage": str((mittel / maxi(gezaehlt, 1)).snapped(Vector3.ONE * 0.001)),
			"weiteste_abweichung_m": {"beim_auftauchen": snappedf(weit.auftauchen, 0.001), "laufen_und_treffer": snappedf(weit.laufen, 0.001), "an_der_mauer": snappedf(weit.mauer, 0.001)},
			"dort": wo, "grenze_m": grenze, "trefferkugel_m": Werte.BROCKEN[art].schwach[3], "gut": schlimm <= grenze}))
		quit(0 if schlimm <= grenze else 1)
		return true
	return false

## Schwerpunkt des Splitters in beiden Ansichten, als Abstand zum Punkt der Regeln (Meter)
func _messen(ziel: Vector3, wann: float) -> void:
	await RenderingServer.frame_post_draw
	var ab := Vector3.ZERO
	for i in 2:
		var bild := sicht[i].get_texture().get_image()
		var daten := bild.get_data()
		var stufe := daten.size() / (PUNKTE * PUNKTE)
		var sx := 0.0
		var sy := 0.0
		var n := 0
		for y in PUNKTE:
			for x in PUNKTE:
				var o := (y * PUNKTE + x) * stufe
				if daten[o] > 200 and daten[o + 1] < 60 and daten[o + 2] > 200:
					sx += x
					sy += y
					n += 1
		if n == 0:
			if wann > _da:
				ohne += 1
				weit["laufen" if not b.steht else "mauer"] = 99.0
			return
		var m := feld / PUNKTE
		var dx := (sx / n - PUNKTE / 2.0 + 0.5) * m
		var dy := -(sy / n - PUNKTE / 2.0 + 0.5) * m
		if i == 0:
			ab.x = dx
			ab.y = dy
		else:
			ab.z = -dx
	bilder += 1
	if wann < 0.0:
		return
	var phase := "auftauchen" if wann < _da else ("mauer" if b.steht else "laufen")
	if ab.length() > weit[phase]:
		weit[phase] = ab.length()
		wo[phase] = str(ab.snapped(Vector3.ONE * 0.01))
	if wann >= _da:
		summe += ab.length()
		mittel += ab
		gezaehlt += 1
