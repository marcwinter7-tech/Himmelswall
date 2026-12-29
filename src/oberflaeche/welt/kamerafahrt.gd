extends Node3D
## Kamerafahrten: Titelansicht, Schlussbild (die Kamera steigt über die Mauer, am Horizont tauchen die Riesenkronen auf),
## die Einstellungen des Hochbaus und der Blick auf den Durchbruch.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")

const DAUER := 12.0
const TIEF := -330.0

var _baeume: Array = [] ## [Knoten, Zielhöhe]

func bauen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in 30:
		var a := deg_to_rad(-72.0 + 144.0 * (i + r.randf() * 0.5) / 30.0)
		var reihe := i % 3
		var weit: float = [400.0, 560.0, 720.0][reihe] * r.randf_range(0.92, 1.08)
		var mittig := smoothstep(0.55, 0.12, absf(a)) # unter dem Riss niedriger, damit er frei bleibt
		var b := Netzbau.aufstellen(Modelle.netz("riesenbaum"), Netzbau.stoff("nahstoff", {"koernung": 2.2, "massstab": 0.55}, " krone"), self, false)
		b.scale = Vector3.ONE * r.randf_range(1.35, 2.0) * lerpf(1.0, 0.8, mittig)
		b.rotation.y = r.randf() * TAU
		b.position = Vector3(sin(a) * weit, TIEF, -cos(a) * weit)
		b.visible = false
		_baeume.append([b, lerpf(r.randf_range(28.0, 62.0) + reihe * 14.0, r.randf_range(-38.0, -14.0) + reihe * 9.0, mittig)])

## Von der Dorfseite aus: Dächer vorn, dahinter die gewaltige Mauer, darüber der Riss
static func titel() -> Transform3D:
	return Transform3D(Basis(), Vector3(24.0, -9.0, 122.0)).looking_at(Vector3(6.0, 14.0, 0.0))

## fortschritt 0..1, für Bilder auch von außen aufrufbar
func stellen(kamera: Camera3D, von: Transform3D, t: float) -> void:
	var hoch := smoothstep(0.0, 0.72, t)
	var ort := von.origin.lerp(Vector3(-6.0, 52.0, 34.0), hoch)
	var blick := (Basis.looking_at(Vector3(0.06, lerpf(-0.16, 0.10, hoch), -1.0))).get_rotation_quaternion()
	kamera.global_transform = Transform3D(Basis(von.basis.get_rotation_quaternion().slerp(blick, smoothstep(0.0, 0.4, t))), ort)
	for i in _baeume.size():
		var b: Array = _baeume[i]
		b[0].visible = t > 0.02
		b[0].position.y = lerpf(TIEF, b[1], 1.0 - pow(1.0 - clampf((t - 0.18 - (i * 7 % 30) * 0.008) / 0.45, 0.0, 1.0), 3.0))

## Bewegt eine eigene Kamera, damit die Spielfigur nicht dagegen arbeitet. Danach gilt wieder die alte.
func schluss(kamera: Camera3D) -> void:
	var k := Camera3D.new()
	k.fov = kamera.fov
	k.far = maxf(kamera.far, 4000.0)
	add_child(k)
	var von := kamera.global_transform
	stellen(k, von, 0.0)
	k.make_current()
	var t := create_tween()
	t.tween_method(func(w: float) -> void: stellen(k, von, w), 0.0, 1.0, DAUER)
	await t.finished
	if is_instance_valid(kamera):
		kamera.make_current()
	k.queue_free()
	for b: Array in _baeume:
		b[0].visible = false

# --- Hochbau: mehrere Einstellungen, alle als Funktion der Zeit ---

signal _hochbau_vorbei

var _bau: Node3D
var _bau_kamera: Camera3D
var _ich: Camera3D
var _wackeln := true

