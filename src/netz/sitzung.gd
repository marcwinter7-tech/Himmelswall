extends Node
## Die laufende Partie, wie sie jeder Rechner sieht. Anzeige, Figuren und Klang lesen nur hier und bitten nur hier um etwas.
## Beim Gastgeber steckt die echte Partie dahinter, bei Mitspielern eine Kopie, die über das Netz aktuell bleibt.
## Netz: tisch.gd (Gastgeber), gast.gd (Mitspieler), beide über verbindung.gd. Verpackt wird in botschaft.gd und schnappschuss.gd.

signal ereignis(name: String, werte: Array) ## alle Namen stehen in docs/SCHNITTSTELLEN.md
signal team_geaendert ## Münzen, Ausbau, Skills, Welle oder Punkte haben sich geändert
signal schuss(nr: int, waffe: String, ort: Vector3, tempo: Vector3, fall: float, ladung: float) ## jemand anderes hat geschossen
signal verbunden ## Mitspieler: Der Gastgeber hat uns begrüßt, alle Werte sind da
signal getrennt(grund: String) ## Mitspieler: vorbei oder gar nicht erst geklappt, grund ist ein fertiger Satz
signal spieler_kommt(nr: int) ## steht schon in spieler
signal spieler_geht(nr: int) ## steht noch in spieler, verschwindet am Ende dieses Bildes
signal meldung(text: String) ## Gastgeber: Hinweis zum Netz, etwa "Mia hat noch die alte Version"

const Werte := preload("res://src/daten/werte.gd")
const Orte := preload("res://src/daten/orte.gd")
const Team := preload("res://src/logik/team.gd")
const Partie := preload("res://src/logik/partie.gd")
const Brocken := preload("res://src/logik/brocken.gd")
const Verbindung := preload("res://src/netz/verbindung.gd")
const Botschaft := preload("res://src/netz/botschaft.gd")
const Nachlauf := preload("res://src/netz/nachlauf.gd")
const Portfreigabe := preload("res://src/netz/portfreigabe.gd")
const Tisch := preload("res://src/netz/tisch.gd")
const Gast := preload("res://src/netz/gast.gd")

const TEAM_EREIGNISSE := ["besiegt", "gekauft", "gehalten", "durchbruch", "skillpunkte", "neu_verteilt", "hochbau", "abschnitt_fertig", "pause", "welle"]
const ZAEHLER := ["besiegt", "schaden", "schuesse", "trifft", "schwach"]

var ich := 1
var gastgeber := true
var allein := true ## niemand sonst auf der Mauer, dann hält angehalten das Spiel an
var angehalten := false
var team := Team.new()
var phase := "pause" ## pause (Ruhe ohne Zeitlimit), vorlauf (geläutet, gleich kommt die Welle), welle, durchbruch, bau
var rest := 0.0 ## Sekunden bis zum Ende von vorlauf, durchbruch oder bau, sonst 0
var laeuter := 0 ## wer für die nächste Welle geläutet hat, 0: niemand oder schon gegangen
var mauer := 100.0
var abstimmung := {}
var brocken := {} ## Nummer: Brocken
var spieler := {} ## Nummer: {name, farbe, ort, gier, nick, waffe, ladung, gang, benommen, besiegt, schaden, schuesse, trifft, schwach}
var port := Verbindung.gewaehlter_port()
var router_fragen := DisplayServer.get_name() != "headless"
var _partie: Partie
var _tisch: Tisch
var _gast: Gast
var _freigabe := Portfreigabe.new()
var _nachlauf := Nachlauf.new()
var _hinweise := [] ## als Mitspieler: welche Hinweise dieser Rechner schon gezeigt hat

func hoehe() -> float:
	return Werte.MAUER_HOEHE[int(team.d.stock)]

# --- Anfang und Ende ---

## Startet eine Partie auf diesem Rechner. stand ist leer oder ein geladener Spielstand (Team.d).
func starten(stand: Dictionary, name: String, farbe: int) -> void:
	_partie = Partie.new(stand)
	team = _partie.team
	_partie.ereignis.connect(_melden)
	name = Botschaft.name_putzen(name)
	_partie.beitreten(ich, name)
	_spieler_neu(ich, name, farbe)
	_abgleichen()

