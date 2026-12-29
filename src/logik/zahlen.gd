extends RefCounted
## Große Zahlen kurz und lesbar: 950, 12,4 Tsd., 3,81 Mio. Auf Wunsch 5,67e9.

const STUFEN := ["", " Tsd.", " Mio.", " Mrd.", " Bio.", " Brd."]
static var wissenschaftlich := false

static func kurz(w: float) -> String:
	var vz := "-" if w < 0.0 else ""
	w = absf(w)
	if w < 1000.0:
		return vz + str(int(floor(w + 0.0001)))
	var hoch := int(floor(log(w) / log(10.0) + 1e-9))
	if wissenschaftlich or hoch >= STUFEN.size() * 3:
		return vz + _komma(w / pow(10.0, hoch), 2) + "e" + str(hoch)
	var s := hoch / 3
	var k := w / pow(1000.0, s)
	# abrunden, damit nie mehr angezeigt wird, als da ist
	var stellen := 2 - hoch % 3
	return vz + _komma(floor(k * pow(10.0, stellen) + 1e-6) / pow(10.0, stellen), stellen) + STUFEN[s]

## Kleine Werte mit einer Nachkommastelle, zum Beispiel Schaden 13,2
static func fein(w: float) -> String:
	return kurz(w) if absf(w) >= 100.0 else _komma(w, 1).trim_suffix(",0")

static func prozent(anteil: float) -> String:
	return str(roundi(anteil * 100.0)) + " %"

static func zeit(sekunden: float) -> String:
	var s := int(sekunden)
	if s >= 3600:
		return "%d:%02d Std." % [s / 3600, s / 60 % 60]
	return "%d:%02d Min." % [s / 60, s % 60]

static func _komma(w: float, stellen: int) -> String:
	return String.num(w, stellen).pad_decimals(stellen).replace(".", ",")
