extends SceneTree
## Prüft den Klang: jeden Namen aus docs/SCHNITTSTELLEN.md gibt es, klang.gd läuft ohne Fehler, Regler und Überblendung wirken.
## Aufruf: timeout 60 godot --headless --path . -s tests/klang_test.gd (Rückgabewert 0 oder 1)

const Klang := preload("res://src/klang/klang.gd")

class Einstellungen extends RefCounted:
	signal geaendert(name: String)
	var werte := {"laut_gesamt": 0.8, "laut_effekte": 0.9, "laut_musik": 0.6}
	func setzen(name: String, wert: Variant) -> void:
		werte[name] = wert
		geaendert.emit(name)

var _fehler := 0

func pruefe(ok: bool, text: String) -> void:
	if not ok:
		_fehler += 1
		print("FEHLER: ", text)

func _initialize() -> void:
	_lauf()

func _warte(sekunden: float) -> void:
	await create_timer(sekunden).timeout

func _namen() -> PackedStringArray:
	var text := FileAccess.get_file_as_string("res://docs/SCHNITTSTELLEN.md")
	var teil := text.get_slice("## Klangnamen", 1).get_slice("\n## ", 0).strip_edges()
	var aus: PackedStringArray = []
	for n in teil.split(","):
		aus.append(n.strip_edges())
	return aus

func _lauf() -> void:
	var einst := Einstellungen.new()
	var k: Node = Klang.new()
	root.add_child(k)
	k.einrichten(einst)
	var kamera := Camera3D.new()
	root.add_child(kamera)
	kamera.current = true
	await process_frame

	var namen := _namen()
	pruefe(namen.size() > 30, "Klangnamen in SCHNITTSTELLEN.md nicht gefunden")
	for n in namen:
		pruefe(Klang.TABELLE.has(n), "fehlt in der Tabelle: " + n)
		pruefe(k._toene.has(n) and k._toene[n].size() == Klang.TABELLE[n][0], "Dateien fehlen: " + n)
	for n: String in Klang.TABELLE:
		pruefe(n in namen, "steht nicht in SCHNITTSTELLEN.md: " + n)
		for ton: AudioStream in k._toene[n]:
			pruefe(ton.get_length() > 0.04 and ton.get_length() < 8.0, "Dauer von " + n)
			pruefe(not (ton is AudioStreamWAV and (ton.stereo or ton.mix_rate != 44100 or ton.loop_mode != AudioStreamWAV.LOOP_DISABLED)), "Format von " + n)

	# Alles auf einmal, flach und im Raum: nie mehr als 24 Stimmen, der gleiche Klang nicht doppelt
	for n in namen:
		k.spiele(n)
		k.spiele(n, Vector3(5, 0, -60), -3.0, 1.1)
	pruefe(k.klingen() <= 24 and k.klingen() > 8, "Stimmen: %d" % k.klingen())
	await _warte(0.2)
	for i in 60:
		k.spiele("treffer", Vector3(randf_range(-20, 20), -10, -100))
		k.spiele("muenze", null, -2.0, 1.0 + i * 0.01)
		await process_frame
	pruefe(k.klingen() <= 24, "Stimmen nach Dauerfeuer: %d" % k.klingen())
	var vorher: int = k._zuletzt.get("wurf", 0)
	await _warte(0.15)
	k.spiele("wurf", Vector3(0, 0, -500))
	pruefe(k._zuletzt.get("wurf", 0) == vorher, "Klang außer Hörweite wurde gespielt")
	k.spiele("bogen_spannen")
	k.spiele("bogen_schuss")
	pruefe(not k._flach.any(func(s: Dictionary) -> bool: return s.name == "bogen_spannen" and s.geber.playing), "Schuss beendet das Spannen nicht")

	# Musik: gleiche Länge, Schleifen auf dem Takt, Überblenden an derselben Stelle
	for n: String in ["titel", "pause", "welle", "anfuehrer"]:
		var m: AudioStreamOggVorbis = k._toene["musik:" + n][0]
		var schleife := m.beat_count * 60.0 / m.bpm
		pruefe(m.loop and absf(fmod(schleife + 0.001, Klang.TAKT)) < 0.01, "Schleife von " + n)
		pruefe(m.get_length() > schleife + 0.05, "Überhang von " + n)
	pruefe(not k._toene["musik:schluss"][0].loop, "Schlussstück läuft in Schleife")
	k.musik("titel")
	await _warte(0.4)
	k.musik("pause")
	await _warte(1.0)
	k.musik("welle")
	await _warte(0.3)
	pruefe(absf(k._spieler[0].get_playback_position() - k._spieler[1].get_playback_position()) < 0.05, "Pause und Welle laufen nicht im Takt")
	k.musik("anfuehrer")
	await _warte(1.3)
	pruefe(k._spieler.filter(func(g: AudioStreamPlayer) -> bool: return g.playing).size() == 1, "nach dem Überblenden läuft mehr als ein Stück")
	k.musik("schluss")
	k.umgebung(1.0)
	await _warte(0.3)
	k.umgebung(0.7)
	k.musik("")
	await _warte(2.6)
	pruefe(not k._spieler[0].playing and not k._spieler[1].playing, "Musik hört nicht auf")
	pruefe(k._umgebung.wind.playing and k._umgebung.dorf.playing, "Umgebung läuft nicht")

	# Regler wirken sofort
	einst.setzen("laut_musik", 0.0)
	pruefe(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musik")), "Musikregler auf 0 ist nicht stumm")
	einst.setzen("laut_gesamt", 0.5)
	pruefe(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.01, "Gesamtregler wirkt nicht")

	k.queue_free()
	kamera.queue_free()
	await _warte(0.2)
	print("Klangtest: %s (%d Namen)" % ["in Ordnung" if _fehler == 0 else "%d Fehler" % _fehler, namen.size()])
	quit(1 if _fehler else 0)
