extends RefCounted
## Beendet das Programm sicher. Godot bleibt beim Beenden manchmal für immer hängen, wenn im Hintergrund noch Shader übersetzt
## werden, zum Beispiel kurz nach dem ersten Auftauchen neuer Brocken. Das Fenster ist dann schon weg, und ein eigener Faden
## beendet das Programm nach kurzer Zeit hart. Wer das hier ruft, hat alles gespeichert.

const GEDULD := 3000 ## Millisekunden, normal dauert es keine halbe Sekunde

static var _waechter: Thread

static func gehen(baum: SceneTree) -> void:
	if DisplayServer.get_name() != "headless":
		AudioServer.set_bus_mute(0, true)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		_waechter = Thread.new()
		_waechter.start(func() -> void:
			OS.delay_msec(GEDULD)
			OS.kill(OS.get_process_id()))
	baum.quit()
