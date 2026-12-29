extends Node
## Alle Töne des Spiels: Effekte, Musik und Umgebung. Die Dateien baut werkzeuge/klang/bauen.py.
## Höchstens 24 Effekte klingen gleichzeitig, danach muss der älteste weichen.
## Brocken klingen über brockenklang.gd, der Hochbau über hochbauklang.gd.
## Busse: Alltag (Kampf) wird kurz leiser, sobald auf Gefahr etwas klingt. So hört man jede Warnung auch im Getümmel.
## Geblendet wird nur über Busse: Die Lautstärke laufender Töne zu verändern, kann Godot selten zum Absturz bringen.

signal brocken_laut(id: int, dauer: float) ## ein Brocken gibt gerade einen Laut von sich

const Brockenklang := preload("res://src/klang/brockenklang.gd")
const Hochbauklang := preload("res://src/klang/hochbauklang.gd")
const ORDNER := "res://assets/klang/"
const STIMMEN_FLACH := 10 ## ohne Ort: eigene Waffe, Menüs, Münzen
const STIMMEN_RAUM := 14 ## mit Ort in der Welt
const FREI_FUER_WICHTIGES := 4 ## so viele Raumstimmen darf der Alltag nie belegen
const HOERWEITE := 220.0 ## weiter weg wird gar nicht erst abgespielt
const REICHWEITE := 320.0 ## hier wäre die Lautstärke null, bei 160 m hört man Treffer noch leise
const EFFEKTE_GRUND := -4.0 ## Luft nach oben, damit auch Dauerfeuer den Begrenzer kaum braucht
const MUSIK_GRUND := -3.0 ## Musik liegt etwas unter den Effekten

