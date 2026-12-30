extends Node3D
## Eine laufende Partie zum Ansehen und Mitspielen: stellt zu einer Sitzung Welt, Figuren, Kampf, Anzeige und Menüs auf
## und regelt, wer gerade die Maus hat. Netz, Speichern und Titelbild macht spiel.gd.

signal zum_titel

const Welt := preload("res://src/oberflaeche/welt/welt.gd")
const Bauten := preload("res://src/oberflaeche/bauten/bauten.gd")
const Kampfbild := preload("res://src/oberflaeche/kampf/kampfbild.gd")
const Spieler := preload("res://src/oberflaeche/figuren/spieler.gd")
const Mitspieler := preload("res://src/oberflaeche/figuren/mitspieler.gd")
const Anzeige := preload("res://src/oberflaeche/anzeige/anzeige.gd")
const Standmenue := preload("res://src/oberflaeche/menues/standmenue.gd")
const Pausenmenue := preload("res://src/oberflaeche/menues/pausenmenue.gd")
const Schlusstafel := preload("res://src/oberflaeche/menues/schlusstafel.gd")
const Klangregie := preload("res://src/klang/klangregie.gd")

var welt := Welt.new()
var bauten := Bauten.new()
var kampfbild := Kampfbild.new()
var spieler := Spieler.new()
var anzeige := Anzeige.new()
var stand := Standmenue.new()
var pause := Pausenmenue.new()
var schluss := Schlusstafel.new()
var _regie := Klangregie.new()
var _sitzung: Node
var _andere := {} ## Nummer: Mitspieler
var _vorfuehrung := false ## ein kurzer Film läuft: niemand kann etwas tun
var _film_laeuft := false ## der Hochbau läuft als Film und lässt sich mit der Leertaste überspringen
var _bauklang: Object

func einrichten(sitzung: Node, einstellungen: RefCounted, klang: Node) -> void:
	_sitzung = sitzung
	for k: Node in [welt, bauten, kampfbild, spieler, anzeige, _regie]:
		add_child(k)
	welt.einrichten(sitzung, einstellungen)
	bauten.einrichten(sitzung, einstellungen, klang)
	kampfbild.bauten = bauten
	kampfbild.spieler = spieler
	kampfbild.einrichten(sitzung, einstellungen, klang)
	spieler.kampfbild = kampfbild
	spieler.einrichten(sitzung, einstellungen, klang)
	anzeige.einrichten(sitzung, einstellungen, klang, spieler)
	anzeige.bauszene = func() -> bool: return _film_laeuft or welt.titel.steht()
	_regie.einrichten(sitzung, klang)
	if klang.has_method("hochbau"): # Klang und Musik zum Hochbau lesen denselben Zeitplan wie das Bild
		_bauklang = klang.hochbau()
	var oben := CanvasLayer.new()
	oben.layer = anzeige.layer + 1
	add_child(oben)
	for m: Control in [stand, pause, schluss]:
		oben.add_child(m)
		m.einrichten(sitzung, einstellungen, klang)
		m.geschlossen.connect(_maus)
	pause.zum_titel.connect(zum_titel.emit)
	schluss.zum_titel.connect(zum_titel.emit)
	schluss.geschlossen.connect(func() -> void: klang.musik("pause" if sitzung.phase != "welle" else "welle"))
	welt.beben.connect(spieler.wackeln)
	kampfbild.beben.connect(spieler.wackeln)
	spieler.stand_oeffnen.connect(_oeffnen.bind(stand))
	for nr: int in sitzung.spieler:
		_kommt(nr)
	sitzung.spieler_kommt.connect(_kommt)
	sitzung.spieler_geht.connect(_geht)
	sitzung.ereignis.connect(func(name: String, w: Array) -> void:
		match name:
			"abschnitt_fertig": _abschluss()
			"hochbau": _hochbau()
			"durchbruch": _zusehen(func() -> void: await welt.durchbruchbild(spieler.kamera, float(w[0])))
	)
	_maus()

func _kommt(nr: int) -> void:
	if nr == _sitzung.ich or _andere.has(nr):
		return
	var m := Mitspieler.new()
	add_child(m)
	m.einrichten(_sitzung, nr)
	_andere[nr] = m

func _geht(nr: int) -> void:
	if _andere.has(nr):
		_andere[nr].queue_free()
		_andere.erase(nr)

# --- Menüs und Maus ---

func menue_offen() -> bool:
	return stand.offen or pause.offen or schluss.offen

func _oeffnen(m: Control) -> void:
	if menue_offen() or _vorfuehrung:
		return
	spieler.gesperrt = true
	m.oeffnen()
	if m == pause:
		_sitzung.angehalten = true
	_maus()

func _maus() -> void:
	var frei := menue_offen()
	spieler.gesperrt = frei or _vorfuehrung
	if not pause.offen:
		_sitzung.angehalten = false
	if not spieler.bot:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if frei else Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	# Erst nach einem Augenblick: wer beim Start gerade hüpft, soll den Film nicht aus Versehen überspringen
	if _film_laeuft and welt.bau.zeit > 0.8 and e.is_action_pressed("springen"):
		get_viewport().set_input_as_handled()
		Input.action_release("springen") # sonst hüpft die Spielfigur gleich danach
		_film_laeuft = false
		welt.hochbau_ueberspringen() # nur der eigene Bildschirm, die Partie läuft für alle weiter
		if _bauklang:
			_bauklang.abbrechen()
		return
	if e.is_action_pressed("menue") and not menue_offen():
		get_viewport().set_input_as_handled()
		_oeffnen(pause)

func _notification(was: int) -> void:
	# Wer zu einem anderen Fenster wechselt, soll nicht nebenbei überrannt werden
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT and _sitzung and _sitzung.allein and not spieler.bot:
		_oeffnen(pause)

# --- Zusehen: Hochbauen, Durchbruch und Ende des Abschnitts ---

func _vorfuehren(an: bool) -> void:
	_vorfuehrung = an
	spieler.vorfuehrung = an
	if an:
		for m: Control in [stand, pause]:
			if m.offen:
				m.schliessen()
	_maus()

func _zusehen(film: Callable) -> void:
	_vorfuehren(true)
	await film.call()
	_vorfuehren(false)

## Der Hochbau als Film mit eigener Kamera. Wer die Leertaste drückt, sieht sofort die fertige Mauer.
func _hochbau() -> void:
	if not welt.bau.laeuft:
		return
	if _bauklang:
		_bauklang.starten(welt.bau.plan, func() -> float: return welt.bau.zeit)
	if _film_laeuft: # der nächste Bau beginnt, während der letzte noch gezeigt wird: derselbe Film läuft mit dem neuen weiter
		return
	_film_laeuft = true
	anzeige.visible = false
	await _zusehen(func() -> void: await welt.hochbaubild(spieler.kamera))
	_film_laeuft = false
	anzeige.visible = true
	# Die Augen der Spielfigur standen während des Films still. Ein Wackeln von vorher soll jetzt nicht nachkommen.
	spieler.kamera.set("_rest", 0.0)

func _abschluss() -> void:
	_vorfuehren(true)
	anzeige.visible = false
	await welt.schlussbild(spieler.kamera)
	_vorfuehren(false)
	anzeige.visible = true
	schluss.oeffnen()
	_maus()