## Zeigt den Hochbau mit einer eigenen Kamera, bis er vorbei oder übersprungen ist (await)
func hochbau(kamera: Camera3D, bau: Node3D, wackeln: bool) -> void:
	if not bau.laeuft:
		return
	_bau = bau
	_ich = kamera
	_wackeln = wackeln
	_bau_kamera = Camera3D.new()
	_bau_kamera.far = maxf(kamera.far, 4000.0)
	add_child(_bau_kamera)
	_bau_kamera.make_current()
	process_priority = 10 # nach dem Hochbau selbst, damit Kamera und Welt im selben Bild zusammenpassen
	_hochbau_bild()
	await _hochbau_vorbei
	if is_instance_valid(kamera):
		kamera.make_current()
	_bau_kamera.queue_free()
	_bau_kamera = null

func _process(_delta: float) -> void:
	if _bau_kamera == null:
		return
	if not _bau.laeuft or not is_instance_valid(_ich):
		_hochbau_vorbei.emit()
		return
	_hochbau_bild()

func _hochbau_bild() -> void:
	hochbau_stellen(_bau_kamera, _bau.zeit, _bau.plan, _bau.alt_hoch, _ich.global_transform, _ich.fov, _wackeln)

## Die sieben Einstellungen des Hochbaus für diesen Plan. Jede gibt es in mehreren Fassungen (fassungen), plan.wahl sucht aus:
## so sieht kein Stockwerk aus wie das davor. "boden": Ort in Metern über dem Mauerfuß, "krone": Weltkoordinaten (Laufweg bei y = 0).
## Orte und Blickziele gleiten weich von a nach b. x wird je nach Stockwerk gespiegelt.
static func einstellungen(plan: Dictionary, h: float) -> Array:
	var alle := fassungen(plan, h)
	var liste := []
	for i in alle.size():
		liste.append(alle[i][clampi(int(plan.wahl[i]), 0, alle[i].size() - 1)])
	liste.insert(liste.size() - 1, _jubel(plan))
	return liste

## Zwischen Schlussstein und Belohnung: mitten im Dorf, die Leute springen und reißen die Arme hoch. Die Dorfbewohner stehen
## bei jedem Stockwerk an denselben Plätzen (dorfleben.gd), darum wird hier nichts gespiegelt; je Stockwerk eine andere Gruppe.
static func _jubel(plan: Dictionary) -> Dictionary:
	var fassung: Array = [
		[Vector3(9.0, 2.2, 30.0), Vector3(8.3, 2.0, 30.5), Vector3(-3.0, 1.6, 36.0), Vector3(-3.0, 1.9, 36.0), 50.0],
		[Vector3(2.6, 1.4, 18.8), Vector3(2.5, 1.5, 18.2), Vector3(2.0, 2.2, 30.0), Vector3(2.0, 2.5, 30.0), 55.0],
	][posmod(int(plan.stock), 2)]
	return {"bis": plan.marken.titel, "rahmen": "boden", "fov": [fassung[4], fassung[4] - 3.0], "ort": [fassung[0], fassung[1]], "blick": [fassung[2], fassung[3]]}

