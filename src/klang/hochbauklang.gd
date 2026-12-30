extends Node
## Klang und Musik zum Hochbau. Die Schläge kommen aus dem Plan der Szene und werden nach ihrer Uhr ausgelöst,
## die Musik ist fest auf die Marken gebaut (Schlussstein bei SCHLUSS) und wird nachgeführt, falls das Bild stockt.

signal fertig

const ORDNER := "res://assets/klang/"
const SCHLUSS := 10.0 ## hier löst sich die Musik in der Datei auf
const STIMMEN := 14
const VERSATZ := 0.09 ## ab so viel Sekunden Abweichung springt die Musik an die richtige Stelle
const AUSBLENDEN := 0.7
## Art im Plan: [Klang, Grundlautstärke]
const ARTEN := {"stein": ["", 0.0], "pfeiler": ["bau_pfeiler", -3.0], "gesims": ["bau_gesims", -4.0], "banner": ["bau_banner", -7.0], "schluss": ["bau_schluss", 1.5]}
const STEIN_DB := -4.0 ## Luft nach oben, damit der Schlussstein klar der größte Klang bleibt
const BAU_DB := 4.0 ## der Hochbau darf größer klingen als der Alltag
const MUSIK_DB := 4.0 ## sonst geht sie unter den Quadern unter
const JUBEL_NACH := 0.4 ## Sekunden nach der Marke licht

var _klang: Node
var _zeit := Callable()
var _schlaege: Array = []
var _naechster := 0
var _marken := {}
var _dauer := 0.0
var _plan_s := 5.0 / 12.0 ## ein Schlag des Rasters
var _ruck := false
var _jubel := false
var _musik: AudioStreamPlayer
var _grollen: AudioStreamPlayer
var _stimmen: Array[AudioStreamPlayer3D] = []
var _dran := 0
var _pegel := 1.0
var _blendet := false
var _latenz := 0.0
var _stand := -1.0 ## Uhr der Szene im letzten Bild
var _steht := false

func einrichten(klang: Node) -> void:
	_klang = klang
	_musik = _spieler("BauMusik", ORDNER + "musik/hochbau.ogg")
	_grollen = _spieler("BauEffekte", ORDNER + "effekte/bau_grollen.ogg")
	for i in STIMMEN:
		var g := AudioStreamPlayer3D.new()
		g.bus = "BauEffekte"
		g.unit_size = 140.0 # die Kamera fährt weit weg, der Rhythmus bleibt trotzdem hörbar
		g.max_distance = 900.0
		g.panning_strength = 0.6
		g.attenuation_filter_cutoff_hz = 20500.0
		add_child(g)
		_stimmen.append(g)
	set_process(false)

func _spieler(bus: String, datei: String) -> AudioStreamPlayer:
	var g := AudioStreamPlayer.new()
	g.bus = bus
	if ResourceLoader.exists(datei):
		g.stream = load(datei)
	add_child(g)
	return g

func laeuft() -> bool:
	return is_processing()

## plan: siehe hochbau_plan.gd. zeit liefert die laufende Zeit der Szene in Sekunden.
func starten(plan: Dictionary, zeit: Callable) -> void:
	_schweigen()
	_zeit = zeit
	_marken = plan.marken
	_dauer = plan.dauer
	_plan_s = plan.get("s", 5.0 / 12.0)
	_schlaege = plan.schlaege.duplicate()
	_schlaege.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	_naechster = 0
	_ruck = false
	_jubel = false
	_blendet = false
	_stand = -1.0
	_anhalten(false)
	_latenz = clampf(AudioServer.get_output_latency(), 0.0, 0.06) # die Abfrage ist teuer, einmal genügt
	_pegel_setzen(1.0)
	_klang.musik("", 1.2)
	_klang.leiser(true)
	set_process(true)

## Szene übersprungen: weich ausblenden, dann ist wieder Alltag.
func abbrechen() -> void:
	if laeuft():
		_blendet = true

