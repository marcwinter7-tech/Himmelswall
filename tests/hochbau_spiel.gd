extends SceneTree
## Prüft den Hochbau im echten Spiel, ohne Mensch: kauft zu einer festen Zeit ein Stockwerk, schreibt den Ablauf mit
## und drückt auf Wunsch die Leertaste. Die Partie selbst führt tests/regie.gd, darum gelten deren Angaben weiter.
## Aufruf (mit Fenster für Bilder und echte Tasten, sonst --headless):
##   godot --path . --audio-driver Dummy --fixed-fps 20 -s tests/hochbau_spiel.gd -- --regie --stand={"anfuehrer":[1],"muenzen":900}
##     [--host / --join=ADRESSE --port=N] [--bilder=ORDNER --bei=2.5,3.8]  (Zeiten der Regie; der Kauf ist bei --kauf, Vorgabe 2,0)
##     [--kauf=2.0]            wann gekauft wird (nur wer --kaeuft hat oder allein spielt), Sekunden der Regie
##     [--leertaste=0.1,4.0]   Sekunden nach dem Ereignis "hochbau", zu denen die Leertaste gedrückt wird
##     [--speichern=3.0]       Sekunden nach dem Ereignis: mittendrin speichern (braucht --platz=0)
##     [--tasten]              während des Films schießen, laufen, Stand und Pause öffnen wollen
##     [--wackeln=0] [--blitze=0]  Einstellungen     [--grafik_bei=5.0]  mittendrin die Grafikstufe wechseln
##     [--durchbruch]          nach dem Bau Loch aufbrechen und reparieren
## Schreibt Zeilen "HB ..." und am Ende "HOCHBAU gut" oder "HOCHBAU FEHLER: ...".

const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")
const Werte := preload("res://src/daten/werte.gd")
const Mauerwerk := preload("res://src/oberflaeche/welt/mauerwerk.gd")

