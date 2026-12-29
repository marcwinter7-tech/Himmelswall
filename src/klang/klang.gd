extends Node
## Alle Töne des Spiels: Effekte, Musik und Umgebung. Die Dateien baut werkzeuge/klang/bauen.py.
## Höchstens 24 Effekte klingen gleichzeitig, danach muss der älteste weichen.
## Geblendet wird nur über Busse: Die Lautstärke laufender Töne zu verändern, kann Godot selten zum Absturz bringen.

const ORDNER := "res://assets/klang/"
const STIMMEN_FLACH := 10 ## ohne Ort: eigene Waffe, Menüs, Münzen
const STIMMEN_RAUM := 14 ## mit Ort in der Welt
const HOERWEITE := 220.0 ## weiter weg wird gar nicht erst abgespielt
const REICHWEITE := 320.0 ## hier wäre die Lautstärke null, bei 160 m hört man Treffer noch leise
const EFFEKTE_GRUND := -4.0 ## Luft nach oben, damit auch Dauerfeuer den Begrenzer kaum braucht
const MUSIK_GRUND := -3.0 ## Musik liegt etwas unter den Effekten

## Name: [Varianten, Mindestabstand in s, Streuung der Tonhöhe, Weite in m (bis dahin volle Lautstärke), wichtig (wird nicht verdrängt)]
const TABELLE := {
	"bogen_spannen": [2, 0.10, 0.03, 12.0, false], "bogen_schuss": [4, 0.03, 0.04, 16.0, false],
	"pistole_schuss": [4, 0.03, 0.03, 22.0, false], "pistole_laden": [1, 0.20, 0.02, 10.0, false], "pistole_leer": [1, 0.08, 0.03, 10.0, false],
	"treffer": [4, 0.035, 0.07, 70.0, false], "treffer_schwach": [4, 0.05, 0.02, 90.0, false], "treffer_front": [3, 0.05, 0.05, 70.0, false],
	"brocken_tot": [4, 0.04, 0.07, 75.0, false], "brocken_schritt": [3, 0.06, 0.08, 26.0, false],
	"anfuehrer_ruf": [2, 1.00, 0.04, 70.0, true], "anfuehrer_tot": [1, 0.50, 0.02, 80.0, true],
	"explosion": [3, 0.05, 0.06, 80.0, false], "panzer_bricht": [2, 0.08, 0.05, 80.0, false],
	"wurf": [2, 0.10, 0.06, 65.0, false], "einschlag": [3, 0.06, 0.05, 24.0, false], "splitter_fall": [3, 0.05, 0.10, 24.0, false],
	"getroffen": [2, 0.10, 0.04, 14.0, false], "benommen": [1, 0.40, 0.0, 14.0, false], "aufhelfen": [1, 0.30, 0.0, 14.0, false],
	"turm_schuss": [4, 0.05, 0.05, 14.0, false],
	"glocke": [1, 0.40, 0.0, 26.0, true], "dorfglocke": [1, 1.00, 0.0, 90.0, true], "welle_start": [1, 1.00, 0.0, 60.0, true],
	"gehalten": [1, 1.00, 0.0, 60.0, true], "durchbruch": [1, 1.00, 0.0, 60.0, true], "hochbau": [1, 1.00, 0.0, 80.0, true],
	"stein_setzen": [3, 0.05, 0.06, 26.0, false], "schritt": [4, 0.12, 0.06, 7.0, false], "sprung": [2, 0.10, 0.05, 8.0, false],
	"landen": [2, 0.10, 0.05, 9.0, false], "schluss": [1, 1.00, 0.0, 90.0, true],
	"muenze": [4, 0.045, 0.03, 14.0, false], "kauf": [1, 0.10, 0.0, 18.0, true], "geht_nicht": [1, 0.15, 0.0, 14.0, false],
	"knopf": [1, 0.04, 0.02, 14.0, false], "knopf_drueber": [1, 0.04, 0.03, 14.0, false], "menue_auf": [1, 0.10, 0.0, 14.0, false],
	"menue_zu": [1, 0.10, 0.0, 14.0, false], "skill": [1, 0.10, 0.0, 14.0, true], "skillpunkte": [1, 0.50, 0.0, 14.0, true],
}
## Wer hier steht, bricht beim Abspielen den anderen ab
const BEENDET := {"bogen_schuss": "bogen_spannen", "pistole_schuss": "pistole_laden"}