## Wie starten, dazu können Freunde beitreten. false, wenn der Port belegt ist, dann ist nichts gestartet.
func gastgeben(stand: Dictionary, name: String, farbe: int) -> bool:
	var t := Tisch.new()
	if not t.oeffnen(self, port):
		return false
	starten(stand, name, farbe)
	_tisch = t
	if router_fragen:
		_freigabe.oeffnen(port)
	return true

## Als Mitspieler beitreten. Danach kommt entweder verbunden oder getrennt(grund).
func beitreten(adresse: String, name: String, farbe: int) -> void:
	gastgeber = false
	allein = false
	_gast = Gast.new()
	_gast.anrufen(self, adresse, Botschaft.name_putzen(name), farbe)

## Vor dem letzten Speichern rufen: Eine laufende Welle gilt damit als verloren. Gäste ändern nichts, bei ihnen geht die Partie weiter.
func aufgeben() -> void:
	if _partie:
		_partie.aufgeben()

func beenden() -> void:
	_partie = null
	if _tisch:
		_tisch.schliessen()
		_tisch = null
	if _gast:
		_gast.schliessen()
		_gast = null
	_freigabe.schliessen()

func _exit_tree() -> void:
	beenden()

## Unter welchen Adressen Freunde uns finden: {lokal: [..], internet, port, status, text}. status: aus, sucht, offen, zu
func adressen() -> Dictionary:
	var dazu := "" if port == Verbindung.PORT else ":%d" % port
	var lokal := Portfreigabe.lokale().map(func(ip: String) -> String: return ip + dazu)
	var netz := _freigabe.internet + dazu if _freigabe.internet != "" else ""
	var text := "Freunde können gerade nicht beitreten."
	if _tisch:
		match _freigabe.status:
			"sucht": text = "Der Router wird um Durchlass gebeten …"
			"offen": text = "Offen für Freunde aus dem Internet."
			_: text = "Im eigenen Netz klappt es. Fürs Internet muss im Router Port %d (UDP) freigegeben werden." % port
	return {"lokal": lokal, "internet": netz, "port": port, "status": _freigabe.status if _tisch else "aus", "text": text}

# --- Jedes Bild ---

func _process(delta: float) -> void:
	_freigabe.schritt()
	if _partie:
		_gastgeber_schritt(delta)
	elif _gast:
		_gast_schritt(delta)

func _gastgeber_schritt(delta: float) -> void:
	var t := _tisch # hält das Objekt am Leben, falls jemand beim Empfangen beenden() ruft
	if t:
		t.empfangen()
	if _partie and not (angehalten and allein):
		_partie.schritt(minf(delta, 0.1))
	if _partie == null:
		return
	_abgleichen()
	_nachlauf.lagen_schritt(delta, spieler)
	if t:
		t.verschicken(delta)

func _gast_schritt(delta: float) -> void:
	var g := _gast
	var grund := g.empfangen()
	if _gast == null:
		return
	if grund != "":
		beenden()
		getrennt.emit(grund)
		return
	if not g.am_tisch:
		return
	rest = maxf(0.0, rest - delta)
	if not abstimmung.is_empty() and abstimmung.ja.size() < spieler.size() / 2 + 1: # wie in partie.gd
		abstimmung.rest = maxf(0.0, abstimmung.rest - delta)
	for s: Dictionary in spieler.values():
		s.benommen = maxf(0.0, s.benommen - delta)
	_nachlauf.brocken_schritt(delta, brocken, phase, hoehe())
	_nachlauf.lagen_schritt(delta, spieler)
	g.lage_schicken(delta)

func _spieler_neu(nr: int, name: String, farbe: int) -> void:
	spieler[nr] = {"name": name, "farbe": farbe, "ort": Orte.startplatz(nr - 1), "gier": 0.0, "nick": 0.0, "waffe": "jagdbogen", "ladung": 0.0, "gang": 0.0,
		"benommen": 0.0, "besiegt": 0, "schaden": 0.0, "schuesse": 0, "trifft": 0, "schwach": 0}

func _abgleichen() -> void:
	phase = _partie.phase
	rest = _partie.rest
	laeuter = _partie.laeuter
	mauer = _partie.mauer
	abstimmung = _partie.abstimmung
	brocken.clear()
	for b in _partie.brocken:
		brocken[b.id] = b
	for nr: int in _partie.spieler:
		if spieler.has(nr):
			spieler[nr].benommen = _partie.spieler[nr].benommen
			for k: String in ZAEHLER:
				spieler[nr][k] = _partie.spieler[nr][k]

