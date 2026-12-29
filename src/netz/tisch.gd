extends RefCounted
## Der Gastgeber-Teil: begrüßt Mitspieler, prüft ihre Bitten und hält alle auf dem Laufenden.

const Verbindung := preload("res://src/netz/verbindung.gd")
const Botschaft := preload("res://src/netz/botschaft.gd")
const Schnappschuss := preload("res://src/netz/schnappschuss.gd")
const Version := preload("res://src/update/version.gd")

const HOECHSTENS := 4
const HALLO_FRIST := 6000 ## Millisekunden bis zur Vorstellung, sonst wird aufgelegt
const PAKETE_JE_SEKUNDE := 400 ## ein echter Mitspieler braucht unter 60
const PAKET_GROESSE := 2048
const TAKT_BROCKEN := 1.0 / 12.0
const TAKT_LAGE := 1.0 / 15.0
const TAKT_TEAM := 2.0 ## auch ohne Ereignis, etwa für Spielzeit und Trefferzahlen

var _sitzung: Node
var _leitung := Verbindung.new()
var _gaeste := {} ## Gegenstelle: {nr (0 = noch nicht vorgestellt), seit, fenster, zahl}
var _neu := [] ## Ereignisse seit dem letzten Bündel
var _team_neu := false
var _bis_brocken := 0.0
var _bis_lage := 0.0
var _bis_team := TAKT_TEAM

func oeffnen(sitzung: Node, port: int) -> bool:
	_sitzung = sitzung
	return _leitung.oeffnen(port)

func schliessen() -> void:
	_buendeln()
	_an_alle(Verbindung.SICHER, Botschaft.packen([Botschaft.ENDE]))
	_leitung.schliessen()
	_gaeste.clear()

func merken(name: String, werte: Array, team_neu: bool) -> void:
	_neu.append([name, werte])
	_team_neu = _team_neu or team_neu

# --- Eingang ---

func empfangen() -> void:
	for e: Array in _leitung.abholen():
		var g: ENetPacketPeer = e[1]
		match e[0]:
			ENetConnection.EVENT_CONNECT:
				_gaeste[g] = {"nr": 0, "seit": Time.get_ticks_msec(), "fenster": 0, "zahl": 0}
			ENetConnection.EVENT_DISCONNECT:
				_gegangen(g)
			ENetConnection.EVENT_RECEIVE:
				if _gaeste.has(g):
					_paket(g, e[2], e[3])
	for g: ENetPacketPeer in _gaeste.keys():
		if _gaeste[g].nr == 0 and Time.get_ticks_msec() - _gaeste[g].seit > HALLO_FRIST:
			_auflegen(g)

func _paket(g: ENetPacketPeer, kanal: int, daten: PackedByteArray) -> void:
	var gast: Dictionary = _gaeste[g]
	var jetzt := Time.get_ticks_msec()
	if jetzt - gast.fenster > 1000:
		gast.fenster = jetzt
		gast.zahl = 0
	gast.zahl += 1
	if gast.zahl > PAKETE_JE_SEKUNDE or daten.size() > PAKET_GROESSE:
		_auflegen(g)
		return
	if kanal == Verbindung.LAGE:
		if gast.nr > 0:
			for l: Dictionary in Schnappschuss.lage_lesen(daten).values():
				_sitzung.lage_gemeldet(gast.nr, l)
				break # jeder meldet nur sich selbst, egal welche Nummer im Paket steht
		return
	if kanal != Verbindung.SICHER:
		return
	var m := Botschaft.lesen(daten)
	if m.is_empty():
		return
	if gast.nr == 0:
		if m[0] == Botschaft.HALLO:
			_begruessen(g, m[1] if m.size() > 1 and m[1] is Dictionary else {})
	elif m[0] == Botschaft.ENDE:
		_auflegen(g)
	elif m[0] == Botschaft.BITTE:
		var werte: Variant = Botschaft.bitte_pruefen(m)
		if werte != null:
			_sitzung.bitte_erfuellen(gast.nr, m[1], werte)