## Diese Klänge warnen und drücken den Alltag kurz weg
const GEFAHR := ["werfer_ausholen", "mauer_hieb", "hieb_gross", "anfuehrer_ruf", "einschlag"]
const GEDUCKT := -5.0
## So viele gleiche dürfen auf einmal klingen, sonst gilt GLEICHE
const GLEICHE := 4
const HOECHSTENS := {"laeufer_schritt": 3, "panzerling_schritt": 2, "werfer_schritt": 2, "laeufer_laut": 2, "auftauchen": 3, "platten_klappern": 2, "splitter_fall": 2, "mauer_hieb": 2}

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
	# Brocken: Treffer und Tod nach Stoff, Stimme und Schritte nach Art
	"treffer_stein": [4, 0.035, 0.07, 70.0, false], "treffer_schiefer": [3, 0.035, 0.06, 70.0, false], "treffer_lehm": [3, 0.035, 0.06, 70.0, false],
	"tot_stein": [4, 0.04, 0.07, 75.0, false], "tot_schiefer": [3, 0.04, 0.06, 80.0, false], "tot_lehm": [3, 0.04, 0.06, 80.0, false],
	"laeufer_laut": [6, 0.50, 0.04, 26.0, false], "panzerling_laut": [4, 0.80, 0.04, 28.0, false], "werfer_laut": [4, 0.80, 0.04, 34.0, false], "anfuehrer_laut": [3, 2.00, 0.03, 60.0, false],
	"laeufer_schritt": [5, 0.05, 0.08, 15.0, false], "panzerling_schritt": [4, 0.09, 0.06, 20.0, false], "werfer_schritt": [4, 0.09, 0.06, 20.0, false], "anfuehrer_schritt": [4, 0.15, 0.05, 40.0, false],
	"werfer_ausholen": [3, 0.25, 0.04, 75.0, true], "mauer_hieb": [4, 0.28, 0.05, 40.0, true], "hieb_gross": [3, 0.40, 0.04, 60.0, true],
	"auftauchen": [3, 0.12, 0.06, 70.0, false], "platten_klappern": [3, 0.15, 0.06, 24.0, false],
	"vorlauf": [1, 0.30, 0.0, 30.0, true], "glocke_ruhe": [2, 4.00, 0.02, 9.0, false],
}
## Diese spielt nur der Hochbau ab: Name: Varianten
const BAU := {"bau_ruck": 1, "bau_stein_gross": 5, "bau_stein_mittel": 6, "bau_stein_klein": 6, "bau_pfeiler": 2, "bau_gesims": 3, "bau_banner": 2, "bau_schluss": 1}
## Fehlt eine Datei noch, klingt so lange die hier genannte, "" heißt still
const ERSATZ := {
	"treffer_stein": "treffer", "treffer_schiefer": "treffer", "treffer_lehm": "treffer", "tot_stein": "brocken_tot", "tot_schiefer": "brocken_tot", "tot_lehm": "brocken_tot",
	"laeufer_schritt": "brocken_schritt", "panzerling_schritt": "brocken_schritt", "werfer_schritt": "brocken_schritt", "anfuehrer_schritt": "brocken_schritt",
	"mauer_hieb": "brocken_schritt", "hieb_gross": "brocken_schritt", "auftauchen": "splitter_fall", "platten_klappern": "splitter_fall", "vorlauf": "knopf",
	"bau_ruck": "stein_setzen", "bau_stein_gross": "stein_setzen", "bau_stein_mittel": "stein_setzen", "bau_stein_klein": "stein_setzen", "bau_pfeiler": "stein_setzen", "bau_gesims": "stein_setzen", "bau_schluss": "einschlag",
	"bau_banner": "", "laeufer_laut": "", "panzerling_laut": "", "werfer_laut": "", "anfuehrer_laut": "", "werfer_ausholen": "", "glocke_ruhe": "",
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

var _brockenklang: Brockenklang
var _bau: Hochbauklang
var _gefahr_bis := 0 ## so lange (ms) bleibt der Alltag geduckt
var _duck := 0.0 ## 0 = offen, 1 = ganz geduckt
var _bau_leiser := false
var _bau_duck := 0.0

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
	if _bau == null:
		_brockenklang = Brockenklang.new()
		add_child(_brockenklang)
		_brockenklang.einrichten(self)
		_bau = Hochbauklang.new()
		add_child(_bau)
		_bau.einrichten(self)
	set_process(false)

## Was ein Brocken tut, wird hier gemeldet. was: auftauchen, schritt, holt_aus, wurf, hieb, treffer, schwach, front, taumeln, tot, ruf, schuetteln.
## ort null heißt eigener Treffer, direkt am Ohr. Man darf beliebig oft melden, aussortiert wird in brockenklang.gd.
func brocken(was: String, b: RefCounted, ort: Variant = null, staerke := 1.0) -> void:
	_brockenklang.melden(was, b, ort, staerke)

## Eine Partie beginnt (oder endet mit null): Danach geben die Brocken von sich aus leise Laute.
func partie(sitzung: Node) -> void:
	_brockenklang.anmelden(sitzung)

func hochbau() -> Hochbauklang:
	return _bau

# --- Aufbau ---

func _busse_anlegen() -> void:
	for b: Array in [["Effekte", "Master"], ["Musik", "Master"], ["MusikA", "Musik"], ["MusikB", "Musik"], ["Wind", "Effekte"], ["Dorf", "Effekte"],
			["Alltag", "Effekte"], ["Gefahr", "Effekte"], ["BauEffekte", "Effekte"], ["BauMusik", "Musik"]]:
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
	var zahlen := BAU.duplicate()
	for name: String in TABELLE:
		zahlen[name] = TABELLE[name][0]
	for name: String in zahlen:
		_toene[name] = _dateien(name, zahlen[name])
	for name: String in zahlen:
		if _toene[name].is_empty():
			_toene[name] = _toene.get(ERSATZ.get(name, ""), _toene[name])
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

func _dateien(name: String, zahl: int) -> Array[AudioStream]:
	var liste: Array[AudioStream] = []
	for i in zahl:
		var stamm := ORDNER + "effekte/" + (name if zahl == 1 else "%s_%d" % [name, i + 1])
		for ende: String in [".wav", ".ogg"]:
			if ResourceLoader.exists(stamm + ende):
				liste.append(load(stamm + ende))
				break
	if liste.size() != zahl and not (liste.is_empty() and ERSATZ.has(name)):
		push_warning("Klang fehlt: " + name)
	return liste

# --- Lautstärken ---

func _geaendert(name: String) -> void:
	if name.begins_with("laut_"):
		_lautstaerken()

func _lautstaerken() -> void:
	bus_setzen("Master", _wert("laut_gesamt", 0.8))
	bus_setzen("Effekte", _wert("laut_effekte", 0.9), EFFEKTE_GRUND)
	bus_setzen("Musik", _wert("laut_musik", 0.6), MUSIK_GRUND)
	for i in 2:
		bus_setzen(["MusikA", "MusikB"][i], sin(_pegel[i] * PI * 0.5))

## Beim Hochbau treten Wind, Dorf und Kampf zurück
func leiser(an: bool) -> void:
	_bau_leiser = an
	set_process(true)

func _wert(name: String, sonst: float) -> float:
	return clampf(float(_einstellungen.get("werte").get(name, sonst)), 0.0, 1.0) if _einstellungen else sonst

func bus_setzen(name: String, linear: float, dazu := 0.0) -> void:
	var i := AudioServer.get_bus_index(name)
	var db := linear_to_db(maxf(linear, 0.0001)) + dazu
	if i >= 0 and not is_equal_approx(AudioServer.get_bus_volume_db(i), db):
		AudioServer.set_bus_volume_db(i, db)
		AudioServer.set_bus_mute(i, linear <= 0.001)

# --- Effekte ---

## Spielt einen Klang. Mit ort (Vector3) klingt er in der Welt, ohne direkt am Ohr. hoehe verändert Tempo und Tonhöhe.
## Liefert die Dauer in Sekunden, 0 heißt: wurde ausgelassen (zu weit weg, gerade erst gespielt oder schon genug davon).
func spiele(name: String, ort: Variant = null, laut_db := 0.0, hoehe := 1.0) -> float:
	if not _toene.has(name) or not TABELLE.has(name) or _toene[name].is_empty():
		if not _toene.is_empty():
			if not (TABELLE.has(name) and _toene.has(name)):
				push_warning("Unbekannter Klang: " + name)
		return 0.0
	var art: Array = TABELLE[name]
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(_zuletzt.get(name, -100000)) < int(float(art[1]) * 1000.0):
		return 0.0
	if ort is Vector3 and is_inside_tree():
		var kamera := get_viewport().get_camera_3d()
		if kamera and kamera.global_position.distance_to(ort) > HOERWEITE:
			return 0.0
	var stimmen := _raum if ort is Vector3 else _flach
	var gleich := 0
	for s in stimmen:
		if s.name == name and s.bis > jetzt:
			gleich += 1
	if gleich >= int(HOECHSTENS.get(name, GLEICHE)) and not art[4]:
		if HOECHSTENS.has(name):
			return 0.0
		_aelteste(stimmen, name).bis = 0 # der älteste gleiche macht Platz, der neue ist wichtiger
	_zuletzt[name] = jetzt
	if BEENDET.has(name) and ort == null:
		stille(BEENDET[name])
	var ton := waehle(name)
	var tempo := maxf(0.05, hoehe * (1.0 + randf_range(-1.0, 1.0) * float(art[2])))
	var stimme := _freie_stimme(stimmen, jetzt, art[4])
	stimme.name = name
	stimme.seit = jetzt
	stimme.bis = jetzt + int(ton.get_length() / tempo * 1000.0) + 60
	stimme.wichtig = art[4]
	var geber: Node = stimme.geber
	if geber.playing:
		geber.stop()
	geber.stream = ton
	geber.bus = "Gefahr" if name in GEFAHR else "Alltag" if ort is Vector3 or not art[4] else "Effekte"
	geber.pitch_scale = tempo
	if geber.volume_db != laut_db:
		geber.volume_db = laut_db
	if ort is Vector3:
		geber.global_position = ort
		geber.unit_size = art[3]
		geber.max_db = clampf(laut_db, -24.0, 6.0) # ohne das wäre in der Nähe jeder Klang gleich laut
	geber.play()
	if name in GEFAHR:
		_gefahr_bis = maxi(_gefahr_bis, jetzt + mini(900, int(ton.get_length() * 700.0)))
		set_process(true)
	return ton.get_length() / tempo

## Bricht einen Klang ohne Ort ab, zum Beispiel wenn der Bogen wieder entspannt wird.
func stille(name: String) -> void:
	for s in _flach:
		if s.name == name and s.geber.playing:
			s.geber.stop()
			s.bis = 0

func waehle(name: String) -> AudioStream:
	var liste: Array = _toene.get(name, [])
	if liste.is_empty():
		return null
	var i := randi() % liste.size()
	if liste.size() > 1 and i == int(_letzte_wahl.get(name, -1)):
		i = (i + 1) % liste.size()
	_letzte_wahl[name] = i
	return liste[i]

func _aelteste(stimmen: Array[Dictionary], name: String) -> Dictionary:
	var alt: Dictionary = {}
	for s in stimmen:
		if s.name == name and s.bis > 0 and (alt.is_empty() or s.seit < alt.seit):
			alt = s
	return alt

## Wichtiges findet immer Platz: Alltag darf nur einen Teil der Raumstimmen belegen und wird als Erstes verdrängt.
func _freie_stimme(stimmen: Array[Dictionary], jetzt: int, wichtig: bool) -> Dictionary:
	var frei: Dictionary = {}
	var alt: Dictionary = {}
	var alltag := 0
	for s in stimmen:
		if s.bis <= jetzt:
			frei = s
		elif not s.wichtig:
			alltag += 1
			if alt.is_empty() or s.seit < alt.seit:
				alt = s
	var voll := not wichtig and is_same(stimmen, _raum) and alltag >= STIMMEN_RAUM - FREI_FUER_WICHTIGES
	if not frei.is_empty() and not voll:
		return frei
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
func musik(name: String, blende := -1.0) -> void:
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
	_blende = blende if blende > 0.0 else float(BLENDE[name])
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
			bus_setzen(name.capitalize(), 0.0)
			_umgebung[name].play(randf() * 30.0)
	set_process(true)

func _process(delta: float) -> void:
	var fertig := true
	for i in 2:
		if _pegel[i] != _ziel[i]:
			_pegel[i] = move_toward(_pegel[i], _ziel[i], delta / _blende)
			bus_setzen(["MusikA", "MusikB"][i], sin(_pegel[i] * PI * 0.5))
			fertig = false
		elif _pegel[i] == 0.0 and _spieler[i].playing:
			_spieler[i].stop()
	for name: String in _umgebung:
		if _umgebung_pegel[name] != _umgebung_ziel[name]:
			_umgebung_pegel[name] = move_toward(_umgebung_pegel[name], _umgebung_ziel[name], delta / 3.0)
			bus_setzen(name.capitalize(), _umgebung_pegel[name])
			fertig = false
		elif _umgebung_pegel[name] == 0.0 and _umgebung[name].playing:
			_umgebung[name].stop()
	var enge := 1.0 if Time.get_ticks_msec() < _gefahr_bis else 0.0
	var bau := 1.0 if _bau_leiser else 0.0
	if _duck != enge or _duck > 0.0 or _bau_duck != bau:
		_duck = move_toward(_duck, enge, delta * (14.0 if enge > _duck else 2.2))
		_bau_duck = move_toward(_bau_duck, bau, delta)
		bus_setzen("Alltag", 1.0, GEDUCKT * _duck - 8.0 * _bau_duck)
		fertig = false
	if fertig:
		set_process(false)
