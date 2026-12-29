extends "res://src/oberflaeche/kampf/bewegung/grund.gd"
## Panzerling: schwer und stur. Schiebt sich hinter seinem Schild vorwärts, jede Platte klappert nach. Treffer von vorn
## schluckt der Schild, er duckt sich nur. An der Schwachstelle bäumt er sich auf. An der Mauer scharrt er und rammt.
## Was die Werte am Körper bewirken, steht in assets/shader/brocken/panzerling.gdshaderinc.

const FIGUR := preload("res://assets/shader/brocken/panzerling.gdshader")
const UMRISS := preload("res://assets/shader/brocken/panzerling_umriss.gdshader")
const SCHARR_DAUER := 1.0

var klapper := 0.0 ## Stärke des letzten Stoßes auf die Platten
var klapper_alter := 9.0
var klapper_seite := 0.0
var ducken := 0.0
var scharren := 0.0
var hoch := 0.0 ## aufgebäumt 0..1
var _hoch_zeit := 0.0
var _fall := 0.0
var _duck_zeit := 0.0

func _init() -> void:
	takt_je_meter = 2.865 # ein Doppelschritt ist 2,19 Meter: 2 * SCHRITT / AM_BODEN im Shader
	gang_wechsel = 2.5
	kurven_lage = 1.6
	wucht = 0.42
	halt_dauer = 0.09
	taumel_dauer = 1.3
	hieb_tempo = 0.62
	hieb_treffer = 0.5
	hieb_wucht = 0.8
	schritt_wucht = 0.55
	auftauch_dauer = 1.7
	tod_dauer = 0.36
	koerper = Feder.new(85.0, 7.5, 0.34)
	locker = Feder.new(60.0, 4.5, 0.3)

## Ein Stoß fährt durch die Platten. von: -1 links bis 1 rechts
func klappern(staerke: float, von := 0.0) -> void:
	klapper = maxf(staerke, klapper * exp(-klapper_alter * 6.0))
	klapper_alter = 0.0
	klapper_seite = clampf(von, -1.0, 1.0)

## Zwischen zwei Rammstößen holt er Luft oder scharrt mit dem Fuß
func _hauen(delta: float) -> void:
	var alt := hieb
	super(delta)
	if alt < hieb_treffer and hieb >= hieb_treffer:
		klappern(1.0)
		koerper.tempo.y -= 0.6
		if randf() < 0.35:
			meldet.emit("schuetteln", 0.6)
	if alt > 0.0 and hieb <= 0.0:
		_hieb_pause = randf_range(0.15, 0.7)
		if randf() < 0.45:
			_hieb_pause += SCHARR_DAUER
			scharren = 0.001
	if scharren > 0.0:
		var vorher := scharren
		scharren += delta / SCHARR_DAUER
		if floori(vorher * 2.0 + 0.2) != floori(scharren * 2.0 + 0.2):
			meldet.emit("erde", 0.9)
		if scharren >= 1.0 or not brocken.steht:
			scharren = 0.0

func _auftauchen(delta: float) -> void:
	var alt := da
	super(delta)
	if alt < 0.52 and da >= 0.52:
		klappern(1.0)

func _federn(delta: float) -> void:
	super(delta)
	if klapper > 0.0:
		klapper_alter += delta
		if klapper_alter > 1.3:
			klapper = 0.0
	_duck_zeit -= delta
	ducken = lerpf(ducken, 1.0 if _duck_zeit > 0.0 else 0.0, 1.0 - exp(-delta * (20.0 if _duck_zeit > 0.0 else 4.0)))
	if ducken < 0.002:
		ducken = 0.0

	if _hoch_zeit > 0.0:
		_hoch_zeit -= delta
		_fall = 0.0
		hoch = lerpf(hoch, 1.0, 1.0 - exp(-delta * 13.0))
	elif hoch > 0.0:
		# Die Vorderbeine fallen, immer schneller, und schlagen auf
		_fall += delta * 13.0
		hoch -= _fall * delta
		if hoch <= 0.0:
			hoch = 0.0
			koerper.tempo += Vector3(0.0, -1.1, 0.5)
			locker.tempo.y -= 1.6
			klappern(0.9)
			if tod < 0.0:
				meldet.emit("stampft", 0.85)

func _miene(delta: float) -> void:
	super(delta)
	if ducken > 0.0 and tod < 0.0:
		# Hinter dem Schild kneift er stur die Augen zusammen
		lid = maxf(lid, 0.5 * ducken)
		brauen = lerpf(brauen, -1.0, ducken)

func treffer(wie: String, richtung: Vector3) -> void:
	super(wie, richtung)
	match wie:
		"schwach":
			# Hinten getroffen: Er bäumt sich auf, kracht wieder herunter und torkelt weiter
			taumel = 1.0
			koerper.tempo.z = -0.5
			_hoch_zeit = 0.3
			schreck = 0.75
			koerper.tempo.x = richtung.x * 1.6 + (0.9 if eigen > 0.5 else -0.9)
			_duck_zeit = 0.0
			klappern(0.8, -richtung.x)
		"front":
			_duck_zeit = 0.55
			klappern(0.75, -richtung.x)
		"explosion":
			klappern(1.0, -richtung.x)
		_:
			klappern(0.4, -richtung.x)

func sterben(wie: String, richtung: Vector3) -> bool:
	klappern(1.0, -richtung.x)
	scharren = 0.0
	_duck_zeit = 0.0
	_hoch_zeit = 0.0
	return super(wie, richtung)

func platz_hoehe() -> float:
	return 0.9 if tod_art == 2 else (-0.4 if tod_art == 0 else 0.3)

## Staub: beim Herunterkrachen unter den Vorderbeinen, beim Rammen vor den Hörnern statt mitten im Körper
func wo(was: String) -> Vector3:
	match was:
		"stampft": return Vector3(0.0, 0.0, 0.7)
		"hieb": return Vector3(0.0, 0.2, 0.9)
	return Vector3.ZERO

func _senden() -> void:
	super()
	_setze(&"panzer", Vector4(klapper, klapper_alter if klapper > 0.0 else 9.0, klapper_seite, ducken))
	_setze(&"huf", Vector4(scharren, hoch, 0.0, 0.0))