class Helfer extends Node:
	var arg := {}
	var spiel: Node
	var regie: Node
	var fehler: Array[String] = []
	var gekauft := false
	var seit := -1.0 ## Sekunden seit dem Ereignis "hochbau"
	var tasten: Array = []
	var stock := 0
	var _zeile := -1.0
	var _film_war := false
	var _film_ende := -1.0
	var _fertig := -1.0
	var _gespeichert := false
	var _getastet := 0
	var _ich_vorher := Transform3D()
	var _phasenende := -1.0
	var _stufe_gewechselt := false
	var _loch := 0
	var _ansage := 0 ## 1: jemand hat während der Bauszene etwas gekauft, 2: danach stand es groß da
	var _ort_vorher := Vector3.ZERO

	func _ready() -> void:
		process_priority = 100
		tasten = Array(arg.get("leertaste", "").split(",", false)).map(func(t: String) -> float: return float(t))

	func soll(gut: bool, was: String) -> void:
		if not gut and not was in fehler:
			fehler.append(was)
			printerr("HB FEHLER ", was)

	func _druecken(was: String, an: bool) -> void:
		for e: InputEvent in InputMap.action_get_events(was):
			var n := e.duplicate()
			n.pressed = an
			Input.parse_input_event(n)
			return

	func _process(delta: float) -> void:
		if regie == null:
			for k in spiel.get_children():
				if k.get("bericht") is Dictionary and k.get("bei") is Array:
					regie = k
			return
		var m: Node = spiel.mauer
		var s: Node = spiel.sitzung
		if m == null or s == null or s.team == null:
			return
		if not gekauft:
			if arg.has("wackeln"):
				spiel.einstellungen.setzen("wackeln", arg.wackeln != "0")
			if arg.has("blitze"):
				spiel.einstellungen.setzen("blitze", arg.blitze != "0")
			gekauft = true
			s.ereignis.connect(_ereignis)
			printerr("HB DRIN phase=%s stock=%d unten=%.2f baut=%s film=%s" % [s.phase, int(s.team.d.stock), m.welt.unten.position.y, m.welt.bau.laeuft, m._film_laeuft])
			soll(is_equal_approx(m.welt.unten.position.y, -Werte.MAUER_HOEHE[int(s.team.d.stock)]) or m.welt.bau.laeuft, "beim Eintritt steht die Mauer auf der Höhe des Stockwerks")
		if seit < 0.0 and regie.zeit >= float(arg.get("kauf", "2.0")) and (arg.has("kaeuft") or s.allein) and stock == 0:
			stock = -1
			_ich_vorher = m.spieler.kamera.global_transform
			_ort_vorher = s.spieler[s.ich].ort
			printerr("HB KAUFE phase=%s unten=%.2f" % [s.phase, m.welt.unten.position.y])
			s.kaufen("stockwerk")
		if not s.abstimmung.is_empty() and not s.ich in s.abstimmung.ja: # zu mehreren wird abgestimmt
			s.stimme(true)
		if seit < 0.0:
			return
		seit += delta
		var w: Node = m.welt
		if int(seit * 2.0) != int(_zeile * 2.0):
			_zeile = seit
			var k := get_viewport().get_camera_3d()
			printerr("HB t=%.2f phase=%s rest=%.1f baut=%s zeit=%.2f unten=%.2f film=%s vorf=%s hud=%s hand=%s ich=%s hinweis=%s titel=%s gesperrt=%s maus=%d" % [seit, s.phase, s.rest, w.bau.laeuft, w.bau.zeit, w.unten.position.y,
				m._film_laeuft, m._vorfuehrung, m.anzeige.visible, m.spieler._hand.visible, k == m.spieler.kamera, w.titel._hinweis.visible, w.titel._titel.visible, m.spieler.gesperrt, Input.mouse_mode])
		# Was andere währenddessen kaufen, wird erst angesagt, wenn Film und große Zahl vorbei sind
		if _ansage == 0 and seit >= 0.5:
			_ansage = 1
			s.ereignis.emit("gekauft", [99, "turm:schuetzenturm"])
		elif _ansage == 1 and not m.anzeige._ansage._jetzt.is_empty():
			_ansage = 2
			soll(not m._film_laeuft and not w.titel.steht(), "Ansage wartet auf das Ende der Bauszene")
		# Während des Films
		if m._film_laeuft:
			_film_war = true
			soll(not m.anzeige.visible, "Anzeige ist während des Films aus")
			soll(not m.spieler._hand.visible, "Waffe ist während des Films weg")
			soll(get_viewport().get_camera_3d() != m.spieler.kamera, "Filmkamera ist an")
			soll(w.titel._hinweis.visible, "Hinweis zum Überspringen ist zu sehen")
			soll(not m.menue_offen(), "kein Menü während des Films")
			if arg.has("tasten") and seit > 1.0 and _getastet < 40:
				_getastet += 1
				match _getastet:
					1: _druecken("schiessen", true)
					6: _druecken("schiessen", false)
					8: _druecken("vor", true)
					16: _druecken("vor", false)
					18: _druecken("benutzen", true)
					20: _druecken("benutzen", false)
					22: _druecken("menue", true)
					24: _druecken("menue", false)
					30:
						m._oeffnen(m.stand)
						m._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		elif _film_war and _film_ende < 0.0:
			_film_ende = seit
			printerr("HB FILM ENDE t=%.2f baut=%s unten=%.2f" % [seit, w.bau.laeuft, w.unten.position.y])
		if not tasten.is_empty() and seit >= tasten[0]:
			printerr("HB LEERTASTE t=%.2f film=%s" % [seit, m._film_laeuft])
			tasten.pop_front()
			_druecken("springen", true)
			get_tree().create_timer(0.06).timeout.connect(func() -> void: _druecken("springen", false))
		if arg.has("speichern") and not _gespeichert and seit >= float(arg.speichern):
			_gespeichert = true
			spiel.speichern()
			var d: Dictionary = spiel.Spielstand.laden(spiel.platz)
			printerr("HB GESPEICHERT t=%.2f stock=%s" % [seit, d.get("stock", "?")])
			soll(int(d.get("stock", 0)) == stock, "mitten im Bau gespeichert: der Spielstand kennt das neue Stockwerk")
		if arg.has("grafik_bei") and not _stufe_gewechselt and seit >= float(arg.grafik_bei):
			_stufe_gewechselt = true
			spiel.einstellungen.setzen("grafik", (int(spiel.einstellungen.werte.grafik) + 1) % 3)
		# Nach dem Film
		if _film_ende >= 0.0 and _fertig < 0.0 and seit >= _film_ende + 0.3:
			_fertig = seit
			var h: float = Werte.MAUER_HOEHE[stock]
			soll(not w.bau.laeuft and not w._baut, "Bau ist zu Ende")
			soll(is_equal_approx(w.unten.position.y, -h), "Mauer steht auf %.0f m (ist %.2f)" % [h, -w.unten.position.y])
			soll(m.anzeige.visible, "Anzeige ist wieder da")
			soll(m.spieler._hand.visible, "Waffe ist wieder da")
			soll(get_viewport().get_camera_3d() == m.spieler.kamera, "Ich-Kamera ist wieder an")
			soll(not w.titel._hinweis.visible, "Hinweis ist weg")
			soll(not m._vorfuehrung and not m.spieler.gesperrt, "Spieler ist wieder frei")
			soll(is_equal_approx(w.himmel.umgebung.tonemap_exposure, 1.0), "Helligkeit ist wieder normal")
			soll(w.mauerwerk._schluss.has(stock) and w.mauerwerk._schluss[stock][0].visible, "Schlussstein sitzt")
			for st: ShaderMaterial in w.mauerwerk.Netzbau.alle("mauerstein wand"):
				soll(is_equal_approx(st.get_shader_parameter("kante"), Mauerwerk.KANTE), "Mauer ist nicht mehr gekappt")
			var ort: Vector3 = s.spieler[s.ich].ort
			if _ich_vorher != Transform3D() and arg.get("leertaste", "").count(",") == 0: # wer nach dem Überspringen weiter drückt, hüpft
				soll(ort.distance_to(_ort_vorher) < 0.05, "Spielfigur steht, wo sie stand (%.2f m)" % ort.distance_to(_ort_vorher))
				soll(absf(m.spieler.kamera.global_position.y - _ich_vorher.origin.y) < 0.3, "Augenhöhe wie vorher")
			if arg.has("tasten"):
				soll(s.spieler[s.ich].schuesse == 0, "im Film fällt kein Schuss")
			printerr("HB DANACH t=%.2f phase=%s rest=%.1f" % [seit, s.phase, s.rest])
		if _fertig >= 0.0 and _phasenende < 0.0 and s.phase != "bau":
			_phasenende = seit
			printerr("HB PHASE ENDE t=%.2f phase=%s" % [seit, s.phase])
		if arg.has("durchbruch") and _fertig >= 0.0 and seit >= _fertig + 0.5:
			if _loch == 0:
				_loch = 1
				w.mauerwerk.aufbrechen(9.0)
			elif _loch == 1 and seit >= _fertig + 1.2:
				_loch = 2
				var st: ShaderMaterial = w.mauerwerk.Netzbau.alle("mauerstein wand")[0]
				var l: Vector3 = st.get_shader_parameter("loch")
				soll(is_equal_approx(l.x, 9.0) and is_equal_approx(l.y, w.unten.position.y) and l.z > 0.9, "Loch sitzt am Mauerfuß des neuen Stockwerks (%s)" % l)
				w.mauerwerk.reparieren()
				soll(not w.mauerwerk._loch.visible and is_zero_approx((st.get_shader_parameter("loch") as Vector3).z), "Loch ist wieder zu")

	func _ereignis(name: String, werte: Array) -> void:
		var m: Node = spiel.mauer
		match name:
			"hochbau":
				seit = 0.0
				stock = int(werte[0])
				if _ich_vorher == Transform3D() and not arg.has("bot"):
					_ich_vorher = m.spieler.kamera.global_transform
					_ort_vorher = spiel.sitzung.spieler[spiel.sitzung.ich].ort
				var w: Node = m.welt
				printerr("HB EREIGNIS stock=%d alt_hoch=%.2f unten=%.2f baut=%s plan=%d" % [stock, w.bau.alt_hoch, w.unten.position.y, w.bau.laeuft, var_to_str(Plan.plan(stock)).hash()])
				soll(w.bau.laeuft, "Bau läuft nach dem Ereignis")
				soll(is_equal_approx(w.bau.alt_hoch, Werte.MAUER_HOEHE[stock - 1]), "Bau beginnt auf der alten Höhe (ist %.2f)" % w.bau.alt_hoch)
				soll(is_equal_approx(w.unten.position.y, -Werte.MAUER_HOEHE[stock - 1]), "Mauer steht zu Beginn noch auf der alten Höhe (ist %.2f)" % -w.unten.position.y)
				_pruefen_film.call_deferred()
			"geht_nicht": printerr("HB GEHT NICHT ", werte)
			"welle": printerr("HB WELLE t=%.2f" % seit)

	func _pruefen_film() -> void:
		soll(spiel.mauer._film_laeuft, "Film läuft nach dem Ereignis")

	func _exit_tree() -> void:
		if stock > 0:
			soll(_film_war, "Film hat gespielt")
			soll(_film_ende >= 0.0 and _fertig >= 0.0, "Film ist zu Ende gegangen")
		if _film_ende >= 0.0 and seit > _film_ende + 4.0:
			soll(_ansage == 2, "Ansage kommt nach der Bauszene")
		printerr("HB FILMDAUER %.2f" % _film_ende)
		printerr("HOCHBAU ", "gut" if fehler.is_empty() else "FEHLER: " + ", ".join(fehler))

var _helfer := Helfer.new()

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		_helfer.arg[p[0]] = p[1] if p.size() > 1 else "1"
	var spiel: Node = (load("res://src/spiel.tscn") as PackedScene).instantiate()
	_helfer.spiel = spiel
	root.add_child(spiel)
	root.add_child(_helfer)