func _melden(name: String, werte: Array) -> void:
	_abgleichen()
	if _tisch:
		_tisch.merken(name, werte, name in TEAM_EREIGNISSE)
	_ausgeben(name, werte)

func _ausgeben(name: String, werte: Array) -> void:
	ereignis.emit(name, werte)
	if name in TEAM_EREIGNISSE:
		team_geaendert.emit()

# --- Wer da ist ---

func spieler_dazu(nr: int, eintrag: Dictionary) -> void:
	spieler[nr] = eintrag
	allein = false
	spieler_kommt.emit(nr)

func spieler_weg(nr: int) -> void:
	if nr == laeuter:
		laeuter = 0
	if spieler.has(nr):
		_nachlauf.vergessen(nr)
		spieler_geht.emit(nr)
		_austragen.call_deferred(nr, spieler[nr])

## Erst am Ende des Bildes, damit bis dahin niemand ins Leere greift
func _austragen(nr: int, eintrag: Dictionary) -> void:
	if spieler.has(nr) and is_same(spieler[nr], eintrag):
		spieler.erase(nr)
	allein = gastgeber and spieler.size() <= 1

# --- Gastgeber: aufgerufen von tisch.gd ---

func gast_kommt(nr: int, name: String, farbe: int) -> void:
	var namen := spieler.values().map(func(s: Dictionary) -> String: return s.name)
	var farben := spieler.values().map(func(s: Dictionary) -> int: return s.farbe)
	name = Botschaft.name_eindeutig(name, namen)
	farbe = posmod(farbe, 4)
	for i in 4:
		if not farbe in farben:
			break
		farbe = (farbe + 1) % 4
	_partie.beitreten(nr, name)
	_spieler_neu(nr, name, farbe)
	spieler_dazu(nr, spieler[nr])

func gast_geht(nr: int) -> void:
	_partie.verlassen(nr)
	_abgleichen()
	spieler_weg(nr)

func ganzer_stand(nr: int) -> Dictionary:
	_abgleichen()
	return {"nr": nr, "team": team.d, "phase": phase, "rest": rest, "laeuter": laeuter, "mauer": mauer, "abstimmung": abstimmung, "spieler": spieler,
		"brocken": brocken.values().map(func(b: Brocken) -> Array: return b.als_liste())}

func bitte_erfuellen(nr: int, name: String, w: Array) -> void:
	match name:
		"kaufen": _partie.kaufen(nr, w[0])
		"neu_verteilen": _partie.neu_verteilen(nr)
		"glocke": _partie.glocke(nr)
		"stimme": _partie.stimme(nr, w[0])
		"aufhelfen": _partie.aufhelfen(nr, w[0])
		"treffer":
			var b := _partie.finden(w[0])
			if b and nr != ich and b.mitte().distance_to(w[6]) > 25.0:
				w[6] = b.mitte() # bei ihm stand der Brocken woanders
			_partie.treffer(nr, w[0], w[1], w[2], w[3], w[4], w[5], w[6])
		"geschossen":
			_partie.geschossen(nr)
			if _tisch:
				_tisch.merken("schuss", [nr] + w, false)
			if nr != ich:
				schuss.emit(nr, w[0], w[1], w[2], w[3], w[4])

# --- Mitspieler: aufgerufen von gast.gd ---

func stand_uebernehmen(d: Dictionary) -> void:
	ich = d.nr
	_team_uebernehmen(d.team)
	phase = d.phase
	rest = d.rest
	laeuter = d.get("laeuter", 0)
	mauer = d.mauer
	abstimmung = d.abstimmung
	spieler = d.spieler
	for l: Array in d.brocken:
		_brocken_neu(l)
	verbunden.emit()

func _team_uebernehmen(d: Dictionary) -> void:
	d.hinweise = _hinweise # die gehören zu jedem Rechner selbst
	team.d = d

func _brocken_neu(l: Array) -> void:
	var b := Brocken.new()
	b.aus_liste(l)
	b.einordnen(hoehe())
	brocken[b.id] = b

