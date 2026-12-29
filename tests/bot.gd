extends Node
## Ein automatischer Spieler für Tests. Bedient die Spielfigur wie ein Mensch: zielt mit Vorhalt und kleinen Fehlern,
## weicht Würfen aus, geht einkaufen und läutet danach die Glocke. Nur mit --bot aktiv.

const Geschosse := preload("res://src/logik/geschosse.gd")
const Waffe := preload("res://src/logik/waffe.gd")
const Werte := preload("res://src/daten/werte.gd")
const Orte := preload("res://src/daten/orte.gd")
const Skilltree := preload("res://src/daten/skilltree.gd")
const SKILLS := ["schnelle_finger", "zwei_finger", "adleraugen", "groessere_trommel", "gute_schule", "beidhaendig", "ruhige_hand"]

var guete := 0.6 ## 0 schlecht bis 1 sehr gut
var kauft := true
var laeutet := true
var nur_pistole := false
var _sitzung: Node
var _spieler: Node
var _ziel := -1
var _fehler := Vector2.ZERO
var _blick := Vector2.ZERO
var _denken := 2.0
var _reagieren := 0.0
var _weg_x := 0.0
var _warnung := 0.0
var _ruhe := 0.0 ## so lange ist schon Ruhe

func einrichten(sitzung: Node, spieler: Node) -> void:
	_sitzung = sitzung
	_spieler = spieler
	_spieler.bot = true
	_weg_x = Orte.startplatz(sitzung.ich - 1).x
	sitzung.ereignis.connect(func(name: String, w: Array) -> void:
		if name == "wurf" and absf(w[2].x - _spieler.kamera.global_position.x) < 3.0 and randf() < guete:
			_weg_x = clampf(w[2].x + (4.0 if randf() < 0.5 else -4.0), -7.5, 7.5)
			_warnung = 2.5)

func _process(delta: float) -> void:
	if _sitzung == null or _sitzung.team == null or not _sitzung.spieler.has(_sitzung.ich):
		return
	var e: Dictionary = _spieler.eingabe
	_warnung -= delta
	_denken -= delta
	_ruhe = _ruhe + delta if _sitzung.phase == "pause" else 0.0
	if _denken <= 0.0:
		_denken = randf_range(1.2, 2.5)
		if not (kauft and _einkaufen()) and laeutet and _ruhe > 4.0 and _sitzung.abstimmung.is_empty():
			_sitzung.glocke()
		if not _sitzung.abstimmung.is_empty() and not _sitzung.ich in _sitzung.abstimmung.ja:
			_sitzung.stimme(true)
	var ort: Vector3 = _spieler.kamera.global_position
	var hin := _weg_x - ort.x
	e.lauf = Vector2(clampf(hin, -1.0, 1.0) if absf(hin) > 0.4 else 0.0, -1.0 if ort.z > 1.6 else 0.0).rotated(_spieler.gier)
	e.rennen = _warnung > 0.0
	var ziel: RefCounted = null
	for b: RefCounted in _sitzung.brocken.values():
		if ziel == null or _dringend(b) > _dringend(ziel):
			ziel = b
	if ziel == null or _sitzung.phase != "welle":
		e.abzug = false
		_blick = _blick.lerp(Vector2(0.0, -0.05), 1.0 - exp(-delta * 2.0))
		e.blick = _blick
		return
	if ziel.id != _ziel:
		_ziel = ziel.id
		_reagieren = lerpf(0.7, 0.25, guete)
		_neuer_fehler()
	_reagieren -= delta
	var w: RefCounted = _spieler.waffe()
	var weit := ort.distance_to(ziel.ort)
	if "pistole" in _sitzung.team.d.waffen:
		var soll := 1 if weit < 52.0 or nur_pistole else 0
		if (_sitzung.team.d.waffen[soll] as String) != w.art and w.ladung < 0.1:
			_spieler.waffe_nehmen(soll)
	var f := Waffe.flug(w.art, 1.0, _sitzung.team)
	var punkt: Vector3 = ziel.schwachpunkt() if guete > 0.75 else ziel.mitte()
	var r := Geschosse.vorhalt(ort, punkt, ziel.bewegung(), f[0], f[1])
	var soll_blick := Vector2(atan2(-r.x, -r.z), asin(clampf(r.y, -1.0, 1.0))) + _fehler
	_blick.x = lerp_angle(_blick.x, soll_blick.x, 1.0 - exp(-delta * 9.0))
	_blick.y = lerpf(_blick.y, soll_blick.y, 1.0 - exp(-delta * 9.0))
	e.blick = _blick
	var gut := absf(angle_difference(_blick.x, soll_blick.x)) < 0.012 and absf(_blick.y - soll_blick.y) < 0.012
	if w.hat_magazin():
		e.abzug = _reagieren <= 0.0 and gut
	else:
		var los: bool = w.ladung >= 1.0 and gut
		if los:
			_neuer_fehler()
		e.abzug = _reagieren <= 0.0 and not los
	e.zielen = weit > 70.0

func _neuer_fehler() -> void:
	var s := lerpf(0.028, 0.003, guete)
	_fehler = Vector2(randfn(0.0, s), randfn(0.0, s * 0.7))

func _dringend(b: RefCounted) -> float:
	return b.z + (100.0 if b.art == "werfer" else 0.0)

## Kauft höchstens eine Sache. false, wenn es nichts zu kaufen gibt.
func _einkaufen() -> bool:
	var t: RefCounted = _sitzung.team
	for id: String in SKILLS:
		if Skilltree.skill(id).aktiv and t.sperre("skill:" + id) == "":
			_sitzung.kaufen("skill:" + id)
			return true
	if _sitzung.phase != "pause":
		return false
	var liste: Array = ["schmiede", "werkstatt"]
	if t.d.stock >= 2 and not "pistole" in t.d.waffen:
		liste = ["waffe:pistole"]
	elif t.d.stock >= 2 and t.d.tuerme.is_empty():
		liste = ["turm:schuetzenturm"]
	elif t.anfuehrer_besiegt(int(t.d.stock)) and not t.d.abschnitt_fertig:
		liste = ["stockwerk"]
	elif not t.d.tuerme.is_empty() and t.preis("werkstatt") < t.preis("schmiede"):
		liste.reverse()
	for id: String in liste:
		if t.sperre(id) == "" and not (id == "stockwerk" and not _sitzung.abstimmung.is_empty()):
			_sitzung.kaufen(id)
			return true
	return false