## Ein Takt aller Stücke dauert 10/3 s (Tempo 72, die schnellen Stücke spielen doppelt so schnell).
const TAKT := 10.0 / 3.0
## Diese Stücke sind gleich lang und werden an derselben Stelle weitergespielt
const GLEICHER_LAUF := ["pause", "welle", "anfuehrer"]
const BLENDE := {"titel": 2.0, "pause": 2.6, "welle": 1.1, "anfuehrer": 0.9, "schluss": 1.5, "": 2.2}

var _einstellungen: RefCounted
var _toene := {} ## Name: Array[AudioStream]
var _zuletzt := {} ## Name: Zeit des letzten Abspielens in ms
var _letzte_wahl := {}
var _flach: Array[Dictionary] = [] ## je Stimme {geber, name, seit, bis, wichtig}
var _raum: Array[Dictionary] = []

var _spieler: Array[AudioStreamPlayer] = [] ## zwei Musikspieler, die sich abwechseln
var _pegel := [0.0, 0.0]
var _ziel := [0.0, 0.0]
var _vorn := 0
var _musik := ""
var _blende := 1.0

var _umgebung := {} ## "wind", "dorf": AudioStreamPlayer
var _umgebung_pegel := {"wind": 0.0, "dorf": 0.0}
var _umgebung_ziel := {"wind": 0.0, "dorf": 0.0}

func einrichten(einstellungen: RefCounted) -> void:
	_einstellungen = einstellungen
	process_mode = Node.PROCESS_MODE_ALWAYS
	_busse_anlegen()
	if _toene.is_empty():
		_laden()
	if _einstellungen and not _einstellungen.is_connected("geaendert", _geaendert):
		_einstellungen.connect("geaendert", _geaendert)
	_lautstaerken()
	set_process(false)

# --- Aufbau ---

func _busse_anlegen() -> void:
	for b: Array in [["Effekte", "Master"], ["Musik", "Master"], ["MusikA", "Musik"], ["MusikB", "Musik"], ["Wind", "Effekte"], ["Dorf", "Effekte"]]:
		if AudioServer.get_bus_index(b[0]) < 0:
			var i := AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, b[0])
			AudioServer.set_bus_send(i, b[1])
	if AudioServer.get_bus_effect_count(0) == 0:
		var sicher := AudioEffectHardLimiter.new() # fängt es ab, wenn 24 Stimmen auf einmal laut werden
		sicher.ceiling_db = -0.8
		AudioServer.add_bus_effect(0, sicher)

func _laden() -> void:
	for name: String in TABELLE:
		var liste: Array[AudioStream] = []
		for i in int(TABELLE[name][0]):
			var stamm := ORDNER + "effekte/" + (name if TABELLE[name][0] == 1 else "%s_%d" % [name, i + 1])
			for ende: String in [".wav", ".ogg"]:
				if ResourceLoader.exists(stamm + ende):
					liste.append(load(stamm + ende))
					break
		if liste.size() != TABELLE[name][0]:
			push_warning("Klang fehlt: " + name)
		_toene[name] = liste
	for i in STIMMEN_FLACH:
		var g := AudioStreamPlayer.new()
		g.bus = "Effekte"
		add_child(g)
		_flach.append({"geber": g, "name": "", "seit": 0, "bis": 0, "wichtig": false})
	for i in STIMMEN_RAUM:
		var g := AudioStreamPlayer3D.new()
		g.bus = "Effekte"
		g.max_distance = REICHWEITE
		g.panning_strength = 0.85
		g.attenuation_filter_cutoff_hz = 4500.0 # ferne Schläge klingen dumpfer
		g.attenuation_filter_db = -14.0
		add_child(g)
		_raum.append({"geber": g, "name": "", "seit": 0, "bis": 0, "wichtig": false})
	for i in 2:
		var g := AudioStreamPlayer.new()
		g.bus = ["MusikA", "MusikB"][i]
		add_child(g)
		_spieler.append(g)
	for name: String in ["wind", "dorf"]:
		var g := AudioStreamPlayer.new()
		g.bus = name.capitalize()
		g.stream = load(ORDNER + "umgebung/%s.ogg" % name)
		add_child(g)
		_umgebung[name] = g
	# Musik gleich mitladen, damit beim ersten Wechsel nichts stockt
	for name: String in BLENDE:
		if name != "":
			_toene["musik:" + name] = [load(ORDNER + "musik/%s.ogg" % name)]

