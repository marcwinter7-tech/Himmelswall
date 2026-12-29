extends SceneTree
## Kleiner Läufer für Einheitentests: ruft in jeder Datei alle Funktionen auf, die mit "test_" beginnen.
## Aufruf: godot --headless --path . -s tests/laeufer.gd [-- zahlen wellen] (ohne Namen: alle aus tests/einheiten)

const Pruefung := preload("res://tests/pruefung.gd")

func _initialize() -> void:
	Engine.max_fps = 120
	var namen := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	if namen.is_empty():
		for f in DirAccess.get_files_at("res://tests/einheiten"):
			if f.ends_with(".gd"):
				namen.append(f.get_basename())
	var fehler := 0
	var zahl := 0
	for name in namen:
		var s: GDScript = load("res://tests/einheiten/%s.gd" % name)
		if s == null or not s.can_instantiate():
			print("FEHLER %s: Datei lässt sich nicht laden" % name)
			fehler += 1
			continue
		for m: Dictionary in s.get_script_method_list():
			if not m.name.begins_with("test_"):
				continue
			var t: Pruefung = s.new()
			t.baum = self
			await t.call(m.name)
			if t.zahl == 0:
				t.fehler.append("hat nichts geprüft")
			zahl += t.zahl
			for f: String in t.fehler:
				print("FEHLER %s.%s: %s" % [name, m.name, f])
			fehler += t.fehler.size()
	print("EINHEITEN %s: %d Prüfungen, %d Fehler" % [", ".join(namen), zahl, fehler])
	quit(1 if fehler > 0 else 0)
