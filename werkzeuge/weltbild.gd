extends SceneTree
## Macht ein Bild der Welt, um sie zu beurteilen, und zählt Zeichenaufrufe und Dreiecke.
## Aufruf: xvfb-run -a godot --path . --audio-driver Dummy -s werkzeuge/weltbild.gd --windowed --resolution 1600x900 -- --bild=/tmp/x.png
## [--kamera=x,y,z,zx,zy,zz oder feld, titel] [--fov=78] [--stock=1] [--stimmung=1] [--grafik=1] [--loch=X] [--schluss=0..1] [--ereignis=welle,hochbau --warten=Sekunden] [--brocken]

const Welt := preload("res://src/oberflaeche/welt/welt.gd")
const Bau := preload("res://src/oberflaeche/figuren/brocken_bau.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")
var arg := {}

class Einstellungen extends RefCounted:
	signal geaendert(name: String)
	var werte := {"grafik": 1}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	var e := Einstellungen.new()
	e.werte.grafik = int(arg.get("grafik", "1"))
	var w := Welt.new()
	root.add_child(w)
	var t := Time.get_ticks_msec()
	w.einrichten(null, e)
	print("Aufbau: %d ms" % (Time.get_ticks_msec() - t))
	w.stock_setzen(int(arg.get("stock", "1")))
	w.stimmung_setzen(float(arg.get("stimmung", "1")))
	var k := Camera3D.new()
	k.fov = float(arg.get("fov", "78"))
	root.add_child(k)
	k.make_current()
	var wo: String = arg.get("kamera", "feld")
	if wo == "titel":
		k.transform = w.titel_kamera()
	else:
		var z: PackedFloat64Array = (("0,1.7,2.6,0,-6,-40") if wo == "feld" else wo).split_floats(",")
		k.look_at_from_position(Vector3(z[0], z[1], z[2]), Vector3(z[3], z[4], z[5]))
	if arg.has("brocken"):
		for b: Array in [["laeufer", -9, -42], ["laeufer", 6, -60], ["panzerling", -3, -78], ["laeufer", 12, -95], ["werfer", 9, -62], ["laeufer", -14, -120], ["laeufer", 3, -138], ["laeufer", -4, -34], ["anfuehrer1", -16, -100], ["laeufer", 2, -24], ["panzerling", 16, -130]]:
			var m := Bau.bauen(b[0])
			m.position = Vector3(b[1], Gelaende.boden(b[1], b[2], -w.unten.position.y), b[2])
			root.add_child(m)
	# Ereignisse erst, wenn die Welt im Baum hängt
	await process_frame
	if arg.has("loch"):
		w._ereignis("durchbruch", [float(arg.loch)])
	if arg.has("ereignis"):
		w._ereignis(arg.ereignis, [int(arg.get("stock", "1")) + 1, 0, 0])
	if arg.has("schluss"):
		w.fahrt.stellen(k, k.transform, float(arg.schluss))
	if arg.has("warten"):
		# Beim Warten nicht zeichnen, das spart ohne Grafikkarte viel Zeit. Die Shader-Zeit steht dabei still.
		await process_frame
		RenderingServer.render_loop_enabled = false
		var rest := float(arg.warten)
		while rest > 0.0:
			await process_frame
			rest -= root.get_process_delta_time()
		RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	print("Zeichenaufrufe %d, Dreiecke %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	root.get_texture().get_image().save_png(arg.get("bild", "/tmp/welt.png"))
	# Sofort nach dem Start beendet, bleibt Godot hier manchmal beim Übersetzen der Shader hängen
	RenderingServer.render_loop_enabled = false
	await create_timer(2.0).timeout
	quit()
