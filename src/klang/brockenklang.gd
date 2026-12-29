extends Node
## Was man von den Brocken hört. Das Kampfbild meldet nur, was geschieht, hier wird daraus der Klang der Art und ihres Stoffs.
## Regel: Viele Brocken klingen nicht lauter, sondern es kommen weniger zu Wort. Nur die nächsten hört man laufen,
## und leise Laute von allein gibt es im ganzen Feld nur alle paar Sekunden. Gefahr (ausholen, Schlag auf die Mauer) geht immer vor.

const Werte := preload("res://src/daten/werte.gd")

## Art: Stoff für Treffer und Tod
const STOFF := {"laeufer": "stein", "panzerling": "schiefer", "werfer": "lehm"}
## Art: [bis zu dieser Entfernung hört man Schritte (m), bis hier leise Laute (m)]
const NAH := {"laeufer": [42.0, 50.0], "panzerling": [55.0, 55.0], "werfer": [55.0, 75.0], "anfuehrer": [170.0, 120.0]}
const LAUFENDE := 4 ## so viele hört man höchstens gleichzeitig laufen, immer die nächsten
const LAUT_PAUSE := [2.6, 6.0] ## Sekunden zwischen zwei leisen Lauten, egal wie viele Brocken da sind
const LAUT_WIEDER := 7000 ## ms, bis derselbe Brocken wieder etwas sagt

var _klang: Node
var _sitzung: Node
var _nahe := {} ## id: Rang nach Entfernung, 0 ist der nächste
var _zuletzt := {} ## id: wann er zuletzt einen Laut gab (ms)
var _bis_messen := 0.0
var _bis_laut := 4.0

func einrichten(klang: Node) -> void:
	_klang = klang
	set_process(false)

## Leise Laute gibt es nur, solange eine Partie läuft.
func anmelden(sitzung: Node) -> void:
	_sitzung = sitzung
	_nahe.clear()
	_zuletzt.clear()
	_bis_laut = 4.0
	set_process(sitzung != null)

static func gattung(art: String) -> String:
	return "anfuehrer" if art.begins_with("anfuehrer") else art

## was: siehe docs/SCHNITTSTELLEN.md. ort null heißt eigener Treffer, direkt am Ohr. staerke 0 bis 1.
func melden(was: String, b: RefCounted, ort: Variant, staerke: float) -> void:
	var art := gattung(b.art)
	var stoff: String = STOFF.get(b.art, "stein")
	var gross := art == "anfuehrer"
	var dort: Variant = ort if ort != null else b.ort
	match was:
		"schritt": _schritt(b, art, dort, staerke)
		"holt_aus":
			# Im Feld ist das die Warnung vor dem Wurf, an der Mauer genügt der Schlag selbst
			if Werte.BROCKEN[b.art].has("wurf"): # b.wurf kennt nur der Gastgeber
				_klang.spiele("werfer_ausholen", dort, 2.0 if gross else 0.0, 0.72 if gross else 1.0)
		"wurf": _klang.spiele("wurf", dort, 0.0, 0.8 if gross else 1.0)
		"hieb": _klang.spiele("hieb_gross" if gross else "mauer_hieb", dort, _db(staerke), {"laeufer": 1.12, "panzerling": 0.88}.get(art, 1.0))
		"treffer": _klang.spiele("treffer_" + stoff, ort, (-4.0 if ort == null else -3.0) + _db(staerke), 0.82 if gross else 1.0)
		"schwach": _klang.spiele("treffer_schwach", ort, -1.0)
		"front": _klang.spiele("treffer_front", ort, -4.0)
		"taumeln": _laut(b, art, 0.0, 0.9)
		"tot":
			if gross:
				_klang.spiele("anfuehrer_tot", dort, 3.0)
			else:
				_klang.spiele("tot_" + stoff, dort)
			_zuletzt.erase(b.id)
		"auftauchen": _klang.spiele("auftauchen", dort, 5.0 if gross else -2.0, 0.6 if gross else {"laeufer": 1.15}.get(art, 0.92))
		"landet": # der schwere Tritt, mit dem er nach dem Auftauchen aufsetzt. Weit draußen, darum kräftiger als ein Schritt.
			_klang.spiele(art + "_schritt", dort, (3.0 if gross else 6.0) + _db(staerke), 0.8)
		"schuetteln": _klang.spiele("platten_klappern" if art == "panzerling" else "splitter_fall", dort, 3.0 if gross else -3.0, 0.7 if gross else 1.0)
		"ruf": _klang.spiele("anfuehrer_ruf", dort, 2.0)
		_: push_warning("Unbekannte Meldung an den Brockenklang: " + was)

