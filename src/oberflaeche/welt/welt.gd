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
const Hochbau := preload("res://src/oberflaeche/welt/hochbau.gd")
const Stockwerktitel := preload("res://src/oberflaeche/welt/stockwerktitel.gd")

const Baulicht := preload("res://src/oberflaeche/welt/baulicht.gd")
const Voegel := preload("res://src/oberflaeche/welt/voegel.gd")
const TITEL_STOCK := 3 ## so hoch steht die Mauer auf dem Titelbild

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
var bau := Hochbau.new()
var titel := Stockwerktitel.new()
var baulicht := Baulicht.new() ## Licht aus der Fuge, Sonnenbalken: nur beim Hochbau
var voegel := Voegel.new() ## Schwärme als Größenvergleich: nur beim Hochbau

var _sitzung: Node
var _einstellungen: RefCounted
var _stock := 0
var _baut := false
var _phase_gesehen := false ## die Partie hat den Bau schon gemeldet, ab jetzt gilt ihre Restzeit
var _film := false ## der Hochbau wird gerade mit der Filmkamera gezeigt
var _stimmung := -1.0

func einrichten(sitzung: Node, einstellungen: RefCounted) -> void:
	process_priority = 5 # nach dem Hochbau (0): die Helligkeit gehört zum selben Bild wie der Einschlag
	_sitzung = sitzung
	_einstellungen = einstellungen
	for k: Node in [himmel, riss, krone, unten, staub, bau, fahrt, titel]:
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
	bau.bauen(unten, krone, mauerwerk)
	# Begleiter des Hochbaus, siehe hochbau.gd (teile)
	bau.teile = [staub, krone, mauerwerk, rueckwand, himmel, riss, boden, bewuchs, dorf, leben]
	for k: Node in [baulicht, voegel]:
		add_child(k)
		k.bauen(self)
		bau.teile.append(k)
	# Im Film wackelt die Filmkamera selbst. Die Augen der Spielfigur stehen so lange still und würden den Stoß erst danach nachholen.
	bau.beben.connect(func(staerke: float, dauer: float) -> void:
		if not _film:
			beben.emit(staerke, dauer))
	bau.mindestens = _bauphase
	bau.marke.connect(_bau_marke)
	bau.fertig.connect(_bau_fertig)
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

func _exit_tree() -> void:
	bau.abbrechen() # sonst blieben Druckwelle, Glut und Zittern in den geteilten Stoffen stehen, auch für die nächste Welt
	if himmel.umgebung:
		himmel.umgebung.tonemap_exposure = 1.0

## Stellt die Welt ohne Bewegung auf ein Stockwerk
func stock_setzen(stock: int) -> void:
	_stock = stock
	var h: float = Werte.MAUER_HOEHE[clampi(stock, 1, 4)]
	unten.position.y = -h
	mauerwerk.kante_setzen(Mauerwerk.KANTE, Mauerwerk.KANTE)
	for n in range(2, stock + 1): # jedes gebaute Stockwerk trägt seinen Schlussstein
		mauerwerk.schlussstein(n, Werte.MAUER_HOEHE[clampi(n - 1, 1, 4)])
	mauerwerk.stock_zeigen(h)
	rueckwand.stock_zeigen(stock, h)
	dorf.stock_zeigen(stock)
	riss.stock_zeigen(stock) # mit jedem Stockwerk rückt der Riss näher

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

## Zeigt den laufenden Hochbau als Film und kehrt danach zur Kamera der Spielfigur zurück (await)
func hochbaubild(kamera: Camera3D) -> void:
	if _film or not bau.laeuft:
		return
	_film = true
	titel.hinweis(true)
	await fahrt.hochbau(kamera, bau, _einstellungen == null or bool(_einstellungen.werte.get("wackeln", true)))
	titel.hinweis(false)
	_film = false

## Nur für den eigenen Bildschirm: Film beenden und die Mauer sofort fertig zeigen. Die Partie läuft für alle normal weiter.
func hochbau_ueberspringen() -> void:
	bau.ueberspringen()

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
	if bau.laeuft:
		bau.ueberspringen()
	# Beim Gastgeber kommt "gekauft" vor "hochbau": dann steht die Welt schon auf dem neuen Stockwerk. Der Bau beginnt immer unten.
	if _stock != stock - 1 or not is_equal_approx(unten.position.y, -Werte.MAUER_HOEHE[clampi(stock - 1, 1, 4)]):
		stock_setzen(stock - 1)
	_baut = true
	var alt_hoch: float = Werte.MAUER_HOEHE[clampi(stock - 1, 1, 4)]
	_stock = stock
	mauerwerk.stock_zeigen(Werte.MAUER_HOEHE[clampi(stock, 1, 4)])
	var e: Dictionary = _einstellungen.werte if _einstellungen else {}
	bau.einstellen(clampi(int(e.get("grafik", 1)), 0, 2), bool(e.get("wackeln", true)), bool(e.get("blitze", true)))
	_phase_gesehen = false
	bau.starten(stock, alt_hoch)

## Wie lange die Bauphase der Partie schon läuft. Ist sie vorbei, soll auch der Film fertig sein: Die nächste Welle wartet nicht.
func _bauphase() -> float:
	if _sitzung == null:
		return 0.0
	if _sitzung.phase == "bau":
		_phase_gesehen = true
		return Werte.BAU_DAUER - _sitzung.rest
	return Werte.BAU_DAUER if _phase_gesehen else 0.0

func _bau_marke(name: String) -> void:
	match name:
		"titel":
			titel.zeigen(_stock)

func _process(_delta: float) -> void:
	if bau.laeuft:
		himmel.umgebung.tonemap_exposure = bau.helligkeit(bau.zeit)

func _bau_fertig() -> void:
	_baut = false
	himmel.umgebung.tonemap_exposure = 1.0
	stock_setzen(_stock)

func _durchbruch(x: float) -> void:
	mauerwerk.aufbrechen(x)
	staub.durchbruch(x)
	leben.fluechten()
	dorf.laeuten(Werte.DURCHBRUCH_DAUER)
	beben.emit(1.4, 1.1)
