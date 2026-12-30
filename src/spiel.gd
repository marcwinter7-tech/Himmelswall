extends Node3D
## Das ganze Spiel von oben: Titelbild, Partie starten oder beitreten, speichern, zurück zum Titelbild, beenden.

const Eingaben := preload("res://src/eingaben.gd")
const Einstellungen := preload("res://src/speichern/einstellungen.gd")
const Spielstand := preload("res://src/speichern/spielstand.gd")
const Klang := preload("res://src/klang/klang.gd")
const Sitzung := preload("res://src/netz/sitzung.gd")
const Welt := preload("res://src/oberflaeche/welt/welt.gd")
const Titelbild := preload("res://src/oberflaeche/menues/titelbild.gd")
const Vorhang := preload("res://src/oberflaeche/anzeige/vorhang.gd")
const Ausgang := preload("res://src/ausgang.gd")
const AufDerMauer := preload("res://src/auf_der_mauer.gd")
const Nachschub := preload("res://src/update/nachschub.gd")
const Version := preload("res://src/update/version.gd")
const TESTREGIE := "res://tests/regie.gd" ## gibt es nur im Projekt, nicht im fertigen Spiel
const SPEICHERN_BEI := ["pause", "durchbruch", "gekauft", "neu_verteilt", "skillpunkte", "abschnitt_fertig"]

var einstellungen := Einstellungen.new()
var klang := Klang.new()
var sitzung: Sitzung
var mauer: AufDerMauer
var platz := 0
var _titel: Node3D ## Titelbild samt Welt dahinter
var _titelbild: Titelbild
var _vorhang := Vorhang.new()
var _speichern_in := -1.0
var _wechselt := false
var _beendet := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Eingaben.anlegen()
	einstellungen.laden()
	einstellungen.geaendert.connect(_fenster)
	_fenster("vollbild")
	_fenster("vsync")
	add_child(klang)
	klang.einrichten(einstellungen)
	add_child(_vorhang)
	if ResourceLoader.exists(TESTREGIE) and "--regie" in OS.get_cmdline_user_args():
		var r: Node = load(TESTREGIE).new()
		add_child(r)
		if r.uebernimmt(self):
			return
	titel()

func _fenster(name: String) -> void:
	if DisplayServer.get_name() == "headless" or "--regie" in OS.get_cmdline_user_args():
		return
	match name:
		"vollbild": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if einstellungen.werte.vollbild else DisplayServer.WINDOW_MODE_MAXIMIZED)
		"vsync": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if einstellungen.werte.vsync else DisplayServer.VSYNC_DISABLED)

# --- Titelbild ---

func titel(meldung := "") -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_titel = Node3D.new()
	add_child(_titel)
	var welt := Welt.new()
	_titel.add_child(welt)
	welt.einrichten(null, einstellungen)
	var k := Camera3D.new()
	k.fov = 55.0
	k.far = 4000.0
	_titel.add_child(k)
	k.global_transform = welt.titel_kamera()
	k.make_current()
	var ebene := CanvasLayer.new()
	_titel.add_child(ebene)
	_titelbild = Titelbild.new()
	ebene.add_child(_titelbild)
	_titelbild.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titelbild.einrichten(einstellungen, klang, Spielstand)
	_titelbild.version = Version.lesen().name
	_titelbild.spielen.connect(spielen)
	_titelbild.beitreten.connect(beitreten)
	_titelbild.beenden.connect(beenden)
	_titelbild.melden(meldung)
	klang.musik("titel")
	klang.umgebung(1.0)
	var n := Nachschub.new()
	n.einrichten(func() -> bool: return sitzung != null)
	n.hinweis.connect(func(t: String) -> void:
		if sitzung:
			sitzung.meldung.emit(t)
		elif _titelbild:
			_titelbild.melden(t))
	add_child(n)

func _titel_weg() -> void:
	if _titel:
		_titel.queue_free()
		_titel = null
		_titelbild = null

# --- Partie ---

## Startet auf diesem Rechner, mit_freunden öffnet die Partie für andere
func spielen(neuer_platz: int, mit_freunden: bool) -> void:
	if _wechselt or sitzung:
		return
	_wechselt = true
	platz = neuer_platz
	await _vorhang.zu("Die Mauer wird besetzt …")
	var stand := Spielstand.laden(platz)
	var hinweis := Spielstand.hinweis
	_neue_sitzung()
	if mit_freunden and not sitzung.gastgeben(stand, einstellungen.werte.name, einstellungen.werte.farbe):
		mit_freunden = false
		hinweis = "Port %d ist belegt, wahrscheinlich läuft das Spiel zweimal. Du spielst jetzt allein." % sitzung.port
		sitzung.starten(stand, einstellungen.werte.name, einstellungen.werte.farbe)
	elif not mit_freunden:
		sitzung.starten(stand, einstellungen.werte.name, einstellungen.werte.farbe)
	_aufstellen()
	if hinweis != "":
		sitzung.meldung.emit(hinweis)

func beitreten(adresse: String) -> void:
	if _wechselt or sitzung:
		return
	_titelbild.melden("Klopfe an bei %s …" % adresse)
	_neue_sitzung()
	sitzung.verbunden.connect(func() -> void:
		_wechselt = true
		await _vorhang.zu("Gleich bist du auf der Mauer …")
		if sitzung: # die Verbindung kann in der Zwischenzeit abgerissen sein
			_aufstellen()
		else:
			_vorhang.auf()
			_wechselt = false)
	sitzung.getrennt.connect(func(grund: String) -> void: zurueck(grund))
	sitzung.beitreten(adresse, einstellungen.werte.name, einstellungen.werte.farbe)

func _neue_sitzung() -> void:
	sitzung = Sitzung.new()
	add_child(sitzung)
	sitzung.ereignis.connect(func(name: String, _w: Array) -> void:
		if name in SPEICHERN_BEI and _speichern_in < 0.0:
			_speichern_in = 1.0)

func _aufstellen() -> void:
	_titel_weg()
	mauer = AufDerMauer.new()
	add_child(mauer)
	mauer.einrichten(sitzung, einstellungen, klang)
	mauer.zum_titel.connect(zurueck)
	_vorhang.auf()
	_wechselt = false

func zurueck(meldung := "") -> void:
	if sitzung == null:
		return
	_letztes_speichern()
	var alt := sitzung
	sitzung = null
	alt.beenden()
	if mauer == null:
		alt.queue_free()
		_titelbild.melden(meldung)
		return
	_wechselt = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mauer.process_mode = Node.PROCESS_MODE_DISABLED
	await _vorhang.zu("")
	mauer.queue_free()
	mauer = null
	alt.queue_free()
	await get_tree().process_frame
	titel(meldung)
	_vorhang.auf()
	_wechselt = false

# --- Speichern und Ende ---

func _process(delta: float) -> void:
	if _speichern_in >= 0.0:
		_speichern_in -= delta
		if _speichern_in < 0.0:
			speichern()

func speichern() -> void:
	_speichern_in = -1.0
	if sitzung and sitzung.gastgeber and mauer and platz >= 0:
		if not Spielstand.speichern(platz, sitzung.team.d) and Spielstand.hinweis != "":
			sitzung.meldung.emit(Spielstand.hinweis)

## Mitten in der Welle gehen zählt als Durchbruch, auch beim Schließen des Fensters
func _letztes_speichern() -> void:
	if sitzung:
		sitzung.aufgeben()
	speichern()

func beenden() -> void:
	if _beendet:
		return
	_beendet = true
	_letztes_speichern()
	if sitzung:
		sitzung.beenden()
	Ausgang.gehen(get_tree())

func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST:
		beenden()
