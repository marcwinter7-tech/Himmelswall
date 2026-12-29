extends RefCounted
## Der Zeitplan des Hochbaus als Daten: wann die Krone abhebt, welcher Quader wann einrastet, wann der Schlussstein fällt.
## Bild (hochbau.gd, kamerafahrt.gd) und Klang lesen beide von hier, darum liegen die Schläge genau auf dem Bild.
## Kein Zufall von außen: derselbe Plan bei allen Mitspielern, nur das Stockwerk entscheidet.

const S := 5.0 / 12.0 ## ein Schlag der Musik in Sekunden; alle Marken liegen auf diesem Raster
## Marken in Schlägen, bei jedem Stockwerk gleich (die Musik ist fest darauf gebaut)
const MARKEN := {"ruck": 4.0, "aufbau": 8.0, "details": 18.0, "stille": 22.5, "schluss": 24.0, "licht": 26.0, "ende": 32.0}
## Schläge, auf denen Kernblöcke einrasten: erst langsam, dann jeder, dann jeder halbe
const TAKTE := [8.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 18.5, 19.0, 19.5, 20.0, 20.5, 21.0, 21.5, 22.0, 22.5]
## Wie viele Blöcke je Takt in der Nähe (hörbar) und in der Ferne (laufen nur mit)
const NAH_JE_TAKT := [1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 1, 1, 2, 2, 2, 2, 2, 1, 1]
const FERN_JE_TAKT := [0, 0, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 3]

## Von welcher Seite die nahen Blöcke je Takt kommen (-1 Feld, 1 Dorf), passend zu den Einstellungen der Kamera
const SEITE_JE_TAKT := [-1, -1, 1, 1, -1, -1, -1, -1, -1, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1]

const STOCK_HOEHE := 6.0 ## so viel wächst die Mauer
const UEBER := 0.9 ## so weit schwebt die Krone über dem fertigen Stockwerk, bis der Schlussstein sitzt
const BLOCK_BREITE := 6.4 ## ein Kernblock, zwei je Feld zwischen den Wandvorlagen
const BLOECKE := 38 ## je Lage, von x = -121,6 bis 121,6
const NAH := 7 ## so viele Blöcke links und rechts der Mitte zählen als nah
const LAGEN := [[0.0, 3.0], [3.0, 5.0]] ## Kernblöcke: von, bis in Metern über der alten Mauerkante
const REIHEN := 5 ## Reihen aus Verblendsteinen über der alten Kante
const SCHLUSS_HOEHE := [0.3, 4.8] ## Schlussstein über der alten Kante, Feldseite, Mitte
const MUSTER := ["atem", "links", "rechts"] ## Reihenfolge der Welle über die Mauer

## Der ganze Ablauf für den Bau von stock (das neue Stockwerk).
## {dauer, s, marken: {name: Sekunden}, muster, gross, blick_x, spiegel (Kamera links oder rechts), schlaege: [{t, ort, gewicht, art}], kerne: [{t, j, lage, seite, flug, nah}]}
## schlaege sind nach t sortiert. ort in Weltkoordinaten im Moment des Schlags (Laufweg der Krone bei y = 0).
static func plan(stock: int) -> Dictionary:
	var marken := {}
	for m: String in MARKEN:
		marken[m] = MARKEN[m] * S
	var saat := stock * 7919
	var muster: String = MUSTER[posmod(stock - 2, MUSTER.size())]
	var p := {"stock": stock, "spiegel": 1.0 if stock % 2 == 0 else -1.0, "dauer": marken.ende, "s": S, "marken": marken, "muster": muster, "gross": ist_gross(stock), "saat": saat, "schlaege": [], "kerne": []}
	# Reihenfolge der Blöcke: nah nach dem Muster der Welle, fern einfach nach außen
	var nah := [[], []]
	var fern := [[], []]
	for lage in 2:
		for j in range(-BLOECKE / 2, BLOECKE / 2):
			var m := j + 0.5 # Mitte des Blocks in Blockbreiten
			if absf(m) <= NAH:
				nah[lage].append([_rang(muster, lage, m), j])
			else:
				fern[lage].append([absf(m) + 0.1 * signf(m), j])
		nah[lage].sort()
		fern[lage].sort()
	var reihe_nah: Array = nah[0] + nah[1]
	var reihe_fern: Array = fern[0] + fern[1]
	var n := 0
	var f := 0
	for k in TAKTE.size():
		var t: float = TAKTE[k] * S
		for i in NAH_JE_TAKT[k]:
			var j: int = reihe_nah[n][1]
			var lage := 0 if n < nah[0].size() else 1
			n += 1
			# Der erste Block darf erst nach dem Ruck starten, alle anderen fliegen lange und schwer
			var flug := minf(2.3 - 0.5 * float(k) / TAKTE.size(), t - marken.ruck - 0.05)
			var seite: float = SEITE_JE_TAKT[k] # von dort, wo die Kamera gerade hinschaut
			p.kerne.append({"t": t + i * 0.07, "j": j, "lage": lage, "seite": seite, "flug": flug, "nah": true})
			if i == 0:
				p.schlaege.append({"t": t, "ort": _ort(j, lage, seite, t), "gewicht": 0.75 if k > 1 else 0.9, "art": "stein"})
				if k < 10: # Verblendsteine prasseln nach, für den Klang zu einem leichten Schlag zusammengefasst
					p.schlaege.append({"t": t + 0.5 * S, "ort": _ort(j, lage, seite, t), "gewicht": 0.3, "art": "stein"})
		for i in FERN_JE_TAKT[k]:
			var j: int = reihe_fern[f][1]
			var lage := 0 if f < fern[0].size() else 1
			f += 1
			p.kerne.append({"t": t + 0.04 + i * 0.05, "j": j, "lage": lage, "seite": -1.0 if _zufall(saat, j * 2 + lage + 500) < 0.5 else 1.0, "flug": 2.0, "nah": false})
	p.blick_x = (reihe_nah[0][1] + 0.5) * BLOCK_BREITE
	# Details und Schlussstein
	for i in 4:
		p.schlaege.append({"t": (19.25 + i) * S, "ort": Vector3((i - 1.5) * 12.8, -3.0 - UEBER, 0.0), "gewicht": 0.35, "art": ["pfeiler", "gesims", "pfeiler", "banner"][i]})
	p.schlaege.append({"t": marken.schluss, "ort": Vector3(0.0, -STOCK_HOEHE + (SCHLUSS_HOEHE[0] + SCHLUSS_HOEHE[1]) / 2.0, -0.4), "gewicht": 1.0, "art": "schluss"})
	p.schlaege.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	return p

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

static func _rang(muster: String, lage: int, m: float) -> float:
	match muster:
		"links": return m if lage == 0 else -absf(m) + 0.1 * signf(m)
		"rechts": return -m if lage == 0 else -absf(m) - 0.1 * signf(m)
	# "atem": erst von der Mitte nach außen, dann von außen zurück zur Mitte, wo der Schlussstein wartet
	return absf(m) + 0.1 * signf(m) if lage == 0 else -absf(m) + 0.1 * signf(m)

static func _ort(j: int, lage: int, seite: float, t: float) -> Vector3:
	var y: float = (LAGEN[lage][0] + LAGEN[lage][1]) / 2.0
	return Vector3((j + 0.5) * BLOCK_BREITE, y - hub(t), 0.0 if seite < 0.0 else 12.0)

## Fester Zufall 0..1 aus zwei Zahlen
static func _zufall(saat: int, nr: int) -> float:
	return fposmod(sin(float(saat % 1000) * 1.29898 + float(nr) * 7.8233) * 437.585453, 1.0)
