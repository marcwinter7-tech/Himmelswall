extends RefCounted
## Der Zeitplan des Hochbaus als Daten: wann die Krone abhebt, welcher Quader wann einrastet, wann der Schlussstein fällt.
## Bild (hochbau.gd, kamerafahrt.gd) und Klang lesen beide von hier, darum liegen die Schläge genau auf dem Bild.
## Kein Zufall von außen: derselbe Plan bei allen Mitspielern, nur das Stockwerk entscheidet.

const S := 5.0 / 12.0 ## ein Schlag der Musik in Sekunden; alle Marken liegen auf diesem Raster
## Marken in Schlägen, bei jedem Stockwerk gleich (die Musik ist fest darauf gebaut)
const MARKEN := {"ruck": 4.0, "aufbau": 8.0, "details": 18.0, "stille": 22.5, "schluss": 24.0, "licht": 26.0, "titel": 28.0, "ende": 32.0}
## Schläge, auf denen Kernblöcke einrasten: erst langsam, dann jeder, dann jeder halbe
const TAKTE := [8.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 18.5, 19.0, 19.5, 20.0, 20.5, 21.0, 21.5, 22.0, 22.5]
## Wie viele Blöcke je Takt in der Nähe (hörbar) und in der Ferne (laufen nur mit)
const NAH_JE_TAKT := [1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 1, 1, 2, 2, 2, 2, 2, 1, 1]
const FERN_JE_TAKT := [0, 0, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 3]

## Die Kamera zeigt den Bau in sieben Einstellungen (kamerafahrt.gd): sechs gibt es in mehreren Fassungen, dazu der Jubel im Dorf.
## So viele Fassungen hat jede Einstellung im normalen Wechsel; die Sonderfassung hat zusätzlich eigene (GROSS_WAHL).
const FASSUNGEN := [3, 3, 3, 3, 3, 2]
## Von welcher Seite die nahen Blöcke kommen (-1 Feld, 1 Dorf), solange Einstellung 1, 2 oder 3 in ihrer Fassung läuft:
## immer von dort, wo die Kamera gerade hinschaut.
const SEITE_JE_FASSUNG := {1: [-1.0, 1.0, -1.0, -1.0], 2: [-1.0, 1.0, -1.0, -1.0], 3: [1.0, -1.0, 1.0, -1.0]}
const GROSS_WAHL := [3, 3, 2, 3, 2, 2] ## Sonderfassung: von ganz weit weg, mitten durch den Steinregen, frontal auf den Schlussstein
## Nur für Werkzeuge (hochbaufilm.gd): erzwingt {"gross": true}, {"wahl": [..]} oder {"muster": ".."}. Im Spiel immer leer.
static var pruef := {}

const STOCK_HOEHE := 6.0 ## so viel wächst die Mauer
const UEBER := 0.9 ## so weit schwebt die Krone über dem fertigen Stockwerk, bis der Schlussstein sitzt
const BLOCK_BREITE := 6.4 ## ein Kernblock, zwei je Feld zwischen den Wandvorlagen
const BLOECKE := 38 ## je Lage, von x = -121,6 bis 121,6
const NAH := 7 ## so viele Blöcke links und rechts der Mitte zählen als nah
const LAGEN := [[0.0, 3.0], [3.0, 5.0]] ## Kernblöcke: von, bis in Metern über der alten Mauerkante
const REIHEN := 5 ## Reihen aus Verblendsteinen über der alten Kante
const SCHLUSS_HOEHE := [0.3, 4.8] ## Schlussstein über der alten Kante, Feldseite, Mitte
const MUSTER := ["atem", "links", "treppe", "rechts", "zange", "wellen"] ## Reihenfolge der Welle über die Mauer, wechselt je Stockwerk

