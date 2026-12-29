extends SceneTree
## Prüft den Klang: jeden Namen aus docs/SCHNITTSTELLEN.md gibt es, klang.gd läuft ohne Fehler, Regler und Überblendung wirken.
## Aufruf: timeout 60 godot --headless --path . -s tests/klang_test.gd (Rückgabewert 0 oder 1)

const Klang := preload("res://src/klang/klang.gd")
const Regie := preload("res://src/klang/klangregie.gd")
const Brocken := preload("res://src/logik/brocken.gd")

class Einstellungen extends RefCounted:
	signal geaendert(name: String)
	var werte := {"laut_gesamt": 0.8, "laut_effekte": 0.9, "laut_musik": 0.6}
	func setzen(name: String, wert: Variant) -> void:
		werte[name] = wert
		geaendert.emit(name)

## Gerade genug Sitzung, damit die Brocken leise Laute geben
class Feld extends Node:
	var brocken := {}
	signal ereignis(name: String, w: Array)
	var angehalten := false
	var allein := true
	var phase := "pause"
	var ich := 1
	var team := Truppe.new()

class Truppe extends RefCounted:
	var d := {"stimmung": 1.0}
	var anfuehrer := false
	func ist_anfuehrerwelle() -> bool:
		return anfuehrer

var _fehler := 0

func pruefe(ok: bool, text: String) -> void:
	if not ok:
		_fehler += 1
		print("FEHLER: ", text)

func _initialize() -> void:
	_lauf()

func _warte(sekunden: float) -> void:
	await create_timer(sekunden).timeout

## Wie weit die beiden Musikspieler auseinander liegen. Läuft beim Ablesen gerade ein Mischblock durch, wird neu gelesen.
func _versatz(k: Node) -> float:
	while true:
		var a: float = k._spieler[0].get_playback_position()
		var b: float = k._spieler[1].get_playback_position()
		if a == k._spieler[0].get_playback_position():
			return absf(a - b)
	return 0.0

func _namen() -> PackedStringArray:
	var text := FileAccess.get_file_as_string("res://docs/SCHNITTSTELLEN.md")
	var teil := text.get_slice("## Klangnamen", 1).get_slice("\n## ", 0).strip_edges()
	var aus: PackedStringArray = []
	for n in teil.split(","):
		aus.append(n.strip_edges())
	return aus

func _brocken_an(art: String, id: int, z: float) -> Brocken:
	var b := Brocken.new()
	b.id = id
	b.art = art
	b.z = z
	b.wurf = 8.0 if art == "werfer" else 0.0
	b.einordnen(17.0)
	return b

func _zaehle(k: Node, name: String) -> int:
	var jetzt := Time.get_ticks_msec()
	return (k._flach + k._raum).filter(func(s: Dictionary) -> bool: return s.bis > jetzt and s.name == name).size()

func _klar(k: Node) -> void:
	for s: Dictionary in k._flach + k._raum:
		s.geber.stop()
		s.bis = 0
	k._zuletzt.clear()

