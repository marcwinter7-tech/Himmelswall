extends SceneTree
## Stellt Modelle nebeneinander und macht ein Bild, um sie zu beurteilen.
## Aufruf: xvfb-run -a godot --path . -s werkzeuge/schaukasten.gd --resolution 1600x900 -- --bild=/tmp/x.png --namen=laeufer,werfer --abstand=3 --kamera=0,3,8,0,1,0 [--dreh=30] [--gang=1] [--wert=hieb:0.5]
## Arten mit eigener Bewegung haben Werte aus vier Zahlen: --wert=tat:0.5/1/0/1 (Namen in assets/shader/brocken/kern.gdshaderinc).
## Bewegte Bilder macht werkzeuge/brockenbuehne.gd.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Bau := preload("res://src/oberflaeche/figuren/brocken_bau.gd")
const Arten := preload("res://src/oberflaeche/kampf/bewegung/arten.gd")
var arg := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	var welt := Node3D.new()
	root.add_child(welt)
	var u := WorldEnvironment.new()
	u.environment = Environment.new()
	u.environment.background_mode = Environment.BG_COLOR
	u.environment.background_color = Color("#9cc7e8")
	u.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.environment.ambient_light_color = Color("#8f9be0")
	u.environment.ambient_light_energy = 0.5
	u.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	u.environment.tonemap_exposure = 1.0
	welt.add_child(u)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-46, 38, 0)
	l.light_color = Color("#fff0d0")
	l.light_energy = 1.7
	l.shadow_enabled = true
	welt.add_child(l)
	var b := MeshInstance3D.new()
	b.mesh = PlaneMesh.new()
	b.mesh.size = Vector2(200, 200)
	var bs := StandardMaterial3D.new()
	bs.albedo_color = Color("#7fae5a")
	b.material_override = bs
	welt.add_child(b)
	var namen: PackedStringArray = arg.namen.split(",")
	var ab := float(arg.get("abstand", "3"))
	for i in namen.size():
		var m: MeshInstance3D
		if Bau.GELENKE.has(namen[i]) or Arten.BEWEGUNG.has(namen[i]):
			m = Bau.bauen(namen[i])
			if Arten.fuer(namen[i]).FIGUR == Arten.Alt.FIGUR:
				m.set_instance_shader_parameter("gang", float(arg.get("gang", "0")))
				m.set_instance_shader_parameter("takt", 1.2)
			else:
				m.set_instance_shader_parameter("lauf", Vector4(1.2, float(arg.get("gang", "0")), 0.0, 0.5))
		else:
			m = Modelle.ding(namen[i], null, Vector3.ZERO, 0, 1, Modelle.stoff(Color.WHITE, arg.has("umriss")))
		for w: String in arg.get("wert", "").split(",", false):
			var z := w.get_slice(":", 1).split_floats("/")
			m.set_instance_shader_parameter(w.get_slice(":", 0), Vector4(z[0], z[1], z[2], z[3]) if z.size() == 4 else z[0])
		m.position.x = (i - (namen.size() - 1) / 2.0) * ab
		m.rotation_degrees.y = float(arg.get("dreh", "0"))
		welt.add_child(m)
	var k := Camera3D.new()
	var z: PackedFloat64Array = arg.get("kamera", "0,3,8,0,1,0").split_floats(",")
	k.fov = float(arg.get("fov", "45"))
	welt.add_child(k)
	k.look_at_from_position(Vector3(z[0], z[1], z[2]), Vector3(z[3], z[4], z[5]))
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(arg.bild)
	quit()