## Der ganze Ablauf für den Bau von stock (das neue Stockwerk).
## {dauer, s, marken: {name: Sekunden}, muster, gross, blick_x, spiegel (Kamera links oder rechts), wahl (Fassung je Einstellung),
##  fenster ({Einstellung: [x von, x bis]}: dort schlagen die nahen Blöcke gerade ein), flug: {bogen, weite, zug, dreh, laenger, wucht}, schlaege: [{t, ort, gewicht, art}], kerne: [{t, j, lage, seite, flug, nah}]}
## schlaege sind nach t sortiert. ort in Weltkoordinaten im Moment des Schlags (Laufweg der Krone bei y = 0).
## Die Zeiten (marken, t der schlaege) sind bei jedem Stockwerk dieselben, nur Orte, Reihenfolge, Flug und Kamera wechseln.
static func plan(stock: int) -> Dictionary:
	var marken := {}
	for m: String in MARKEN:
		marken[m] = MARKEN[m] * S
	var saat := stock * 7919
	var gross: bool = pruef.get("gross", ist_gross(stock))
	var muster: String = pruef.get("muster", MUSTER[posmod(stock - 2, MUSTER.size())])
	var spiegel := 1.0 if stock % 2 == 0 else -1.0
	var wahl: Array = pruef.get("wahl", GROSS_WAHL if gross else _wahl(stock))
	# Flugbahnen: mal hohe Bögen, mal flach und weit, mal schräg von einer Seite. Die Sonderfassung holt die Steine von viel weiter.
	var flug := {"bogen": lerpf(0.8, 1.35, _zufall(saat, 11)), "weite": lerpf(0.9, 1.25, _zufall(saat, 12)), "zug": [0.0, -1.0, 1.0, 0.0][posmod(stock - 2, 4)],
		"dreh": lerpf(0.75, 1.4, _zufall(saat, 13)), "laenger": 0.0, "wucht": 1.0}
	if gross:
		flug = {"bogen": 2.1, "weite": 1.8, "zug": 0.0, "dreh": 1.2, "laenger": 0.7, "wucht": 1.5}
	var p := {"stock": stock, "spiegel": spiegel, "dauer": marken.ende, "s": S, "marken": marken, "muster": muster, "gross": gross, "saat": saat,
		"wahl": wahl, "flug": flug, "schlaege": [], "kerne": []}
	# Reihenfolge der Blöcke: nah nach dem Muster der Welle, fern einfach nach außen
	var reihe_nah := []
	var reihe_fern := []
	for lage in 2:
		for j in range(-BLOECKE / 2, BLOECKE / 2):
			var m := j + 0.5 # Mitte des Blocks in Blockbreiten
			if absf(m) <= NAH:
				reihe_nah.append([_rang(muster, lage, m, spiegel), j, lage])
			else:
				reihe_fern.append([lage * 100.0 + absf(m) + 0.1 * signf(m), j, lage])
	reihe_nah.sort()
	reihe_fern.sort()
	var n := 0
	var f := 0
	for k in TAKTE.size():
		var t: float = TAKTE[k] * S
		# von dort, wo die Kamera gerade hinschaut; gegen Ende der zweiten Einstellung von der anderen Seite, sie fährt dann zurück
		var seite: float = SEITE_JE_FASSUNG[1][wahl[1]] * (1.0 if k < 2 else -1.0)
		if k >= 10:
			seite = SEITE_JE_FASSUNG[3][wahl[3]]
		elif k >= 4:
			seite = SEITE_JE_FASSUNG[2][wahl[2]]
		for i in NAH_JE_TAKT[k]:
			var j: int = reihe_nah[n][1]
			var lage: int = reihe_nah[n][2]
			n += 1
			# Der erste Block darf erst nach dem Ruck starten, alle anderen fliegen lange und schwer
			var dauer := minf(2.3 + flug.laenger - 0.5 * float(k) / TAKTE.size(), t - marken.ruck - 0.05)
			p.kerne.append({"t": t + i * 0.07, "j": j, "lage": lage, "seite": seite, "flug": dauer, "nah": true})
			if i == 0:
				p.schlaege.append({"t": t, "ort": _ort(j, lage, seite, t), "gewicht": 0.75 if k > 1 else 0.9, "art": "stein"})
				if k < 10: # Verblendsteine prasseln nach, für den Klang zu einem leichten Schlag zusammengefasst
					p.schlaege.append({"t": t + 0.5 * S, "ort": _ort(j, lage, seite, t), "gewicht": 0.3, "art": "stein"})
		for i in FERN_JE_TAKT[k]:
			var j: int = reihe_fern[f][1]
			var lage: int = reihe_fern[f][2]
			f += 1
			p.kerne.append({"t": t + 0.04 + i * 0.05, "j": j, "lage": lage, "seite": -1.0 if _zufall(saat, j * 2 + lage + 500) < 0.5 else 1.0,
				"flug": minf(2.0 + flug.laenger, t - marken.ruck - 0.05), "nah": false})
	p.blick_x = (reihe_nah[0][1] + 0.5) * BLOCK_BREITE
	# Wohin die Kamera schauen soll: je Einstellung 1 bis 3 [von, bis] = dort schlagen die nahen Blöcke zuerst und zuletzt ein
	var grenzen := [marken.ruck, 12.0 * S, marken.details, marken.stille + 0.01]
	p.fenster = {}
	for e in range(1, 4):
		var xs := []
		for k: Dictionary in p.kerne:
			if k.nah and k.t > grenzen[e - 1] and k.t <= grenzen[e]:
				xs.append((k.j + 0.5) * BLOCK_BREITE)
		var halb := maxi(xs.size() / 2, 1)
		var von := 0.0
		var bis := 0.0
		for i in xs.size():
			if i < halb:
				von += xs[i] / halb
			else:
				bis += xs[i] / (xs.size() - halb)
		var mitte := (von + bis) / 2.0
		p.fenster[e] = [mitte + clampf(von - mitte, -5.0, 5.0), mitte + clampf(bis - mitte, -5.0, 5.0)]
	# Details und Schlussstein
	for i in 4:
		p.schlaege.append({"t": (19.25 + i) * S, "ort": Vector3((i - 1.5) * 12.8, -3.0 - UEBER, 0.0), "gewicht": 0.35, "art": ["pfeiler", "gesims", "pfeiler", "banner"][i]})
	p.schlaege.append({"t": marken.schluss, "ort": Vector3(0.0, -STOCK_HOEHE + (SCHLUSS_HOEHE[0] + SCHLUSS_HOEHE[1]) / 2.0, -0.4), "gewicht": 1.0, "art": "schluss"})
	p.schlaege.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	return p