func _begruessen(g: ENetPacketPeer, d: Dictionary) -> void:
	var hier := Version.lesen()
	var name := Botschaft.name_putzen(d.get("name"))
	var dort: int = d.nr if d.get("nr") is int else 0
	if dort != hier.nr:
		var deren := Botschaft.name_putzen(d.get("version")) if d.get("version") is String else "?"
		if dort < hier.nr:
			_ablehnen(g, "Der Gastgeber spielt schon Version %s, du hast noch %s. Starte dein Spiel neu, dann holt es sich die neue." % [hier.name, deren],
				"%s wollte mitspielen, hat aber noch die alte Version %s. Ein Neustart bei %s hilft." % [name, deren, name])
		else:
			_ablehnen(g, "Du hast schon Version %s, der Gastgeber noch %s. Bitte ihn, sein Spiel neu zu starten." % [deren, hier.name],
				"%s wollte mitspielen und hat schon die neue Version %s. Startet euer Spiel neu, dann passt es." % [name, deren])
		return
	var nr := 0
	for i in range(2, HOECHSTENS + 1):
		if not _sitzung.spieler.has(i):
			nr = i
			break
	if nr == 0:
		_ablehnen(g, "Die Mauer ist voll. Mehr als vier passen nicht hinauf.", "%s wollte mitspielen, aber ihr seid schon zu viert." % name)
		return
	_buendeln() # Altes geht noch ohne den Neuen hinaus, er bekommt gleich den ganzen Stand
	var farbe: int = d.farbe if d.get("farbe") is int else 0
	_sitzung.gast_kommt(nr, name, farbe)
	_senden(g, [Botschaft.WILLKOMMEN, _sitzung.ganzer_stand(nr)])
	_an_alle(Verbindung.SICHER, Botschaft.packen([Botschaft.KOMMT, nr, _sitzung.spieler[nr]]))
	_gaeste[g].nr = nr

func _ablehnen(g: ENetPacketPeer, grund: String, hier: String) -> void:
	_senden(g, [Botschaft.ABGELEHNT, grund])
	g.peer_disconnect_later()
	_gaeste.erase(g)
	_sitzung.meldung.emit(hier)

func _auflegen(g: ENetPacketPeer) -> void:
	g.peer_disconnect_later()
	_gegangen(g)

func _gegangen(g: ENetPacketPeer) -> void:
	if not _gaeste.has(g):
		return
	var nr: int = _gaeste[g].nr
	_gaeste.erase(g)
	if nr > 0:
		_sitzung.gast_geht(nr)
		_buendeln()
		var volle := {} # die restlichen Brocken sind jetzt leichter, auch ihre volle Lebenskraft
		for b: RefCounted in _sitzung.brocken.values():
			volle[b.id] = b.leben_max
		_an_alle(Verbindung.SICHER, Botschaft.packen([Botschaft.GEHT, nr, volle]))
		_team_neu = true

# --- Ausgang ---

func verschicken(delta: float) -> void:
	_bis_team -= delta
	if _bis_team <= 0.0:
		_team_neu = true
	if _team_neu or not _neu.is_empty():
		_buendeln()
	_bis_brocken -= delta
	if _bis_brocken <= 0.0:
		_bis_brocken = maxf(_bis_brocken + TAKT_BROCKEN, 0.0)
		_an_alle(Verbindung.BROCKEN, Schnappschuss.brocken_packen(_sitzung.phase, _sitzung.rest, _sitzung.mauer, _sitzung.brocken.values()))
	_bis_lage -= delta
	if _bis_lage <= 0.0:
		_bis_lage = maxf(_bis_lage + TAKT_LAGE, 0.0)
		_an_alle(Verbindung.LAGE, Schnappschuss.lage_packen(_sitzung.spieler))

## Alles, was seit dem letzten Mal geschah, in einem Paket: So passt der Stand immer zu den Ereignissen
func _buendeln() -> void:
	if not _team_neu and _neu.is_empty():
		return
	if not _gaeste.values().any(func(g: Dictionary) -> bool: return g.nr > 0):
		_neu = []
		return
	var zaehler := {}
	if _team_neu:
		for nr: int in _sitzung.spieler:
			var s: Dictionary = _sitzung.spieler[nr]
			zaehler[nr] = [s.besiegt, s.schaden, s.schuesse, s.trifft, s.schwach]
		_bis_team = TAKT_TEAM
	_an_alle(Verbindung.SICHER, Botschaft.packen([Botschaft.BUENDEL, _sitzung.team.d if _team_neu else null, _sitzung.phase, _sitzung.rest, _sitzung.mauer, zaehler, _neu]))
	_neu = []
	_team_neu = false

func _senden(g: ENetPacketPeer, m: Array) -> void:
	_leitung.senden(g, Verbindung.SICHER, Botschaft.packen(m))

func _an_alle(kanal: int, daten: PackedByteArray) -> void:
	for g: ENetPacketPeer in _gaeste:
		if _gaeste[g].nr > 0:
			_leitung.senden(g, kanal, daten)
