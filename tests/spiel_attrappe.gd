extends Node3D
## Steht im Update-Test anstelle des Spiels in den neuen Fassungen: sagt, wer es ist, und stürzt auf Wunsch ab.
## printerr statt print, weil das auch vor einem Absturz noch ankommt.

const Nachschub := preload("res://src/update/nachschub.gd")
const Version := preload("res://src/update/version.gd")

func _ready() -> void:
	printerr("SPIEL nr=%d neuling=%s" % [Version.lesen().nr, FileAccess.get_file_as_string("res://assets/neuling/gruss.txt") if FileAccess.file_exists("res://assets/neuling/gruss.txt") else "-"])
	if load("res://assets/modelle/brocken.glb") == null:
		printerr("MODELL FEHLT")
	if FileAccess.file_exists("res://assets/neuling/absturz.txt"):
		OS.kill(OS.get_process_id())
	var n := Nachschub.new()
	n.einrichten(func() -> bool: return "--spielt" in OS.get_cmdline_user_args())
	n.hinweis.connect(func(t: String) -> void: printerr("HINWEIS " + t))
	add_child(n)