## Sechzig Brocken auf einmal: wenige Schritte, die Warnung kommt trotzdem durch und drückt den Alltag weg.
func _brocken(k: Node) -> void:
	_klar(k)
	var feld := Feld.new()
	root.add_child(feld)
	for i in 60:
		var art: String = ["laeufer", "laeufer", "panzerling", "werfer"][i % 4]
		feld.brocken[i] = _brocken_an(art, i, -8.0 - i * 1.5)
	for was: String in ["auftauchen", "schritt", "holt_aus", "wurf", "hieb", "treffer", "schwach", "front", "taumeln", "tot", "ruf", "schuetteln", "landet"]:
		for art: String in ["laeufer", "panzerling", "werfer", "anfuehrer1"]:
			k.brocken(was, _brocken_an(art, 900, -20.0), Vector3(0, -10, -20), 0.7)
	_klar(k)
	for art: String in ["laeufer", "panzerling", "werfer", "anfuehrer1"]:
		k.brocken("landet", _brocken_an(art, 900, -120.0))
		pruefe(_zaehle(k, art.trim_suffix("1") + "_schritt") == 1, "Landen klingt nicht: " + art)
	_klar(k)
	_meldungen()
	k.partie(feld)
	await _warte(0.4)
	pruefe(k._brockenklang._nahe.size() > 4, "die nächsten Brocken werden nicht gemessen")
	for bild in 20:
		for b: Brocken in feld.brocken.values():
			k.brocken("schritt", b, b.ort)
			if bild % 4 == 0:
				k.brocken("treffer", b, b.ort)
				k.brocken("tot", b, b.ort)
		await process_frame
	var schritte := _zaehle(k, "laeufer_schritt") + _zaehle(k, "panzerling_schritt") + _zaehle(k, "werfer_schritt")
	pruefe(schritte >= 1 and schritte <= 6, "Schritte bei 60 Brocken: %d" % schritte)
	var alltag: int = k._raum.filter(func(s: Dictionary) -> bool: return s.bis > Time.get_ticks_msec() and not s.wichtig).size()
	pruefe(alltag <= Klang.STIMMEN_RAUM - Klang.FREI_FUER_WICHTIGES, "Alltag belegt %d Raumstimmen" % alltag)
	_klar(k)
	k._brockenklang._nahe[901] = 0
	k.brocken("schritt", _brocken_an("laeufer", 901, -100.0), Vector3(0, -10, -100))
	pruefe(_zaehle(k, "laeufer_schritt") == 0, "Schritte aus 100 m Entfernung")
	var fern := Brocken.new()
	fern.aus_liste(_brocken_an("werfer", 902, -60.0).als_liste()) # so kommt er beim Mitspieler an
	fern.einordnen(17.0)
	k.brocken("holt_aus", fern, fern.ort)
	pruefe(_zaehle(k, "werfer_ausholen") == 1, "Mitspieler hören den Werfer nicht ausholen")
	k.brocken("hieb", feld.brocken[0], feld.brocken[0].ort)
	await _warte(0.15)
	pruefe(k._raum.any(func(s: Dictionary) -> bool: return s.name == "mauer_hieb" and s.geber.playing), "Schlag auf die Mauer geht im Getümmel unter")
	var bus := AudioServer.get_bus_index("Alltag")
	pruefe(AudioServer.get_bus_volume_db(bus) < -3.0, "Gefahr drückt den Alltag nicht weg")
	await _warte(1.6)
	pruefe(absf(AudioServer.get_bus_volume_db(bus)) < 0.1, "Alltag kommt nach der Gefahr nicht zurück")
	var laute := [0]
	k.brocken_laut.connect(func(_id: int, _dauer: float) -> void: laute[0] += 1)
	for i in 10:
		k._brockenklang._leiser_laut()
		k._zuletzt.clear()
	pruefe(laute[0] > 0, "keine leisen Laute")
	k.partie(null)
	feld.queue_free()
	_klar(k)

## Alles, was die Bewegung der Brocken meldet, muss der Klang kennen. "platzt", "erde" und "stampft" sind nur fürs Bild.
func _meldungen() -> void:
	var kennt := {"platzt": 1, "erde": 1, "stampft": 1}
	var suche := RegEx.create_from_string("(?m)^\\t\\t\"(\\w+)\":")
	for m in suche.search_all(FileAccess.get_file_as_string("res://src/klang/brockenklang.gd")):
		kennt[m.get_string(1)] = 1
	pruefe(kennt.has("landet") and kennt.has("tot"), "Meldungen in brockenklang.gd nicht gefunden")
	suche = RegEx.create_from_string("(?:meldet\\.emit|_stimme|laut\\.emit)\\(\"(\\w+)\"")
	const KAMPF := "res://src/oberflaeche/kampf/"
	var dateien: Array[String] = []
	for ordner: String in [KAMPF, KAMPF + "bewegung/"]:
		if DirAccess.dir_exists_absolute(ordner):
			for d in DirAccess.get_files_at(ordner):
				if d.ends_with(".gd"):
					dateien.append(ordner + d)
	for d in dateien:
		for m in suche.search_all(FileAccess.get_file_as_string(d)):
			pruefe(kennt.has(m.get_string(1)), "%s meldet \"%s\", das kennt der Brockenklang nicht" % [d.get_file(), m.get_string(1)])

