extends SceneTree
## Nimmt den Hochbau als Film auf, ohne Partie: nur Welt und Kamera. Zum Beurteilen von Ablauf, Kamera und Timing.
## Aufruf: xvfb-run -a godot --path . --audio-driver Dummy --write-movie /tmp/bau.avi --fixed-fps 30 -s werkzeuge/hochbaufilm.gd --windowed --resolution 1280x720 -- [--stock=1] [--grafik=1]
##   [--ich]  aus der Ich-Ansicht statt mit der Filmkamera, [--kamera=x,y,z,zx,zy,zz --fov=50] feste Kamera an der Mauer     [--vorlauf=1.0] [--nachlauf=1.0] Sekunden davor und danach
##   [--von=3.0 --bis=6.0]  nur diesen Ausschnitt zeichnen (davor wird nichts gezeichnet, das spart ohne Grafikkarte viel Zeit)
##   [--klang]  mit Klang und Musik, sobald das Klangpaket im Zweig ist
##   [--bilder=ORDNER --bei=1.0,2.5]  statt eines Films Einzelbilder zu diesen Sekunden (dann ohne --write-movie)
##   [--gross]  erzwingt die Sonderfassung (sonst nur beim Wechsel der Umgebung), [--wahl=0,1,2,0,1,0]  Fassung der Kamera je Einstellung,
##   [--muster=atem|links|treppe|rechts|zange|wellen]  Reihenfolge der Welle
## Danach: ffmpeg -i /tmp/bau.avi -c:v libx264 -pix_fmt yuv420p -crf 20 bau.mp4

const Welt := preload("res://src/oberflaeche/welt/welt.gd")
const Ausgang := preload("res://src/ausgang.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")
var arg := {}