# --- Lautstärken ---

func _geaendert(name: String) -> void:
	if name.begins_with("laut_"):
		_lautstaerken()

func _lautstaerken() -> void:
	_bus_setzen("Master", _wert("laut_gesamt", 0.8))
	_bus_setzen("Effekte", _wert("laut_effekte", 0.9), EFFEKTE_GRUND)
	_bus_setzen("Musik", _wert("laut_musik", 0.6), MUSIK_GRUND)
	for i in 2:
		_bus_setzen(["MusikA", "MusikB"][i], sin(_pegel[i] * PI * 0.5))

func _wert(name: String, sonst: float) -> float:
	return clampf(float(_einstellungen.get("werte").get(name, sonst)), 0.0, 1.0) if _einstellungen else sonst

func _bus_setzen(name: String, linear: float, dazu := 0.0) -> void:
	var i := AudioServer.get_bus_index(name)
	var db := linear_to_db(maxf(linear, 0.0001)) + dazu
	if i >= 0 and not is_equal_approx(AudioServer.get_bus_volume_db(i), db):
		AudioServer.set_bus_volume_db(i, db)
		AudioServer.set_bus_mute(i, linear <= 0.001)

# --- Effekte ---

## Spielt einen Klang. Mit ort (Vector3) klingt er in der Welt, ohne direkt am Ohr. hoehe verändert Tempo und Tonhöhe.
func spiele(name: String, ort: Variant = null, laut_db := 0.0, hoehe := 1.0) -> void:
	if not _toene.has(name) or not TABELLE.has(name) or _toene[name].is_empty():
		if not _toene.is_empty():
			push_warning("Unbekannter Klang: " + name)
		return
	var art: Array = TABELLE[name]
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(_zuletzt.get(name, -100000)) < int(float(art[1]) * 1000.0):
		return
	if ort is Vector3 and is_inside_tree():
		var kamera := get_viewport().get_camera_3d()
		if kamera and kamera.global_position.distance_to(ort) > HOERWEITE:
			return
	_zuletzt[name] = jetzt
	if BEENDET.has(name) and ort == null:
		stille(BEENDET[name])
	var ton := _waehle(name)
	var tempo := maxf(0.05, hoehe * (1.0 + randf_range(-1.0, 1.0) * float(art[2])))
	var stimme := _freie_stimme(_raum if ort is Vector3 else _flach, jetzt)
	stimme.name = name
	stimme.seit = jetzt
	stimme.bis = jetzt + int(ton.get_length() / tempo * 1000.0) + 60
	stimme.wichtig = art[4]
	var geber: Node = stimme.geber
	if geber.playing:
		geber.stop()
	geber.stream = ton
	geber.pitch_scale = tempo
	if geber.volume_db != laut_db:
		geber.volume_db = laut_db
	if ort is Vector3:
		geber.global_position = ort
		geber.unit_size = art[3]
		geber.max_db = clampf(laut_db, -24.0, 6.0) # ohne das wäre in der Nähe jeder Klang gleich laut
	geber.play()

## Bricht einen Klang ohne Ort ab, zum Beispiel wenn der Bogen wieder entspannt wird.
func stille(name: String) -> void:
	for s in _flach:
		if s.name == name and s.geber.playing:
			s.geber.stop()
			s.bis = 0

