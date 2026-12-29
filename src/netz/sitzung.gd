extends Node
## Die laufende Partie, wie sie jeder Rechner sieht. Anzeige, Figuren und Klang lesen nur hier und bitten nur hier um etwas.
## Beim Gastgeber steckt die echte Partie dahinter, bei Mitspielern eine Kopie, die über das Netz aktuell bleibt.

signal ereignis(name: String, werte: Array) ## alle Namen stehen in docs/SCHNITTSTELLEN.md
signal team_geaendert ## Münzen, Ausbau, Skills, Welle oder Punkte haben sich geändert
signal schuss(nr: int, waffe: String, ort: Vector3, tempo: Vector3, fall: float, ladung: float) ## jemand anderes hat geschossen

const Werte := preload("res://src/daten/werte.gd")
const Team := preload("res://src/logik/team.gd")
const Partie := preload("res://src/logik/partie.gd")
const Brocken := preload("res://src/logik/brocken.gd")

var ich := 1
var gastgeber := true
var allein := true
var angehalten := false
var team := Team.new()
var phase := "pause"
var rest := 0.0
var mauer := 100.0
var abstimmung := {}
var brocken := {} ## Nummer: Brocken
var spieler := {} ## Nummer: {name, farbe, ort, gier, nick, waffe, ladung, gang, benommen, besiegt, schaden, schuesse, trifft, schwach}
var _partie: Partie

func hoehe() -> float:
	return Werte.MAUER_HOEHE[int(team.d.stock)]

## Startet eine Partie auf diesem Rechner. stand ist leer oder ein geladener Spielstand (Team.d).
func starten(stand: Dictionary, name: String, farbe: int) -> void:
	_partie = Partie.new(stand)
	team = _partie.team
	_partie.ereignis.connect(_melden)
	_partie.beitreten(ich, name)
	_spieler_neu(ich, name, farbe)

func _spieler_neu(nr: int, name: String, farbe: int) -> void:
	spieler[nr] = {"name": name, "farbe": farbe, "ort": Vector3(0, 0, 2.6), "gier": 0.0, "nick": 0.0, "waffe": "jagdbogen", "ladung": 0.0, "gang": 0.0,
		"benommen": 0.0, "besiegt": 0, "schaden": 0.0, "schuesse": 0, "trifft": 0, "schwach": 0}

func _process(delta: float) -> void:
	if _partie == null or angehalten:
		return
	_partie.schritt(minf(delta, 0.1))
	_abgleichen()

func _abgleichen() -> void:
	phase = _partie.phase
	rest = _partie.rest
	mauer = _partie.mauer
	abstimmung = _partie.abstimmung
	brocken.clear()
	for b in _partie.brocken:
		brocken[b.id] = b
	for nr: int in _partie.spieler:
		for k: String in ["benommen", "besiegt", "schaden", "schuesse", "trifft", "schwach"]:
			spieler[nr][k] = _partie.spieler[nr][k]

func _melden(name: String, werte: Array) -> void:
	_abgleichen()
	ereignis.emit(name, werte)
	if name in ["besiegt", "gekauft", "gehalten", "durchbruch", "skillpunkte", "neu_verteilt", "hochbau", "abschnitt_fertig", "pause", "welle"]:
		team_geaendert.emit()

# --- Bitten an den Gastgeber ---

func kaufen(id: String) -> void:
	_partie.kaufen(ich, id)

func neu_verteilen() -> void:
	_partie.neu_verteilen(ich)

func glocke() -> void:
	_partie.glocke(ich)

func stimme(ja: bool) -> void:
	_partie.stimme(ich, ja)

func aufhelfen(nr: int) -> void:
	_partie.aufhelfen(ich, nr)

func hinweis_gesehen(id: String) -> void:
	if not id in team.d.hinweise:
		team.d.hinweise.append(id)

## Eigener Schuss: wird mitgezählt und den anderen gezeigt
func geschossen(waffe: String, ort: Vector3, tempo: Vector3, fall: float, ladung: float) -> void:
	_partie.geschossen(ich)

func treffer(id: int, waffe: String, ladung: float, schwach: bool, front: bool, entfernung: float, ort: Vector3) -> void:
	_partie.treffer(ich, id, waffe, ladung, schwach, front, entfernung, ort)

## Eigene Lage, jedes Bild
func lage(ort: Vector3, gier: float, nick: float, waffe: String, ladung: float, gang: float) -> void:
	var s: Dictionary = spieler[ich]
	s.ort = ort; s.gier = gier; s.nick = nick; s.waffe = waffe; s.ladung = ladung; s.gang = gang
	if _partie:
		_partie.spieler[ich].ort = ort

func beenden() -> void:
	_partie = null