## Alle Fassungen aller Einstellungen: [Einstellung][Fassung]. Die Seite, von der die nahen Blöcke kommen, steht passend
## dazu in hochbau_plan.gd (SEITE_JE_FASSUNG); wer hier eine Fassung ergänzt, trägt sie dort nach (FASSUNGEN).
static func fassungen(plan: Dictionary, h: float) -> Array:
	var s: float = plan.s
	var x: float = plan.blick_x
	var sp: float = plan.spiegel
	var m: Dictionary = plan.marken
	var a2: float = plan.fenster[2][0] # dort schlagen die Blöcke ein, solange die dritte Einstellung läuft: von a2 nach b2
	var b2: float = plan.fenster[2][1]
	var m2 := (a2 + b2) / 2.0
	var q := sp if absf(x) < 20.0 else -signf(x) # liegt der erste Einschlag weit außen, steht die Kamera auf der Seite zur Mitte hin
	return [
		# --- Auftakt: die Mauer steht still, alles hält den Atem an ---
		[
			# von der Dorfstraße aus, über den Dächern
			# (der Blick bleibt flach genug, dass die Leute auf der Straße im Bild bleiben: sie schauen hoch)
			{"bis": m.ruck, "rahmen": "boden", "fov": [56.0, 52.0],
				"ort": [Vector3(2.2, 1.2, 43.6), Vector3(2.2, 1.3, 42.4)], "blick": [Vector3(1.5, h * 0.42, 12.0), Vector3(1.5, h * 0.5, 12.0)]},
			# tief im Gras vor der Mauer, sie ragt über uns auf
			{"bis": m.ruck, "rahmen": "boden", "fov": [52.0, 49.0],
				"ort": [Vector3(9.0 * sp, 1.2, -47.0), Vector3(8.0 * sp, 1.4, -44.0)], "blick": [Vector3(-2.0 * sp, h - 5.0, 0.0), Vector3(-2.0 * sp, h - 2.0, 0.0)]},
			# hoch an der Dorfseite an der Krone entlang, Fahnen und Laternen zittern, unten liegt das Dorf
			{"bis": m.ruck, "rahmen": "boden", "fov": [50.0, 47.0],
				"ort": [Vector3(34.0 * sp, h + 4.2, 24.0), Vector3(32.0 * sp, h + 3.8, 23.0)], "blick": [Vector3(-30.0 * sp, h - 3.0, 10.0), Vector3(-30.0 * sp, h - 1.5, 10.0)]},
			# Sonderfassung: von ganz weit oben über dem Dorf, die ganze Mauer im Tal
			{"bis": m.ruck, "rahmen": "boden", "fov": [44.0, 40.0],
				"ort": [Vector3(34.0 * sp, h + 40.0, 150.0), Vector3(30.0 * sp, h + 37.0, 140.0)], "blick": [Vector3(0.0, h - 8.0, 6.0), Vector3(0.0, h - 4.0, 6.0)]},
		],
		# --- Aufbrechen: die Krone löst sich, die ersten Quader ziehen an der Kamera vorbei und fahren ein ---
		[
			# vor der Fuge auf der Feldseite
			{"bis": 12.0 * s, "rahmen": "boden", "fov": [56.0, 62.0],
				"ort": [Vector3(_wiese(x + 12.0 * q, h), h + 0.3, -15.0), Vector3(_wiese(x + 15.5 * q, h), h + 2.0, -19.5)], "blick": [Vector3(x - 0.5 * q, h + 0.8, 0.0), Vector3(x + 1.5 * q, h + 3.0, 0.0)]},
			# vor der Fuge auf der Dorfseite, über den Dächern
			{"bis": 12.0 * s, "rahmen": "boden", "fov": [56.0, 62.0],
				"ort": [Vector3(x + 12.0 * sp, h + 0.6, 29.0), Vector3(x + 15.5 * sp, h + 2.2, 33.5)], "blick": [Vector3(x - 0.5 * sp, h + 0.8, 12.0), Vector3(x + 1.5 * sp, h + 3.0, 12.0)]},
			# dicht an der Feldseite an der Mauer entlang: die Fuge reißt auf uns zu auf, die Quader fahren quer durchs Bild ein
			{"bis": 12.0 * s, "rahmen": "boden", "fov": [60.0, 66.0],
				"ort": [Vector3(_wiese(x + 15.0 * q, h), h + 1.7, -5.2), Vector3(_wiese(x + 18.5 * q, h), h + 3.6, -7.0)], "blick": [Vector3(x - 12.0 * q, h + 0.6, 0.8), Vector3(x - 12.0 * q, h + 2.4, 1.6)]},
			# Sonderfassung: draußen auf dem Feld, die Quader steigen hinter uns auf und ziehen in hohen Bögen über uns hinweg
			{"bis": 12.0 * s, "rahmen": "boden", "fov": [64.0, 58.0],
				"ort": [Vector3(x * 0.3 + 7.0 * sp, 3.0, -66.0), Vector3(x * 0.3 + 5.5 * sp, 4.2, -59.0)], "blick": [Vector3(x, h - 2.0, 0.0), Vector3(x, h + 3.0, 0.0)]},
		],
		# --- Aufbau: die Welle läuft, erst langsam, dann schneller ---
		[
			# tief von unten vom Feld an der Mauer hoch, die Quader steigen hinter der Kamera auf und ziehen über sie hinweg
			{"bis": m.details, "rahmen": "boden", "fov": [78.0, 74.0],
				"ort": [Vector3(clampf(m2 - 12.0 * sp, -22.0, 22.0), 1.5, -27.0), Vector3(clampf(m2 - 8.0 * sp, -22.0, 22.0), 1.7, -28.5)], "blick": [Vector3(a2 - 1.5 * sp, h + 0.0, 0.0), Vector3(b2 + 1.5 * sp, h + 3.5, 0.0)]},
			# aus der Dorfstraße hoch, die Quader ziehen über die Dächer
			{"bis": m.details, "rahmen": "boden", "fov": [76.0, 72.0],
				"ort": [Vector3(0.5, 2.0, 40.0), Vector3(0.4, 2.2, 37.5)], "blick": [Vector3(a2 * 0.5 - 2.0 * sp, h + 1.0, 12.0), Vector3(b2 * 0.5 + 2.0 * sp, h + 4.0, 12.0)]},
			# am Fuß der Mauer steil nach oben: die Quader fahren hoch über uns ein
			{"bis": m.details, "rahmen": "boden", "fov": [86.0, 82.0],
				"ort": [Vector3(m2 - 6.0 * sp, 1.3, -5.2), Vector3(m2 - 4.5 * sp, 1.4, -5.8)], "blick": [Vector3(a2 + 2.0 * sp, h + 2.0, 0.0), Vector3(b2 + 4.0 * sp, h + 5.0, 0.5)]},
		],
		# --- Weit weg: die ganze Mauer, die Welle läuft aus, der Schlussstein steigt auf und zieht über die Krone ---
		[
			# über dem Dorf
			{"bis": m.stille, "rahmen": "boden", "fov": [42.0, 39.0],
				"ort": [Vector3(40.0, 16.0, 104.0), Vector3(37.0, 17.0, 99.0)], "blick": [Vector3(-8.0, h - 1.0, 12.0), Vector3(-8.0, h + 2.5, 12.0)]},
			# vom Feldweg aus, der Schlussstein kommt über die Krone auf uns zu
			{"bis": m.stille, "rahmen": "boden", "fov": [50.0, 46.0],
				"ort": [Vector3(-17.0 * sp, 4.5, -76.0), Vector3(-15.5 * sp, 5.5, -71.0)], "blick": [Vector3(5.0 * sp, h - 3.0, 0.0), Vector3(5.0 * sp, h + 1.0, 0.0)]},
			# von oben über dem Dorf auf die Krone hinab, dahinter das Feld
			{"bis": m.stille, "rahmen": "boden", "fov": [50.0, 47.0],
				"ort": [Vector3(-26.0 * sp, h + 24.0, 68.0), Vector3(-22.0 * sp, h + 22.0, 62.0)], "blick": [Vector3(0.0, h + 1.0, 6.0), Vector3(0.0, h + 2.0, 4.0)]},
			# Sonderfassung: weit draußen und hoch über dem Feld, die ganze Mauer von vorn
			{"bis": m.stille, "rahmen": "boden", "fov": [42.0, 38.0],
				"ort": [Vector3(9.0 * sp, h + 9.0, -112.0), Vector3(7.0 * sp, h + 7.5, -103.0)], "blick": [Vector3(0.0, h - 3.0, 0.0), Vector3(0.0, h + 1.0, 0.0)]},
		],
		# --- Schlussstein: er hängt in der Luft, holt aus und schlägt ein ---
		[
			# schräg von unten vom Feld
			{"bis": m.licht, "rahmen": "boden", "fov": [46.0, 54.0],
				"ort": [Vector3(-10.0 * sp, 6.0, -26.0), Vector3(-11.5 * sp, 5.5, -30.0)], "blick": [Vector3(0.0, h + 2.2, -5.0), Vector3(0.0, h + 1.6, 0.0)]},
			# auf seiner Höhe von der Seite: er fährt quer durchs Bild in die Mauer
			{"bis": m.licht, "rahmen": "boden", "fov": [50.0, 57.0],
				"ort": [Vector3(13.0 * sp, h + 3.8, -17.0), Vector3(15.5 * sp, h + 3.2, -21.0)], "blick": [Vector3(0.0, h + 2.9, -5.5), Vector3(0.0, h + 2.4, 0.0)]},
			# genau von vorn, streng in der Mitte
			{"bis": m.licht, "rahmen": "boden", "fov": [40.0, 47.0],
				"ort": [Vector3(0.0, h - 2.0, -44.0), Vector3(0.0, h - 3.0, -51.0)], "blick": [Vector3(0.0, h + 2.4, -5.0), Vector3(0.0, h + 1.6, 0.0)]},
		],
		# --- Belohnung: über die Krone hinweg öffnet sich die neue Aussicht, dann sanft zurück in die Ich-Ansicht ---
		[
			{"bis": m.ende, "rahmen": "krone", "fov": [64.0, 62.0], "ich": true,
				"ort": [Vector3(3.0 * sp, 10.0, 17.0), Vector3(1.0 * sp, 5.5, 10.0)], "blick": [Vector3(10.0, -30.0, -200.0), Vector3(30.0, 90.0, -400.0)]},
			{"bis": m.ende, "rahmen": "krone", "fov": [60.0, 62.0], "ich": true,
				"ort": [Vector3(-13.0 * sp, 12.5, 21.0), Vector3(-4.0 * sp, 6.0, 11.0)], "blick": [Vector3(-30.0 * sp, -30.0, -200.0), Vector3(10.0, 80.0, -400.0)]},
			# Sonderfassung: von weit oben herab
			{"bis": m.ende, "rahmen": "krone", "fov": [56.0, 62.0], "ich": true,
				"ort": [Vector3(5.0 * sp, 24.0, 32.0), Vector3(1.0 * sp, 6.5, 11.0)], "blick": [Vector3(0.0, -45.0, -200.0), Vector3(20.0, 100.0, -400.0)]},
		],
	]