func _process(delta: float) -> void:
	if _blendet or not _zeit.is_valid():
		_pegel_setzen(maxf(0.0, _pegel - delta / AUSBLENDEN))
		if _pegel <= 0.0:
			_ende()
		return
	var t := float(_zeit.call())
	_anhalten(t == _stand) # Pausenmenü: Die Uhr der Szene steht, also schweigt auch der Bau
	_stand = t
	if _steht:
		return
	# Bis ein Ton aus dem Lautsprecher kommt, vergeht etwas Zeit. Um so viel früher wird er ausgelöst.
	var frueher := _latenz + 0.5 * AudioServer.get_time_to_next_mix()
	_nachfuehren(_musik, t + frueher)
	_nachfuehren(_grollen, t + frueher)
	if not _ruck and t + frueher >= float(_marken.ruck):
		_ruck = true
		_schlagen("bau_ruck", Vector3.INF, 0.0)
	while _naechster < _schlaege.size() and t + frueher >= float(_schlaege[_naechster].t):
		var s: Dictionary = _schlaege[_naechster]
		_naechster += 1
		if t - float(s.t) < 0.25: # nach einem Hänger nicht alles auf einmal nachholen
			_stein(s)
	if not _jubel and t >= float(_marken.licht) + JUBEL_NACH:
		_jubel = true
		_schlagen("bau_jubel", Vector3.INF, -5.0)
	if t >= _dauer:
		_ende()

func _anhalten(an: bool) -> void:
	if an == _steht:
		return
	_steht = an
	for g: Node in [_musik, _grollen] + _stimmen:
		g.stream_paused = an

func _nachfuehren(g: AudioStreamPlayer, t: float) -> void:
	if g.stream == null:
		return
	var soll := t + SCHLUSS - float(_marken.schluss)
	if soll < 0.0 or soll >= g.stream.get_length() - 0.1:
		return
	if not g.playing:
		g.play(soll)
	elif absf(g.get_playback_position() + AudioServer.get_time_since_last_mix() - soll) > VERSATZ:
		g.seek(soll)

func _stein(s: Dictionary) -> void:
	var gewicht := clampf(float(s.gewicht), 0.0, 1.0)
	var art: Array = ARTEN.get(s.art, ARTEN.stein)
	var name: String = art[0]
	if name == "":
		# Sobald es dicht wird, tragen nur die vollen Schläge das ganze Gewicht, sonst verschwimmt der Rhythmus.
		# Kurz vor der Stille darf nichts Langes mehr anschlagen.
		var schlag := float(s.t) / float(_plan_s)
		if float(s.t) >= float(_marken.details) and (absf(schlag - roundf(schlag)) > 0.1 or float(s.t) > float(_marken.stille) - 0.1):
			gewicht = minf(gewicht, 0.6)
		name = "bau_stein_gross" if gewicht >= 0.75 else "bau_stein_mittel" if gewicht >= 0.4 else "bau_stein_klein"
	# Zum Ende hin eine Spur lauter, dazu jeder Stein nach seinem Gewicht
	var weg := clampf(inverse_lerp(float(_marken.aufbau), float(_marken.schluss), float(s.t)), 0.0, 1.0)
	_schlagen(name, s.ort, float(art[1]) - 7.0 * (1.0 - gewicht) + 2.0 * weg + STEIN_DB if name != "bau_schluss" else float(art[1]))

func _schlagen(name: String, ort: Vector3, db: float) -> void:
	var ton: AudioStream = _klang.waehle(name)
	if ton == null:
		return
	var g := _stimmen[_dran]
	_dran = (_dran + 1) % STIMMEN
	if name == "bau_schluss": # überall gleich groß, egal wo die Kamera steht
		ort = Vector3.INF
	if g.playing:
		g.stop()
	g.stream = ton
	g.pitch_scale = 1.0 if not ort.is_finite() else randf_range(0.985, 1.015)
	g.volume_db = db
	g.max_db = clampf(db, -24.0, 6.0) # ohne das wäre in der Nähe jeder Schlag gleich laut
	var kamera := get_viewport().get_camera_3d()
	g.global_position = ort if ort.is_finite() else (kamera.global_position if kamera else Vector3.ZERO)
	g.unit_size = 140.0 if ort.is_finite() else 900.0
	g.play()

func _pegel_setzen(wert: float) -> void:
	_pegel = wert
	_klang.bus_setzen("BauMusik", wert, MUSIK_DB)
	_klang.bus_setzen("BauEffekte", wert, BAU_DB)

func _ende() -> void:
	set_process(false)
	if _pegel <= 0.0:
		_schweigen() # sonst dürfen Hall und Schlusston in Ruhe ausklingen
	_klang.leiser(false)
	fertig.emit()

func _schweigen() -> void:
	_anhalten(false) # angehaltene Töne gelten als "spielt nicht" und liefen sonst im nächsten Bau weiter
	for g: Node in [_musik, _grollen] + _stimmen:
		g.stop()
