extends RefCounted
## Bedienung einer Waffe: spannen, schießen, nachladen. Ohne Anzeige, damit Spieler, Bots und Tests dieselben Regeln haben.

const Werte := preload("res://src/daten/werte.gd")

var art := "jagdbogen"
var ladung := 0.0 ## 0 bis 1, wie weit der Bogen gespannt ist
var warten := 0.0 ## bis zum nächsten Schuss
var kugeln := 0
var laden_rest := 0.0
var laden_dauer := 1.0
var linke_hand := false ## bei Beidhändig: welche Pistole zuletzt geschossen hat
var _gedrueckt := false

func _init(a := "jagdbogen", team: RefCounted = null) -> void:
	art = a
	if team:
		kugeln = team.magazin(a)

func hat_magazin() -> bool:
	return Werte.WAFFEN[art].has("schuss")

func nachladen(team: RefCounted) -> bool:
	if not hat_magazin() or laden_rest > 0.0 or kugeln >= team.magazin(art):
		return false
	laden_dauer = Werte.WAFFEN[art].laden
	laden_rest = laden_dauer
	return true

func loslassen() -> void:
	ladung = 0.0
	_gedrueckt = false

## Ein Zeitschritt. Gibt die abgegebenen Schüsse zurück: [{ladung, seite, faktor}]
func schritt(delta: float, abzug: bool, team: RefCounted) -> Array:
	warten = maxf(0.0, warten - delta)
	var w: Dictionary = Werte.WAFFEN[art]
	var neu := abzug and not _gedrueckt
	_gedrueckt = abzug
	if w.has("spannen"):
		if abzug:
			if warten <= 0.0:
				ladung = minf(1.0, ladung + delta * team.eile() / w.spannen)
			return []
		if ladung < w.ladung_min:
			ladung = 0.0
			return []
		var l := ladung
		ladung = 0.0
		warten = w.nachlegen / team.eile()
		if team.hat("zwei_finger"):
			var ab: float = Werte.SKILL.zwei_finger.abstand
			return [{"ladung": l, "seite": -ab}, {"ladung": l, "seite": ab}]
		return [{"ladung": l, "seite": 0.0}]
	if laden_rest > 0.0:
		laden_rest -= delta
		if laden_rest > 0.0:
			return []
		laden_rest = 0.0
		kugeln = team.magazin(art)
	if not abzug or warten > 0.0:
		return []
	if kugeln <= 0:
		if neu or laden_rest <= 0.0:
			nachladen(team)
		return []
	kugeln -= 1
	warten = team.takt(art)
	linke_hand = not linke_hand and team.hat("beidhaendig")
	if kugeln == 0:
		nachladen(team)
	return [{"ladung": 1.0, "seite": 0.0}]

## Fluggeschwindigkeit und Fall eines Schusses: [Tempo, Fall]
static func flug(waffe: String, l: float, team: RefCounted) -> Array:
	var w: Dictionary = Werte.WAFFEN[waffe]
	if not w.has("spannen"):
		return [w.tempo_max, w.fall]
	if l >= 0.99 and team.hat("zittern_verboten"):
		return [w.tempo_max * Werte.SKILL.zittern_verboten.tempo, 0.0]
	return [lerpf(w.tempo_min, w.tempo_max, l), w.fall]

## Streuung in Grad
static func streuung(waffe: String, l: float, zielt: bool, team: RefCounted) -> float:
	var w: Dictionary = Werte.WAFFEN[waffe]
	if w.has("spannen"):
		if l >= 0.99:
			return 0.0 if team.hat("zittern_verboten") else w.streuung * team.ruhe() * (0.5 if zielt else 1.0)
		return lerpf(2.4, w.streuung, l) * team.ruhe()
	return w.streuung * team.ruhe() * (0.45 if zielt else 1.0)