## Auf der Feldseite steht links und rechts hoher Wald bis an die Mauer. Unterhalb der Wipfel bleibt die Kamera über der Wiese.
static func _wiese(x: float, h: float) -> float:
	return x if h > 27.0 else clampf(x, -27.0, 33.0)

## Wo die Filmkamera während des Hochbaus steht, alle takt Sekunden, in Metern über dem Mauerfuß (ohne Wackeln).
## Solange sie an der Krone hängt, steht dort ein Ort weit über allem. Damit hält hochbau.gd die Flugbahnen von ihr fern.
static func hochbau_orte(plan: Dictionary, h: float, takt: float) -> PackedVector3Array:
	var liste := einstellungen(plan, h)
	var orte := PackedVector3Array()
	var von := 0.0
	var i := 0
	for n in int(plan.dauer / takt) + 2:
		var t := n * takt
		while i < liste.size() - 1 and t >= liste[i].bis:
			von = liste[i].bis
			i += 1
		var e: Dictionary = liste[i]
		var u := clampf((t - von) / (e.bis - von), 0.0, 1.0)
		orte.append((e.ort[0] as Vector3).lerp(e.ort[1], _weich(u)) if e.rahmen == "boden" else Vector3(0.0, 1e6, 0.0))
	return orte

static func _weich(u: float) -> float:
	return u * u * (3.0 - 2.0 * u) * 0.7 + u * 0.3 # weich, aber nie ganz stehend