## Hochbau nach einem erfundenen Plan: jeder Schlag klingt zu seiner Zeit, mit dem richtigen Klang und hörbar. Die Musik löst sich beim Schlussstein.
func _hochbau(k: Node) -> void:
	var plan := {"dauer": 2.4, "marken": {"ruck": 0.2, "aufbau": 0.4, "details": 1.3, "stille": 1.35, "schluss": 1.5, "licht": 1.6, "ende": 2.4}, "schlaege": []}
	var soll := [[0.2, "bau_ruck"], [2.0, "bau_jubel"]]
	for i in 16:
		var art: String = ["stein", "stein", "gesims", "stein"][i % 4]
		var gewicht: float = [0.2, 0.5, 0.35, 1.0][i % 4]
		plan.schlaege.append({"t": 0.4 + i * 0.05, "ort": Vector3(i - 8, -12, 0), "gewicht": gewicht, "art": art})
		soll.append([0.4 + i * 0.05, ["bau_stein_klein", "bau_stein_mittel", "bau_gesims", "bau_stein_gross"][i % 4]])
	plan.schlaege.append({"t": 1.5, "ort": Vector3.ZERO, "gewicht": 1.0, "art": "schluss"})
	soll.append([1.5, "bau_schluss"])
	soll.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var uhr := [0.0]
	var bau: Node = k.hochbau()
	bau.starten(plan, func() -> float: return uhr[0])
	var dran: int = bau._dran
	var gezaehlt := 0
	var daneben := 0.0
	var musik_daneben := 9.0
	while bau.laeuft() and uhr[0] < 3.0:
		await process_frame
		uhr[0] += root.get_process_delta_time()
		while dran != bau._dran and gezaehlt < soll.size():
			var g: AudioStreamPlayer3D = bau._stimmen[dran]
			var name: String = soll[gezaehlt][1]
			daneben = maxf(daneben, absf(uhr[0] - float(soll[gezaehlt][0])))
			pruefe(g.stream in k._toene[name], "Schlag %d klingt nicht nach %s" % [gezaehlt, name])
			pruefe(g.playing and g.volume_db > -16.0 and g.max_db > -16.0, "Schlag %d (%s) ist nicht zu hören" % [gezaehlt, name])
			if name == "bau_schluss":
				musik_daneben = absf(bau._musik.get_playback_position() + AudioServer.get_time_since_last_mix() - 10.0 - (uhr[0] - 1.5))
			dran = (dran + 1) % bau.STIMMEN
			gezaehlt += 1
	pruefe(gezaehlt == soll.size(), "Schläge gespielt: %d von %d" % [gezaehlt, soll.size()])
	pruefe(daneben < 0.08, "Schlag liegt %.3f s neben dem Bild" % daneben)
	pruefe(musik_daneben < 0.15, "Musik liegt beim Schlussstein %.2f s daneben" % musik_daneben)
	pruefe(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("BauEffekte")) > -1.0, "Hochbau ist zu leise gestellt")
	# Steht die Uhr der Szene, schweigt der Bau. Überspringen macht ganz still.
	bau.starten(plan, func() -> float: return 0.5)
	await _warte(0.2)
	pruefe(bau._musik.stream_paused, "Musik läuft weiter, obwohl die Szene steht")
	bau.abbrechen()
	await _warte(1.0)
	pruefe(not bau.laeuft() and not bau._stimmen.any(func(g: AudioStreamPlayer3D) -> bool: return g.playing), "nach dem Überspringen klingt der Hochbau weiter")
	await _warte(1.1)
	print("Hochbau: größte Abweichung %.0f ms, Musik beim Schlussstein %.0f ms" % [daneben * 1000.0, musik_daneben * 1000.0])

