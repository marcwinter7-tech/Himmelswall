extends SceneTree
## Packt Dateien zu einem Paket. Aufruf: godot --headless -s pakete_packen.gd -- LISTE.json ZIEL.pck
## LISTE.json: [["src/spiel.gdc", "/pfad/zur/datei"], ...] in fester Reihenfolge, damit gleicher Inhalt das gleiche Paket ergibt.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var p := PCKPacker.new()
	var gut := p.pck_start(a[1]) == OK
	for x: Array in JSON.parse_string(FileAccess.get_file_as_string(a[0])):
		gut = gut and p.add_file("res://" + x[0], x[1]) == OK
	gut = gut and p.flush() == OK
	quit(0 if gut else 1)