static func _db(staerke: float) -> float:
	return linear_to_db(clampf(staerke, 0.2, 1.0))

func _schritt(b: RefCounted, art: String, ort: Vector3, staerke: float) -> void:
	if art == "anfuehrer":
		_klang.spiele("anfuehrer_schritt", ort, _db(staerke))
		return
	var rang: int = _nahe.get(b.id, LAUFENDE)
	if rang >= LAUFENDE or _entfernung(ort) > NAH[art][0]:
		return
	# Je mehr mitlaufen, desto leiser jeder einzelne: Die Summe bleibt etwa gleich
	_klang.spiele(art + "_schritt", ort, _db(staerke) - 1.5 * minf(_nahe.size() - 1, LAUFENDE) - 1.0 * rang)

func _laut(b: RefCounted, art: String, laut: float, hoehe := 1.0) -> void:
	var dauer: float = _klang.spiele(art + "_laut", b.mitte(), laut, hoehe * (0.96 + 0.08 * fposmod(float(b.id) * 0.618, 1.0)))
	if dauer > 0.0: # jeder Brocken hat seine eigene Tonlage
		_zuletzt[b.id] = Time.get_ticks_msec()
		_klang.brocken_laut.emit(b.id, dauer)

func _entfernung(ort: Vector3) -> float:
	var kamera := get_viewport().get_camera_3d() if is_inside_tree() else null
	return kamera.global_position.distance_to(ort) if kamera else 0.0

func _process(delta: float) -> void:
	if not is_instance_valid(_sitzung):
		anmelden(null)
		return
	if _sitzung.angehalten and _sitzung.allein:
		return
	_bis_messen -= delta
	if _bis_messen <= 0.0:
		_bis_messen = 0.25
		_messen()
	_bis_laut -= delta
	if _bis_laut <= 0.0:
		_bis_laut = randf_range(LAUT_PAUSE[0], LAUT_PAUSE[1])
		_leiser_laut()

## Merkt sich, wer am nächsten ist. Anführer zählen nicht mit, die hört man immer.
func _messen() -> void:
	var liste: Array = []
	for b: RefCounted in _sitzung.brocken.values():
		var weit := _entfernung(b.ort)
		if not b.ist_anfuehrer() and weit <= NAH[b.art][0]:
			liste.append([weit, b.id])
	liste.sort()
	_nahe.clear()
	for i in liste.size():
		_nahe[liste[i][1]] = i

func _leiser_laut() -> void:
	var jetzt := Time.get_ticks_msec()
	var wahl: Array[RefCounted] = []
	for b: RefCounted in _sitzung.brocken.values():
		if _entfernung(b.ort) <= NAH[gattung(b.art)][1] and jetzt - int(_zuletzt.get(b.id, -LAUT_WIEDER)) >= LAUT_WIEDER:
			wahl.append(b)
	if not wahl.is_empty():
		var b: RefCounted = wahl.pick_random()
		_laut(b, gattung(b.art), -4.0)
	if _zuletzt.size() > 200:
		for id: int in _zuletzt.keys():
			if not _sitzung.brocken.has(id):
				_zuletzt.erase(id)