var _liste := [] ## die Einstellungen des laufenden Hochbaus
var _liste_fuer := [-1, 0.0, null]

func hochbau_stellen(k: Camera3D, t: float, plan: Dictionary, h: float, ich: Transform3D, ich_fov: float, wackeln := true) -> void:
	if _liste_fuer != [plan.stock, h, plan.wahl]:
		_liste_fuer = [plan.stock, h, plan.wahl]
		_liste = einstellungen(plan, h)
	var liste := _liste
	var von := 0.0
	var e: Dictionary = liste[-1]
	for l: Dictionary in liste:
		if t < l.bis:
			e = l
			break
		von = l.bis
	var u := clampf((t - von) / (e.bis - von), 0.0, 1.0)
	var w := _weich(u)
	var versatz := Vector3(0.0, -(h + Plan.hub(t)), 0.0) if e.rahmen == "boden" else Vector3.ZERO
	var ort: Vector3 = (e.ort[0] as Vector3).lerp(e.ort[1], w) + versatz
	var blick: Vector3 = (e.blick[0] as Vector3).lerp(e.blick[1], w) + versatz
	var lage := Transform3D(Basis.looking_at(blick - ort), ort)
	var fov := lerpf(e.fov[0], e.fov[1], w)
	if e.has("ich"): # gleitet am Ende in die Augen der Spielfigur
		var z := smoothstep(0.45, 1.0, u)
		lage = Transform3D(Basis(lage.basis.get_rotation_quaternion().slerp(ich.basis.get_rotation_quaternion(), z)), ort.lerp(ich.origin, z))
		fov = lerpf(fov, ich_fov, z)
	# Wackeln nur bei echten Einschlägen, je näher, desto stärker
	if wackeln:
		var stoss := 0.0
		for sch: Dictionary in plan.schlaege:
			var tau: float = t - sch.t
			if tau < 0.0:
				break
			if tau < 0.7 and sch.gewicht >= 0.7:
				var ziel: Vector3 = sch.ort + (Vector3(0.0, Plan.hub(sch.t) - Plan.hub(t), 0.0))
				var nah := clampf(34.0 / maxf(ziel.distance_to(ort), 8.0), 0.0, 1.6)
				stoss += sch.gewicht * sch.gewicht * nah * exp(-tau * 7.0)
		lage.origin += lage.basis * Vector3(sin(t * 67.0), sin(t * 83.0 + 1.3), 0.0) * 0.11 * stoss
		lage.basis = lage.basis * Basis.from_euler(Vector3(sin(t * 59.0) * 0.004, 0.0, sin(t * 71.0) * 0.006) * stoss)
	k.global_transform = lage
	k.fov = fov