## Musikwahl bei den großen Ereignissen, auch wer mitten in der Welle dazukommt.
func _regie(k: Node) -> void:
	var feld := Feld.new()
	root.add_child(feld)
	feld.phase = "welle"
	var regie := Regie.new()
	root.add_child(regie)
	k.musik("titel")
	regie.einrichten(feld, k)
	pruefe(k._musik == "welle", "wer in der Welle dazukommt, hört " + k._musik)
	feld.phase = "pause"
	feld.ereignis.emit("pause", [])
	pruefe(k._musik == "pause", "in der Ruhe läuft " + k._musik)
	regie._uhr = 0.01
	await _warte(0.1)
	pruefe(k._musik == "", "die Ruhemusik macht keine Pause")
	regie._uhr = 0.01
	await _warte(0.1)
	pruefe(k._musik == "pause", "die Ruhemusik kommt nicht wieder")
	k.hochbau().starten({"dauer": 9.0, "marken": {"ruck": 1.0, "aufbau": 2.0, "details": 3.0, "stille": 4.0, "schluss": 5.0, "licht": 6.0, "ende": 9.0}, "schlaege": []}, func() -> float: return Time.get_ticks_msec() / 1000.0)
	feld.phase = "welle"
	feld.team.anfuehrer = true
	feld.ereignis.emit("welle", [])
	await _warte(1.0)
	pruefe(k._musik == "anfuehrer" and not k.hochbau().laeuft(), "Anführerwelle: Musik %s, Hochbau läuft weiter: %s" % [k._musik, k.hochbau().laeuft()])
	feld.ereignis.emit("erscheint", [[7, "anfuehrer1"]])
	feld.ereignis.emit("besiegt", [7, 1.0, "schwach", 1])
	k._zuletzt.erase("skillpunkte")
	feld.ereignis.emit("skillpunkte", [1])
	pruefe(not k._zuletzt.has("skillpunkte"), "Skillpunkte klingen in den Sieg hinein")
	await _warte(Regie.Feier.PUNKTE + 0.2)
	pruefe(k._zuletzt.has("skillpunkte"), "Skillpunkte klingen nach dem Sieg nicht")
	feld.phase = "pause"
	feld.ereignis.emit("abschnitt_fertig", [])
	feld.ereignis.emit("pause", [])
	pruefe(k._musik == "schluss", "das Schlussstück wird verdrängt von " + k._musik)
	regie.queue_free()
	await _warte(0.1)
	pruefe(k._brockenklang._sitzung == null, "leise Laute laufen nach der Partie weiter")
	k.musik("")
	k.umgebung(-1.0)
	await _warte(3.2)
	feld.queue_free()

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
	for name in namen:
		var n: String = Klang.ALT.get(name, name)
		pruefe(Klang.TABELLE.has(n), "fehlt in der Tabelle: " + n)
		pruefe(k._toene.has(n) and k._toene[n].size() == Klang.TABELLE[n][0], "Dateien fehlen: " + n)
	var neu: PackedStringArray = []
	for n: String in Klang.TABELLE:
		if not n in namen:
			neu.append(n)
		for ton: AudioStream in k._toene[n]:
			pruefe(ton.get_length() > 0.04 and ton.get_length() < 8.0, "Dauer von " + n)
			pruefe(not (ton is AudioStreamWAV and (ton.stereo or ton.mix_rate != 44100 or ton.loop_mode != AudioStreamWAV.LOOP_DISABLED)), "Format von " + n)

	if not neu.is_empty():
		print("Noch nicht in SCHNITTSTELLEN.md: ", ", ".join(neu))
	for n: String in Klang.BAU:
		pruefe(k._toene[n].size() == Klang.BAU[n], "Dateien fehlen: " + n)

	# Alles auf einmal, flach und im Raum: nie mehr als 24 Stimmen, der gleiche Klang nicht doppelt
	for n: String in Klang.TABELLE:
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

	await _brocken(k)
	await _hochbau(k)
	await _regie(k)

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
	pruefe(_versatz(k) < 0.01, "Pause und Welle laufen nicht im Takt: %.3f s" % _versatz(k))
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
