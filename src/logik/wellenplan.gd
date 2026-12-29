extends RefCounted
## Stellt eine Welle zusammen: welche Brocken in welcher Reihenfolge, wie viel Leben und Münzen sie haben.

const Werte := preload("res://src/daten/werte.gd")
const BUCHSTABEN := {"L": "laeufer", "P": "panzerling", "W": "werfer"}

## Liste aus {art, leben, muenzen, schaden, wurf}. Zu mehreren gibt es mehr Brocken, die Summen stimmen genau.
static func bauen(stock: int, welle: int, spieler: int) -> Array:
	var n := clampi(spieler, 1, 4) - 1
	var plan: String = Werte.WELLEN[stock][welle]
	var zahl := {}
	for b in plan:
		zahl[b] = zahl.get(b, 0) + 1
	var soll := {}
	for b: String in zahl:
		soll[b] = zahl[b] if b == "A" else maxi(zahl[b], roundi(zahl[b] * Werte.TEAM_ANZAHL[n]))
	# Reihenfolge des Plans beibehalten und gleichmäßig auffüllen
	var folge: Array[String] = []
	var offen := {}
	for b in plan:
		offen[b] = offen.get(b, 0.0) + float(soll[b]) / zahl[b]
		while offen[b] > 0.499:
			offen[b] -= 1.0
			if folge.count(b) < soll[b]:
				folge.append(b)
	for b: String in soll:
		while folge.count(b) < soll[b]:
			folge.push_front(b)
	var erg := []
	for b in folge:
		var art: String = Werte.ANFUEHRER[stock] if b == "A" else BUCHSTABEN[b]
		var w: Dictionary = Werte.BROCKEN[art]
		var hoch := stock - 1
		var je: float = float(zahl[b]) / soll[b]
		var leben: float = w.leben * je * Werte.TEAM_LEBEN[n]
		var muenzen: float = w.muenzen * je * Werte.TEAM_MUENZEN[n]
		if b != "A":
			leben *= pow(Werte.WACHSTUM_LEBEN, hoch)
			muenzen *= pow(Werte.WACHSTUM_MUENZEN, hoch)
		erg.append({
			"art": art, "leben": leben, "muenzen": muenzen,
			"schaden": w.schaden * pow(Werte.WACHSTUM_SCHADEN, hoch),
			"wurf": w.get("wurf", 0.0) * pow(Werte.WACHSTUM_SCHADEN, hoch) * je,
		})
	return erg