## Welche Fassung jede Einstellung der Kamera bei diesem Stockwerk nimmt. Stockwerk 2 zeigt überall die erste;
## danach wechselt jede Einstellung bei jedem Stockwerk, aber nicht alle im selben Takt.
static func _wahl(stock: int) -> Array:
	var w := [0, 0, 0, 0, 0, 0]
	for n in range(3, stock + 1):
		for i in w.size():
			w[i] = (w[i] + 1 + int(fposmod(sin(n * 12.9898 + i * 78.233) * 43758.5453, 1.0) * (FASSUNGEN[i] - 1) * 0.999)) % FASSUNGEN[i]
	return w

## Beim Wechsel in eine neue Umgebung gibt es die große Sonderfassung
static func ist_gross(stock: int) -> bool:
	return stock > 1 and (stock - 1) % 6 == 0

## Wie hoch die Krone zur Zeit t über der alten Mauerkante schwebt (Meter). Am Ende genau STOCK_HOEHE.
static func hub(t: float) -> float:
	var ruck: float = MARKEN.ruck * S
	var schluss: float = MARKEN.schluss * S
	if t < ruck:
		return 0.0
	if t >= schluss:
		# setzt sich mit einem Schlag und federt ganz kurz nach
		var tau := t - schluss
		if tau < 0.09:
			return STOCK_HOEHE + UEBER * (1.0 - tau / 0.09)
		return STOCK_HOEHE + 0.07 * exp(-(tau - 0.09) * 12.0) * absf(sin((tau - 0.09) * 30.0))
	# Ruck: springt schnell 0,5 m hoch und federt, danach steigt sie schwer bis kurz vor dem zweiten Teil des Aufbaus
	var a := t - ruck
	var sprung := 0.5 * (1.0 - exp(-a * 16.0) * cos(a * 21.0))
	var oben: float = (12.0 - MARKEN.ruck) * S
	var x := clampf((a - 0.35) / (oben - 0.35), 0.0, 1.0)
	var weich := x * x * (3.0 - 2.0 * x)
	return sprung + (STOCK_HOEHE + UEBER - 0.5) * weich

## Rang eines nahen Blocks in der Reihenfolge. m: Mitte des Blocks in Blockbreiten. Die obere Lage kommt immer nach dem Block unter ihr.
static func _rang(muster: String, lage: int, m: float, spiegel: float) -> float:
	var seite := 0.1 * signf(m)
	match muster:
		"links": return m if lage == 0 else 100.0 - absf(m) + seite
		"rechts": return -m if lage == 0 else 100.0 - absf(m) - seite
		"treppe": return spiegel * m + 3.4 * lage # beide Lagen laufen als Treppe von einer Seite zur anderen
		"zange": return -absf(m) + seite if lage == 0 else 100.0 + absf(m) + seite # von außen zur Mitte, oben wieder nach außen
		"wellen": # zwei Wellen, die links und rechts der Mitte beginnen, oben laufen sie wieder zusammen
			var w := absf(absf(m) - 3.5) + seite + 0.05 * signf(absf(m) - 3.5)
			return w if lage == 0 else 100.0 - w
	# "atem": erst von der Mitte nach außen, dann von außen zurück zur Mitte, wo der Schlussstein wartet
	return absf(m) + seite if lage == 0 else 100.0 - absf(m) + seite

static func _ort(j: int, lage: int, seite: float, t: float) -> Vector3:
	var y: float = (LAGEN[lage][0] + LAGEN[lage][1]) / 2.0
	return Vector3((j + 0.5) * BLOCK_BREITE, y - hub(t), 0.0 if seite < 0.0 else 12.0)

## Fester Zufall 0..1 aus zwei Zahlen
static func _zufall(saat: int, nr: int) -> float:
	return fposmod(sin(float(saat % 1000) * 1.29898 + float(nr) * 7.8233) * 437.585453, 1.0)