func buendel_uebernehmen(d: Variant, p: String, r: float, m: float, zaehler: Dictionary, liste: Array) -> void:
	if d is Dictionary:
		_team_uebernehmen(d)
	phase = p
	rest = r
	mauer = m
	for nr: int in zaehler:
		if spieler.has(nr):
			for i in ZAEHLER.size():
				spieler[nr][ZAEHLER[i]] = zaehler[nr][i]
	var gesagt := false
	for e: Array in liste:
		_nachvollziehen(e[0], e[1])
		gesagt = gesagt or e[0] in TEAM_EREIGNISSE
	if d is Dictionary and not gesagt:
		team_geaendert.emit()

## Ein Ereignis vom Gastgeber: erst die eigene Kopie nachziehen, dann weitersagen
func _nachvollziehen(name: String, w: Array) -> void:
	match name:
		"schuss":
			if w[0] != ich:
				schuss.emit(w[0], w[1], w[2], w[3], w[4], w[5])
			return
		"erscheint": _brocken_neu(w[0])
		"besiegt": brocken.erase(w[0])
		"glocke": laeuter = w[0]
		"pause", "hochbau":
			brocken.clear()
			laeuter = 0
		"abstimmung": abstimmung = w[0]
		"benommen", "aufgeholfen":
			var nr: int = w[0] if name == "benommen" else w[1]
			if spieler.has(nr):
				spieler[nr].benommen = w[1] if name == "benommen" else 0.0
		"schaden", "brennt", "panzer_bricht":
			var b: Brocken = brocken.get(w[0])
			if b and name == "schaden":
				b.leben = maxf(0.0, b.leben - w[1])
			elif b and name == "brennt":
				b.brennt = Werte.SKILL.brandsatz.dauer
			elif b:
				b.front_weg = true
	_ausgeben(name, w)

func brocken_gemeldet(d: Dictionary) -> void:
	if d.is_empty() or d.phase != phase: # ein Paket von vor oder nach dem Wechsel sagt hier nichts mehr
		return
	rest = d.rest
	mauer = d.mauer
	for id: int in d.brocken:
		if brocken.has(id):
			_nachlauf.brocken_gemeldet(brocken[id], d.brocken[id])

## Lage eines anderen Spielers, beim Gastgeber von ihm selbst, bei Mitspielern vom Gastgeber
func lage_gemeldet(nr: int, l: Dictionary) -> void:
	if not spieler.has(nr):
		return
	if _partie:
		if _partie.spieler.has(nr):
			_partie.spieler[nr].ort = l.ort
	else:
		spieler[nr].benommen = l.benommen
	if nr != ich:
		_nachlauf.lage_gemeldet(nr, spieler[nr], l)

# --- Bitten an den Gastgeber ---

func _bitten(name: String, werte: Array) -> void:
	if _partie:
		bitte_erfuellen(ich, name, werte)
	elif _gast:
		_gast.bitten(name, werte)

func kaufen(id: String) -> void:
	_bitten("kaufen", [id])

func neu_verteilen() -> void:
	_bitten("neu_verteilen", [])

func glocke() -> void:
	_bitten("glocke", [])

func stimme(ja: bool) -> void:
	_bitten("stimme", [ja])

func aufhelfen(nr: int) -> void:
	_bitten("aufhelfen", [nr])

func hinweis_gesehen(id: String) -> void:
	if not id in team.d.hinweise:
		team.d.hinweise.append(id)

## Eigener Schuss: wird mitgezählt und den anderen gezeigt
func geschossen(waffe: String, ort: Vector3, tempo: Vector3, fall: float, ladung: float) -> void:
	_bitten("geschossen", [waffe, ort, tempo, fall, ladung])

func treffer(id: int, waffe: String, ladung: float, schwach: bool, front: bool, entfernung: float, ort: Vector3) -> void:
	_bitten("treffer", [id, waffe, ladung, schwach, front, entfernung, ort])

## Eigene Lage, jedes Bild
func lage(ort: Vector3, gier: float, nick: float, waffe: String, ladung: float, gang: float) -> void:
	if not spieler.has(ich):
		return
	var s: Dictionary = spieler[ich]
	s.ort = ort; s.gier = gier; s.nick = nick; s.waffe = waffe; s.ladung = ladung; s.gang = gang
	if _partie:
		_partie.spieler[ich].ort = ort