class Einstellungen extends RefCounted:
	signal geaendert(name: String)
	var werte := {"grafik": 1, "wackeln": 1.0, "blitze": true}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	if arg.has("gross"):
		Plan.pruef["gross"] = true
	if arg.has("wahl"):
		Plan.pruef["wahl"] = Array(arg.wahl.split(",")).map(func(t: String) -> int: return int(t))
	if arg.has("muster"):
		Plan.pruef["muster"] = arg.muster
	var e := Einstellungen.new()
	e.werte.grafik = int(arg.get("grafik", "1"))
	var w := Welt.new()
	root.add_child(w)
	w.einrichten(null, e)
	var stock := int(arg.get("stock", "1"))
	w.stock_setzen(stock)
	var k := Camera3D.new()
	k.fov = 78.0
	k.far = 4000.0
	root.add_child(k)
	k.make_current()
	k.look_at_from_position(Vector3(0.0, 1.7, 2.6), Vector3(0.0, 0.5, -40.0))
	w.beben.connect(func(staerke: float, dauer: float) -> void: _wackeln(k, staerke, dauer))
	await process_frame
	var von := float(arg.get("von", "0"))
	var bis := float(arg.get("bis", "1e9"))
	var zeit := -float(arg.get("vorlauf", "1.0"))
	var fertig := [false]
	var los := false
	var bei := Array(arg.get("bei", "").split(",", false)).map(func(t: String) -> float: return float(t))
	while true:
		# Ohne Grafikkarte kostet jedes gezeichnete Bild viel: außerhalb des Ausschnitts nicht zeichnen. Braucht --fixed-fps.
		RenderingServer.render_loop_enabled = (zeit >= von - 0.2 and zeit <= bis) or arg.has("zeiten")
		if arg.has("bei"): # Einzelbilder statt Film: nur kurz vor jedem Bild zeichnen
			RenderingServer.render_loop_enabled = not bei.is_empty() and zeit >= bei[0] - 0.12
			if not bei.is_empty() and zeit >= bei[0]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/b_%05.2f.png" % [arg.get("bilder", "/tmp"), bei.pop_front()])
			if bei.is_empty():
				break
		if zeit >= 0.0 and not los:
			los = true
			_vorher = [_uebersetzt(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), _uebersetzt(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)]
			var vorher := Time.get_ticks_usec()
			w._ereignis("hochbau", [stock + 1])
			print("FILM Start in %.2f ms, %d Quader, Muster %s, Fassungen %s%s" % [(Time.get_ticks_usec() - vorher) / 1000.0, w.bau.quader, w.bau.plan.muster, w.bau.plan.wahl, ", Sonderfassung" if w.bau.plan.gross else ""])
			_film(w, k, fertig)
			if arg.has("klang") and ResourceLoader.exists("res://src/klang/hochbauklang.gd"): # mit Klang und Musik (Paket Klang)
				var klang: Node = (load("res://src/klang/klang.gd") as GDScript).new()
				root.add_child(klang)
				klang.einrichten(e)
				klang.umgebung(1.0)
				klang.hochbau().starten(w.bau.plan, func() -> float: return w.bau.zeit)
		if (fertig[0] and zeit > float(arg.get("nachlauf", "1.0")) + _ende) or zeit > bis:
			break
		await process_frame
		zeit += root.get_process_delta_time()
		if arg.has("zeiten"): # echte Dauer jedes Bildes: Ausreißer zeigen, wo beim ersten Zeichnen noch etwas übersetzt wird
			var jetzt := Time.get_ticks_usec()
			if _letzt > 0 and zeit > -0.5:
				_dauern.append([zeit, (jetzt - _letzt) / 1000.0])
			_letzt = jetzt
			var s := [_uebersetzt(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), _uebersetzt(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)]
			if los and s != _stand:
				print("BILDZEIT bei %.2f s neu übersetzt: %d beim Zeichnen, %d beim ersten Zeigen" % [zeit, s[0] - _stand[0], s[1] - _stand[1]])
			_stand = s
		if fertig[0] and _ende == 0.0:
			_ende = zeit
	if arg.has("zeiten"):
		print("BILDZEIT Shader erst im Film übersetzt: %d beim Zeichnen (ruckelt), %d beim ersten Zeigen (im Hintergrund)" % [_uebersetzt(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) - _vorher[0], _uebersetzt(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) - _vorher[1]])
		var ms: Array = _dauern.map(func(d: Array) -> float: return d[1])
		ms.sort()
		var mitte: float = ms[ms.size() / 2]
		print("BILDZEIT Mitte %.1f ms, längstes %.1f ms, %d Bilder" % [mitte, ms[-1], ms.size()])
		for d: Array in _dauern:
			if d[1] > mitte * 2.5:
				print("BILDZEIT Ausreißer bei %.2f s: %.1f ms" % d)
	RenderingServer.render_loop_enabled = false
	print("FILM fertig nach %.2f s" % zeit)
	Ausgang.gehen(self) # nie quit(): ohne Grafikkarte bleibt Godot beim Beenden sonst öfter hängen

var _ende := 0.0
var _letzt := 0
var _dauern: Array = []
var _vorher := [0, 0]
var _stand := [0, 0]

func _uebersetzt(was: RenderingServer.RenderingInfo) -> int:
	return RenderingServer.get_rendering_info(was)

func _film(w: Node3D, k: Camera3D, fertig: Array) -> void:
	if arg.has("kamera"): # feste Kamera, die an der Mauer hängt: x,y,z,zielx,ziely,zielz in Metern über dem Mauerfuß
		var z: PackedFloat64Array = arg.kamera.split_floats(",")
		k.reparent(w.unten)
		k.position = Vector3(z[0], z[1], z[2])
		k.basis = Basis.looking_at(Vector3(z[3], z[4], z[5]) - k.position)
		k.fov = float(arg.get("fov", "50"))
		await w.bau.fertig
	elif arg.has("ich"):
		await w.bau.fertig
	else:
		await w.hochbaubild(k)
	fertig[0] = true

func _wackeln(k: Camera3D, staerke: float, dauer: float) -> void:
	if not arg.has("ich"):
		return
	var t := create_tween()
	t.tween_method(func(x: float) -> void:
		k.h_offset = sin(x * 71.0) * 0.02 * staerke * (1.0 - x)
		k.v_offset = sin(x * 93.0) * 0.03 * staerke * (1.0 - x), 0.0, 1.0, dauer)
