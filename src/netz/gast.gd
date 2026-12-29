extends RefCounted
## Der Mitspieler-Teil: ruft beim Gastgeber an, stellt sich vor und hält die Kopie der Partie aktuell.

const Verbindung := preload("res://src/netz/verbindung.gd")
const Botschaft := preload("res://src/netz/botschaft.gd")
const Schnappschuss := preload("res://src/netz/schnappschuss.gd")
const Version := preload("res://src/update/version.gd")

const FRIST := 10000 ## Millisekunden bis zur Begrüßung
const BEENDET := "Der Gastgeber hat das Spiel beendet."
const TAKT_LAGE := 1.0 / 15.0

var am_tisch := false
var _sitzung: Node
var _leitung := Verbindung.new()
var _peer: ENetPacketPeer
var _hallo := {}
var _seit := 0
var _wo := ""
var _port := 0
var _suche := -1 ## laufende Namensauflösung
var _bis_lage := 0.0
var _fertig := false

func anrufen(sitzung: Node, adresse: String, name: String, farbe: int) -> void:
	_sitzung = sitzung
	_seit = Time.get_ticks_msec()
	var v := Version.lesen()
	_hallo = {"nr": v.nr, "version": v.name, "name": name, "farbe": farbe}
	var a := Verbindung.adresse_lesen(adresse, _sitzung.port)
	if a.is_empty():
		return # schritt() meldet das, damit der Aufrufer erst seine Signale verbinden kann
	_wo = a.wo
	_port = a.port
	if _wo.is_valid_ip_address():
		_peer = _leitung.anrufen(_wo, _port)
	else:
		_suche = IP.resolve_hostname_queue_item(_wo)

func schliessen() -> void:
	if _suche >= 0:
		IP.erase_resolve_item(_suche)
		_suche = -1
	if am_tisch:
		_senden([Botschaft.ENDE])
	am_tisch = false
	_fertig = true
	_leitung.schliessen()

func bitten(name: String, werte: Array) -> void:
	if am_tisch:
		_senden([Botschaft.BITTE, name, werte])

## Gibt den Grund zurück, wenn es vorbei ist, sonst ""
func empfangen() -> String:
	if _wo == "":
		return "Diese Adresse verstehe ich nicht. Sie sieht so aus: 192.168.1.20"
	if _suche >= 0:
		match IP.get_resolve_item_status(_suche):
			IP.RESOLVER_STATUS_DONE:
				var ip := IP.get_resolve_item_address(_suche)
				IP.erase_resolve_item(_suche)
				_suche = -1
				_peer = _leitung.anrufen(ip, _port)
			IP.RESOLVER_STATUS_ERROR:
				return "„%s“ gibt es nicht. Stimmt die Adresse?" % _wo
	for e: Array in _leitung.abholen():
		if _fertig:
			break # beim letzten Paket hat jemand beenden() gerufen
		match e[0]:
			ENetConnection.EVENT_CONNECT:
				_senden([Botschaft.HALLO, _hallo])
			ENetConnection.EVENT_DISCONNECT:
				if not am_tisch:
					return _keine_antwort()
				return BEENDET if e[2] == Verbindung.ABSICHT else "Die Verbindung zum Gastgeber ist abgerissen."
			ENetConnection.EVENT_RECEIVE:
				var grund := _paket(e[2], e[3])
				if grund != "":
					return grund
	if not am_tisch and Time.get_ticks_msec() - _seit > FRIST:
		return _keine_antwort()
	return ""

func _keine_antwort() -> String:
	return "Unter „%s“ antwortet niemand. Läuft das Spiel dort schon, und ist es für Freunde offen?" % _wo

func _paket(kanal: int, daten: PackedByteArray) -> String:
	if kanal == Verbindung.BROCKEN:
		if am_tisch:
			_sitzung.brocken_gemeldet(Schnappschuss.brocken_lesen(daten))
		return ""
	if kanal == Verbindung.LAGE:
		if am_tisch:
			var lagen := Schnappschuss.lage_lesen(daten)
			for nr: int in lagen:
				_sitzung.lage_gemeldet(nr, lagen[nr])
		return ""
	var m := Botschaft.lesen(daten)
	if m.is_empty():
		return ""
	match m[0]:
		Botschaft.ABGELEHNT: return str(m[1])
		Botschaft.ENDE: return BEENDET
		Botschaft.WILLKOMMEN when not am_tisch:
			am_tisch = true
			_sitzung.stand_uebernehmen(m[1])
		Botschaft.BUENDEL when am_tisch: _sitzung.buendel_uebernehmen(m[1], m[2], m[3], m[4], m[5], m[6])
		Botschaft.KOMMT when am_tisch: _sitzung.spieler_dazu(m[1], m[2])
		Botschaft.GEHT when am_tisch:
			for id: int in m[2]:
				if _sitzung.brocken.has(id):
					_sitzung.brocken[id].leben_max = m[2][id]
			_sitzung.spieler_weg(m[1])
	return ""

func lage_schicken(delta: float) -> void:
	_bis_lage -= delta
	if am_tisch and _bis_lage <= 0.0:
		_bis_lage = maxf(_bis_lage + TAKT_LAGE, 0.0)
		_leitung.senden(_peer, Verbindung.LAGE, Schnappschuss.lage_packen({_sitzung.ich: _sitzung.spieler[_sitzung.ich]}))

func _senden(m: Array) -> void:
	_leitung.senden(_peer, Verbindung.SICHER, Botschaft.packen(m))
