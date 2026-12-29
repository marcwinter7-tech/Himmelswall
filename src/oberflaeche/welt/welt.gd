extends Node3D
## Die sichtbare Welt. Oben bleibt die Mauerkrone (y = 0), alles andere hängt an "unten" und sinkt beim Hochbauen ab.

signal beben(staerke: float, dauer: float) ## die Spielfigur wackelt dazu mit der Kamera

const Werte := preload("res://src/daten/werte.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Himmel := preload("res://src/oberflaeche/welt/himmel.gd")
const Riss := preload("res://src/oberflaeche/welt/riss.gd")
const Krone := preload("res://src/oberflaeche/welt/krone.gd")
const Mauerwerk := preload("res://src/oberflaeche/welt/mauerwerk.gd")
const Rueckwand := preload("res://src/oberflaeche/welt/rueckwand.gd")
const Boden := preload("res://src/oberflaeche/welt/boden.gd")
const Bewuchs := preload("res://src/oberflaeche/welt/bewuchs.gd")
const Dorf := preload("res://src/oberflaeche/welt/dorf.gd")
const Dorfleben := preload("res://src/oberflaeche/welt/dorfleben.gd")
const Staub := preload("res://src/oberflaeche/welt/staub.gd")
const Kamerafahrt := preload("res://src/oberflaeche/welt/kamerafahrt.gd")

const TITEL_STOCK := 3 ## so hoch steht die Mauer auf dem Titelbild
const SINKEN := 6.0 ## Sekunden

var himmel := Himmel.new()
var riss := Riss.new()
var krone := Krone.new()
var unten := Node3D.new()
var mauerwerk := Mauerwerk.new()
var rueckwand := Rueckwand.new()
var boden := Boden.new()
var bewuchs := Bewuchs.new()
var dorf := Dorf.new()
var leben := Dorfleben.new()
var staub := Staub.new()
var fahrt := Kamerafahrt.new()

var _sitzung: Node
var _einstellungen: RefCounted
var _stock := 0
var _baut := false
var _stimmung := -1.0

func einrichten(sitzung: Node, einstellungen: RefCounted) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	for k: Node3D in [himmel, riss, krone, unten, staub, fahrt]:
		add_child(k)
	for k: Node3D in [boden, mauerwerk, rueckwand, dorf, bewuchs, leben]:
		unten.add_child(k)
	himmel.bauen()
	riss.bauen()
	krone.bauen()
	boden.bauen()
	mauerwerk.bauen()
	rueckwand.bauen()
	rueckwand.winde(krone)
	dorf.planen()
	dorf.bauen()
	bewuchs.bauen(dorf.plaetze)
	leben.bauen(dorf.plaetze)
	staub.bauen(unten)
	fahrt.bauen()
	stock_setzen(int(sitzung.team.d.stock) if sitzung else TITEL_STOCK)
	stimmung_setzen(float(sitzung.team.d.stimmung) if sitzung else 1.0)
	_grafik()
	if einstellungen:
		einstellungen.geaendert.connect(func(name: String) -> void:
			if name == "grafik":
				_grafik())
	if sitzung:
		_fundamente()
		sitzung.ereignis.connect(_ereignis)
		sitzung.team_geaendert.connect(_team)

func _grafik() -> void:
	var stufe := clampi(int(_einstellungen.werte.grafik) if _einstellungen else 1, 0, 2)
	himmel.grafik(stufe)
	bewuchs.grafik(stufe)
	krone.grafik(stufe)

## Stellt die Welt ohne Bewegung auf ein Stockwerk
func stock_setzen(stock: int) -> void:
	_stock = stock
	var h: float = Werte.MAUER_HOEHE[clampi(stock, 1, 4)]
	unten.position.y = -h
	mauerwerk.stock_zeigen(h)
	rueckwand.stock_zeigen(stock, h)
	dorf.stock_zeigen(stock)

## 1,0 = Fest mit Wimpeln, 0,7 = dunkle Fenster und geflickte Dächer
func stimmung_setzen(s: float) -> void:
	if is_equal_approx(s, _stimmung):
		return
	_stimmung = s
	dorf.stimmung(s)

func _fundamente() -> void:
	var belegt: Array = _sitzung.team.d.tuerme.map(func(t: Dictionary) -> int: return int(t.platz))
	for p in krone.fundamente.size():
		turm_zeigen(p, "turm" if p in belegt else "")

## Meldet, ob auf einem Turmplatz etwas steht: art "" zeigt das leere Fundament. Den Turm selbst stellt das Kampfbild auf.
func turm_zeigen(platz: int, art: String) -> void:
	krone.fundamente[platz].visible = art == ""

func titel_kamera() -> Transform3D:
	return Kamerafahrt.titel()

func schlussbild(kamera: Camera3D) -> void:
	await fahrt.schluss(kamera)

func hochbaubild(kamera: Camera3D) -> void:
	await fahrt.hochbau(kamera, unten, SINKEN + 0.4)

func durchbruchbild(kamera: Camera3D, x: float) -> void:
	await fahrt.durchbruch(kamera, unten, x, 6.0)

func _team() -> void:
	_fundamente()
	stimmung_setzen(float(_sitzung.team.d.stimmung))
	if not _baut and int(_sitzung.team.d.stock) != _stock and _sitzung.phase != "bau":
		stock_setzen(int(_sitzung.team.d.stock))

func _ereignis(name: String, werte: Array) -> void:
	match name:
		"hochbau": _hochbauen(int(werte[0]))
		"welle": riss.splittern(unten.position.y)
		"durchbruch": _durchbruch(float(werte[0]))
		"pause":
			mauerwerk.reparieren()
			leben.beruhigen()

func _hochbauen(stock: int) -> void:
	_baut = true
	_stock = stock
	var h: float = Werte.MAUER_HOEHE[clampi(stock, 1, 4)]
	mauerwerk.stock_zeigen(h)
	rueckwand.stock_zeigen(stock, h, true)
	dorf.stock_zeigen(stock, true)
	staub.hochbau()
	beben.emit(0.8, SINKEN)
	var t := create_tween()
	t.tween_property(unten, "position:y", -h, SINKEN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		_baut = false
		beben.emit(1.0, 0.35)) # setzt sich mit einem Ruck

func _durchbruch(x: float) -> void:
	mauerwerk.aufbrechen(x)
	staub.durchbruch(x)
	leben.fluechten()
	dorf.laeuten(Werte.DURCHBRUCH_DAUER)
	beben.emit(1.4, 1.1)