## Durchbruch: vom Feld aus auf das Loch, von oben sähe man es nicht
func durchbruch(kamera: Camera3D, boden: Node3D, x: float, dauer: float) -> void:
	var seite := -1.0 if x > 0.0 else 1.0
	await _zusehen(kamera, boden, [Vector3(x + seite * 14.0, 7.0, -22.0), Vector3(x + seite * 9.0, 5.5, -17.0)], [Vector3(x, 6.5, 0.0), Vector3(x, 5.0, 0.0)], dauer)

## Eigene Kamera, die fest an boden (der Welt unter der Mauerkrone) hängt und von ort[0] nach ort[1] gleitet
func _zusehen(kamera: Camera3D, boden: Node3D, ort: Array, blick: Array, dauer: float) -> void:
	var k := Camera3D.new()
	k.fov = 58.0
	k.far = maxf(kamera.far, 4000.0)
	boden.add_child(k)
	k.make_current()
	var t := create_tween()
	t.tween_method(func(w: float) -> void:
		k.position = ort[0].lerp(ort[1], w) + Vector3(sin(w * 260.0), cos(w * 310.0), 0.0) * sin(w * PI) * 0.05
		k.basis = Basis.looking_at(blick[0].lerp(blick[1], w) - k.position), 0.0, 1.0, dauer)
	await t.finished
	if is_instance_valid(kamera):
		kamera.make_current()
	k.queue_free()