func _waehle(name: String) -> AudioStream:
	var liste: Array = _toene[name]
	var i := randi() % liste.size()
	if liste.size() > 1 and i == int(_letzte_wahl.get(name, -1)):
		i = (i + 1) % liste.size()
	_letzte_wahl[name] = i
	return liste[i]

func _freie_stimme(stimmen: Array[Dictionary], jetzt: int) -> Dictionary:
	var alt: Dictionary = {}
	for s in stimmen:
		if s.bis <= jetzt:
			return s
		if not s.wichtig and (alt.is_empty() or s.seit < alt.seit):
			alt = s
	if alt.is_empty():
		alt = stimmen[0]
		for s in stimmen:
			if s.seit < alt.seit:
				alt = s
	return alt

func klingen() -> int:
	var jetzt := Time.get_ticks_msec()
	return (_flach + _raum).filter(func(s: Dictionary) -> bool: return s.bis > jetzt).size()

# --- Musik ---

## Blendet weich zu einem Stück über, "" blendet aus. Pause, Welle und Anführer laufen an derselben Stelle im Takt weiter.
func musik(name: String) -> void:
	if name == _musik or _spieler.is_empty():
		return
	if name != "" and not _toene.has("musik:" + name):
		push_warning("Unbekannte Musik: " + name)
		return
	var alt := _spieler[_vorn]
	var stelle := 0.0
	if alt.playing and _musik != "" and _musik != "schluss" and name != "schluss":
		stelle = alt.get_playback_position()
		if not (name in GLEICHER_LAUF and _musik in GLEICHER_LAUF):
			stelle = fmod(stelle, TAKT)
	_musik = name
	_ziel[_vorn] = 0.0
	_blende = BLENDE[name]
	if name != "":
		_vorn = 1 - _vorn
		var neu := _spieler[_vorn]
		if neu.playing:
			neu.stop()
		_pegel[_vorn] = 0.0 if alt.playing else 0.6
		_ziel[_vorn] = 1.0
		_lautstaerken()
		neu.stream = _toene["musik:" + name][0]
		neu.play(stelle)
	set_process(true)

# --- Umgebung ---

## Wind, Vögel und das Dorf. stimmung 0.7 bis 1: Geht es dem Dorf schlecht, wird es unten still. Unter 0 blendet alles aus.
func umgebung(stimmung: float) -> void:
	if _umgebung.is_empty():
		return
	var gut := clampf(inverse_lerp(0.7, 1.0, stimmung), 0.0, 1.0)
	_umgebung_ziel.wind = 0.0 if stimmung < 0.0 else lerpf(1.0, 0.8, gut)
	_umgebung_ziel.dorf = 0.0 if stimmung < 0.0 else lerpf(0.12, 1.0, gut)
	for name: String in _umgebung:
		if _umgebung_ziel[name] > 0.0 and not _umgebung[name].playing:
			_umgebung_pegel[name] = 0.0
			_bus_setzen(name.capitalize(), 0.0)
			_umgebung[name].play(randf() * 30.0)
	set_process(true)

func _process(delta: float) -> void:
	var fertig := true
	for i in 2:
		if _pegel[i] != _ziel[i]:
			_pegel[i] = move_toward(_pegel[i], _ziel[i], delta / _blende)
			_bus_setzen(["MusikA", "MusikB"][i], sin(_pegel[i] * PI * 0.5))
			fertig = false
		elif _pegel[i] == 0.0 and _spieler[i].playing:
			_spieler[i].stop()
	for name: String in _umgebung:
		if _umgebung_pegel[name] != _umgebung_ziel[name]:
			_umgebung_pegel[name] = move_toward(_umgebung_pegel[name], _umgebung_ziel[name], delta / 3.0)
			_bus_setzen(name.capitalize(), _umgebung_pegel[name])
			fertig = false
		elif _umgebung_pegel[name] == 0.0 and _umgebung[name].playing:
			_umgebung[name].stop()
	if fertig:
		set_process(false)
