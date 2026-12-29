extends Node3D
## Dorfbewohner, die durch die Gassen laufen und beim Durchbruch in die Häuser flüchten.
## Beim Hochbau schauen sie zu: stehen bleiben, erschrecken, staunen, ducken, jubeln. Dafür kommen Schaulustige dazu.

const Form := preload("res://src/oberflaeche/welt/landform.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const MENSCH := "res://src/oberflaeche/figuren/mensch.gd"
const ARTEN := ["mensch", "mensch_b", "mensch_c"]

const ZAHL := 16
const KLEIDER := [Color("#c8433a"), Color("#4f7fae"), Color("#e0a93a"), Color("#5f9e4a"), Color("#8c5fae"), Color("#c98a5a")]

## Standplätze beim Hochbau: x, z, STEG = auf einem Steg an der Mauer, zwischen Häusern und Treppe frei.
## Zuerst die Bewohner (auf den Wegen, damit sie danach einfach weiterlaufen), danach die Schaulustigen, das Wichtigste vorn.
const STEG := 1.0
const PLAETZE := [
	Vector3(0.4, 33.6, 0), Vector3(4.3, 33.4, 0), Vector3(5.3, 32.2, 0), Vector3(-0.4, 24.6, 0), Vector3(1.0, 23.8, 0), Vector3(4.6, 26.4, 0),
	Vector3(-2.6, 22.6, 0), Vector3(7.2, 23.2, 0), Vector3(12.6, 20.6, 0), Vector3(-12.0, 21.0, 0), Vector3(23.4, 21.2, 0), Vector3(29.0, 20.6, 0),
	Vector3(-8.2, 60.6, 0), Vector3(-1.0, 53.0, 0), Vector3(38.2, 47.6, 0), Vector3(3.6, 70.0, 0)]
const SCHAUPLAETZE := [
	Vector3(0.5, 13.3, STEG), Vector3(9.4, 13.3, STEG), Vector3(23.6, 32.4, 0), Vector3(25.0, 31.8, 0), Vector3(28.6, 35.8, 0), Vector3(20.6, 38.6, 0),
	Vector3(-0.7, 13.4, STEG), Vector3(26.0, 41.4, 0), Vector3(27.3, 42.0, 0), Vector3(21.8, 28.4, 0), Vector3(30.4, 30.2, 0), Vector3(-13.2, 13.3, STEG),
	Vector3(24.2, 36.6, 0), Vector3(22.0, 43.4, 0), Vector3(-9.6, 57.4, 0), Vector3(-6.4, 63.4, 0), Vector3(29.6, 26.4, 0), Vector3(18.8, 33.6, 0),
	Vector3(21.8, 13.3, STEG), Vector3(31.4, 38.8, 0), Vector3(25.2, 25.6, 0), Vector3(-7.4, 54.6, 0)]
const SCHAU_ZAHL := [6, 16, 22] ## Schaulustige je Grafikstufe

var _leute: Array = [] ## {bild, weg, nr, richtung, ort, tempo, pause}
var _schau: Array = [] ## Schaulustige, sonst unsichtbar: {bild, ort, tempo, ziel}
var _haeuser: PackedVector2Array
var _flucht := false
var _film: Array = [] ## Rollen im laufenden Hochbau, siehe bau_setzen
var _plan := {}
var _krone := 17.0 ## Höhe, zu der alle schauen

func bauen(haeuser: PackedVector2Array) -> void:
	_haeuser = haeuser
	Modelle.netz("haus_a") # lädt alle Modelle
	if not ResourceLoader.exists(MENSCH) or not Modelle._netze.has(ARTEN[0]):
		set_process(false)
		return
	var figur: GDScript = load(MENSCH)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in ZAHL:
		var m := _figur(figur, i, r)
		var w: Array = Form.WEGE[[0, 1, 2, 3, 4, 5][i % 6]][0]
		var n := r.randi_range(0, mini(w.size(), 5) - 2)
		_leute.append({"bild": m, "weg": w, "nr": n, "richtung": 1, "ort": (w[n] as Vector2).lerp(w[n + 1], r.randf()), "neben": r.randf_range(-1.6, 1.6), "tempo": r.randf_range(1.0, 1.6), "pause": 0.0, "ziel": Vector2.ZERO})
	for i in SCHAUPLAETZE.size():
		var m := _figur(figur, i * 5 + 1, r)
		m.visible = false
		_schau.append({"bild": m, "ort": Vector2.ZERO, "tempo": r.randf_range(1.2, 1.7), "ziel": Vector2.ZERO})

func _figur(figur: GDScript, i: int, r: RandomNumberGenerator) -> Node3D:
	var m: Node3D = figur.new()
	add_child(m)
	var art: String = ARTEN[i % ARTEN.size()]
	m.bauen(art if Modelle._netze.has(art) else ARTEN[0], KLEIDER[i % KLEIDER.size()])
	m.scale = Vector3.ONE * r.randf_range(0.92, 1.06)
	return m

func fluechten() -> void:
	_flucht = true
	for l: Dictionary in _leute:
		l.ziel = _naechstes_haus(l.ort)

func _naechstes_haus(ort: Vector2) -> Vector2:
	var ziel := Vector2.ZERO
	var nah := 1e9
	for h in _haeuser:
		if h.distance_to(ort) < nah:
			nah = h.distance_to(ort)
			ziel = h
	return ziel

func beruhigen() -> void:
	_flucht = false
	for l: Dictionary in _leute:
		l.bild.visible = true

func _process(delta: float) -> void:
	if not _film.is_empty(): # beim Hochbau stellt bau_stellen die Leute
		return
	for l: Dictionary in _leute:
		var m: Node3D = l.bild
		if not m.visible:
			continue
		var tempo: float = l.tempo
		var ziel: Vector2
		if _flucht:
			ziel = l.ziel
			tempo = 4.6
			if ziel.distance_to(l.ort) < 3.2:
				m.visible = false
		else:
			l.pause -= delta
			if l.pause > 0.0:
				_haltung(l, 0.0, delta)
				continue
			var w: Array = l.weg
			ziel = w[l.nr + (1 if l.richtung > 0 else 0)]
			var a: Vector2 = w[l.nr]
			ziel += ((w[l.nr + 1] as Vector2) - a).orthogonal().normalized() * l.neben
			if ziel.distance_to(l.ort) < 0.6:
				var neu: int = l.nr + l.richtung
				if neu < 0 or neu > w.size() - 2 or w[neu].y > 96.0 or w[neu + 1].y > 96.0:
					l.richtung = -l.richtung
				else:
					l.nr = neu
				if randf() < 0.35:
					l.pause = randf_range(1.0, 5.0)
				continue
		_gehen(l, ziel, tempo, delta)
	for l: Dictionary in _schau: # nach dem Hochbau gehen die Schaulustigen nach Hause
		if l.bild.visible:
			_gehen(l, l.ziel, 4.6 if _flucht else l.tempo, delta)
			if l.ziel.distance_to(l.ort) < 3.2:
				l.bild.visible = false

func _gehen(l: Dictionary, ziel: Vector2, tempo: float, delta: float) -> void:
	var m: Node3D = l.bild
	var d: Vector2 = (ziel - l.ort).normalized()
	l.ort += d * tempo * delta
	m.position = Vector3(l.ort.x, Form.hoehe(l.ort.x, l.ort.y), l.ort.y)
	m.rotation.y = lerp_angle(m.rotation.y, atan2(d.x, d.y), minf(1.0, delta * 6.0))
	_haltung(l, tempo, delta)

func _haltung(l: Dictionary, tempo: float, delta: float) -> void:
	l.bild.lauf = Vector2(0.0, tempo)
	l.bild.stellen(delta)

# --- Hochbau: die Leute schauen zu. Alles eine Funktion der Zeit. ---

## Verteilt Plätze und Rollen. Der Film beginnt mit einem Schnitt, darum darf hier jeder an seinen Platz springen.
func bau_setzen(plan: Dictionary, alt_hoch: float, grafik: int, _blitze: bool) -> void:
	_film.clear()
	if _leute.is_empty():
		return
	_plan = plan
	_krone = alt_hoch
	var r := RandomNumberGenerator.new()
	r.seed = plan.saat + 40
	var wer := _leute + _schau.slice(0, SCHAU_ZAHL[grafik])
	var stege := 0
	for i in wer.size():
		var platz: Vector3 = PLAETZE[i] if i < ZAHL else SCHAUPLAETZE[i - ZAHL]
		if platz.z > 0.0: # von oben nach unten auf die Stege verteilt, die es vor dem Bau schon gibt (alle 6 m einer)
			var alt := clampi(plan.stock - 1, 1, 4)
			platz.z = 6.0 * (alt - stege % alt)
			stege += 1
		var steg := platz.z > 0.0
		var ort := Vector2(platz.x, platz.y) + Vector2(r.randf_range(-0.35, 0.35), 0.0 if steg else r.randf_range(-0.35, 0.35))
		# Blick zur Mauer, dorthin, wo der erste Stein einrastet, leicht zur Mitte
		var zur_mauer := atan2((clampf(plan.blick_x, -12.0, 12.0) - ort.x) * 0.30, 12.0 - ort.y) if not steg else PI + r.randf_range(-0.5, 0.5)
		if steg: # sie lehnen am Geländer und schauen an der Wand hoch
			zur_mauer = PI + (0.9 if i % 2 else -0.9)
		var her := r.randf_range(-2.4, 2.4) # aus dieser Richtung kommen sie
		wer[i].bild.visible = true
		_film.append({"l": wer[i], "ort": ort, "boden": Form.hoehe(ort.x, ort.y) + platz.z, "steg": steg,
			"gier": zur_mauer, "her": 0.0 if steg else her, "tempo": 0.0 if steg else r.randf_range(1.0, 1.5),
			"halt": r.randf_range(0.05, 0.75), "v": r.randf(), "v2": r.randf(), "ph": r.randf() * TAU,
			"zeigt": r.randf() < 0.36, "arm": -1.0 if r.randf() < 0.5 else 1.0, # sonst Hand über den Augen oder Hände an den Wangen
			"staunt": r.randi() % 3, "jubel": r.randi() % 4, "takt": r.randf_range(0.46, 0.62), "sprung": r.randf_range(0.28, 0.52),
			"nick": clampf(atan2(alt_hoch + 1.0 - platz.z - 1.6, maxf(ort.y - 12.0, 1.5)), 0.25, 0.95)})

func bau_stellen(t: float) -> void:
	if _film.is_empty():
		return
	var m: Dictionary = _plan.marken
	# Bei jedem nahen großen Stein zucken alle ein wenig
	var schlag := 0.0
	for s: Dictionary in _plan.schlaege:
		if s.t > t:
			break
		if s.gewicht >= 0.7 and s.art == "stein":
			schlag += exp(-(t - s.t) * 9.0) * smoothstep(0.0, 0.05, t - s.t)
	schlag = minf(schlag, 1.0)
	for f: Dictionary in _film:
		_rolle(f, t, m, schlag)

## Haltung eines Zuschauers zur Zeit t
func _rolle(f: Dictionary, t: float, m: Dictionary, schlag: float) -> void:
	var v: float = f.v
	var arm: float = f.arm
	# Stehen bleiben, umdrehen, hochschauen
	var geht := smoothstep(f.halt + 0.12, f.halt - 0.12, t)
	var dreht := smoothstep(f.halt - 0.05, f.halt + 0.5, t)
	var schaut := smoothstep(f.halt + 0.1, f.halt + 0.65, t)
	var gier := lerp_angle(f.gier + f.her, f.gier, dreht)
	var ort: Vector2 = f.ort
	ort -= Vector2(sin(f.gier + f.her), cos(f.gier + f.her)) * f.tempo * maxf(f.halt - t, 0.0)
	var phase: float = f.ph + minf(t, f.halt) * 6.0
	var gang: float = geht * f.tempo / 4.5
	var vorwaerts := 1.0
	# Ruck: zusammenzucken und einen Schritt zurück
	var a: float = t - m.ruck - v * 0.12
	var schreck := smoothstep(0.0, 0.09, a) * exp(-maxf(a - 0.15, 0.0) * 2.6)
	var schritt := smoothstep(0.05, 0.5, a)
	ort -= Vector2(sin(f.gier), cos(f.gier)) * (0.0 if f.steg else 0.5 + 0.5 * f.v2) * schritt
	if a > 0.05 and a < 0.5 and not f.steg:
		gang = 0.45 * sin(PI * (a - 0.05) / 0.45)
		phase = f.ph + a * 11.0
		vorwaerts = -1.0
	# Schlussstein: kurz ducken
	var b: float = t - m.schluss - v * 0.07
	var duckt := smoothstep(0.0, 0.10, b) * smoothstep(0.85, 0.42, b)
	# Jubel, bis zum Ende, dann stehen alle wieder ruhig
	var c: float = t - m.licht + 0.25 - v * 0.30 # die Ersten reißen die Arme hoch, kurz bevor die Kamera zu ihnen schneidet
	var jubelt: float = smoothstep(0.0, 0.18, c) * smoothstep(m.ende - 0.05, m.ende - 0.4, t)
	var staunt: float = smoothstep(m.ruck + 0.7 + v * 0.8, m.ruck + 1.2 + v * 0.8, t) * smoothstep(m.schluss + 0.05, m.schluss - 0.1, t)

	var atem := sin(t * 1.7 + f.ph)
	var vor: float = 0.06 * gang - 0.10 * schaut * (1.0 - duckt) + 0.10 * schreck + 0.55 * duckt + 0.05 * schlag
	var rumpf_dreh := 0.0
	var nick: float = f.nick * 0.8 * schaut * (1.0 - 1.5 * duckt) * (1.0 - 0.35 * jubelt) + 0.04 * sin(t * 0.9 + f.ph)
	var kopf_dreh := sin(t * 0.55 + f.ph) * 0.22 * staunt
	var hocke := 0.16 * schreck + 0.50 * duckt + 0.06 * schlag
	var hoch := 0.0
	# Arme (links bei +x): hängen, abwehrend vor der Brust, beim Ducken über dem Kopf
	var l := Vector3(0.36, 0.74 + atem * 0.006, 0.10 - sin(phase) * 0.20 * gang)
	var r := Vector3(-0.36, 0.74 + atem * 0.006, 0.10 + sin(phase) * 0.20 * gang)
	l = l.lerp(Vector3(0.24, 1.36, 0.34), schreck * 0.85)
	r = r.lerp(Vector3(-0.24, 1.36, 0.34), schreck * 0.85)
	if staunt > 0.0:
		if f.zeigt: # zeigt nach oben, der Arm geht dem Geschehen nach
			var w: float = staunt * smoothstep(0.1, 0.35, 0.5 + 0.5 * sin(t * 0.8 + f.ph))
			var hin := Vector3(arm * (0.12 + 0.10 * sin(t * 1.1 + f.ph)), sin(f.nick * 0.9 + 0.15), cos(f.nick * 0.9 + 0.15)).normalized()
			var hand := Vector3(arm * 0.285, 1.232, 0.0) + hin * 0.48
			if arm > 0.0:
				l = l.lerp(hand, w)
			else:
				r = r.lerp(hand, w)
			rumpf_dreh = -arm * 0.18 * w
		elif f.staunt == 0: # Hand über den Augen
			r = r.lerp(Vector3(-0.13, 1.62, 0.22), staunt)
		elif f.staunt == 1: # beide Hände an den Wangen
			l = l.lerp(Vector3(0.17, 1.42, 0.17), staunt)
			r = r.lerp(Vector3(-0.17, 1.42, 0.17), staunt)
		else: # Hände in den Hüften
			l = l.lerp(Vector3(0.27, 0.90, 0.10), staunt)
			r = r.lerp(Vector3(-0.27, 0.90, 0.10), staunt)
	l = l.lerp(Vector3(0.13, 1.66, 0.12), duckt)
	r = r.lerp(Vector3(-0.13, 1.66, 0.12), duckt)
	if jubelt > 0.0:
		var u := fposmod(c / f.takt, 1.0)
		var bogen := 4.0 * u * (1.0 - u)
		var hopst: float = 0.25 if f.steg or f.jubel == 1 else 1.0
		hoch = bogen * f.sprung * hopst * jubelt
		hocke += 0.10 * (1.0 - smoothstep(0.0, 0.35, bogen)) * jubelt
		gang = maxf(gang, 0.42 * smoothstep(0.1, 0.7, bogen) * hopst * jubelt) # Beine leicht angezogen
		phase = f.ph
		var wedelt := sin(c * 13.0 + f.ph) * 0.10
		var auf := Vector3(0.46 + wedelt, 1.66 + 0.05 * bogen, 0.06)
		var auf_r := Vector3(-0.46 + wedelt, 1.66 + 0.05 * bogen, 0.06)
		match int(f.jubel):
			0: # beide Arme hoch, dreht sich zu den anderen
				gier += (sin(c * 1.9 + f.ph) * 0.9) * jubelt
			1: # winkt mit einem Arm zur Mauer
				auf_r = Vector3(-0.27, 0.90, 0.10)
				auf.x += wedelt * 1.2
			2: # dreht sich im Springen einmal um sich selbst, erst hin, dann zurück
				gier += TAU * smoothstep(0.35, 1.9, c)
			3: # Faust in die Luft bei jedem Sprung
				auf = Vector3(0.30, lerpf(1.25, 1.72, bogen), 0.12)
				gier -= arm * 0.7 * jubelt
		l = l.lerp(auf, jubelt)
		r = r.lerp(auf_r, jubelt)
	var bild: Node3D = f.l.bild
	bild.position = Vector3(ort.x, f.boden, ort.y)
	bild.rotation.y = gier
	_pose(bild, l, r, vor, rumpf_dreh, -nick, kopf_dreh, Vector2(phase, gang), vorwaerts, hocke, hoch, fposmod(t * 0.31 + v * 3.0, 1.0) < 0.035)

## Setzt die Gelenke der Figur unmittelbar, ohne Nachführen (mensch.gd stellen würde weich hinterherlaufen).
## hocke: 0 steht, 1 sitzt. Die Füße bleiben dabei am Boden.
func _pose(bild: Node3D, l: Vector3, r: Vector3, vor: float, dreh: float, nick: float, kopf_dreh: float, schritt: Vector2, vorwaerts: float, hocke: float, hoch: float, blinzelt: bool) -> void:
	var rumpf := Basis(Vector3.RIGHT, vor) * Basis(Vector3.UP, dreh)
	var ql: Array = bild._arm(l, 1.0, rumpf, Vector3(0.6, -0.9, -0.5))
	var qr: Array = bild._arm(r, -1.0, rumpf, Vector3(-0.6, -0.9, -0.5))
	var a := (ql[0] as Basis).get_rotation_quaternion()
	var b := (qr[0] as Basis).get_rotation_quaternion()
	bild._setzen("arm_rechts", Vector4(a.x, a.y, a.z, a.w))
	bild._setzen("arm_links", Vector4(b.x, b.y, b.z, b.w))
	bild._setzen("beugen", Vector4(qr[1], ql[1], vor, dreh))
	bild._setzen("kopf", Vector4(nick - vor * 0.7, kopf_dreh - dreh * 0.9, 0.0, 1.0 if blinzelt else 0.0))
	bild._setzen("beine", Vector4(schritt.x, schritt.y, 0.0, vorwaerts))
	var fuss := 0.565 * hocke - 0.76 * (1.0 - cos(1.45 * hocke)) # so tief sänken die Füße in den Boden
	bild._setzen("lage", Vector4(hocke, 0.10 + hoch * 0.9, 0.3 + hoch, hoch + absf(cos(schritt.x)) * 0.045 * schritt.y + fuss))

## Zurück in den Alltag: Bewohner gehen von ihrem Platz aus auf dem nächsten Weg weiter, Schaulustige gehen heim
func bau_ende() -> void:
	for f: Dictionary in _film:
		var l: Dictionary = f.l
		var bild: Node3D = l.bild
		l.ort = Vector2(bild.position.x, bild.position.z)
		bild.rotation.y = wrapf(bild.rotation.y, -PI, PI)
		if l.has("weg"):
			_einfaedeln(l)
		elif f.steg:
			bild.visible = false # wohnt gleich dort
		else:
			l.ziel = _naechstes_haus(l.ort)
	_film.clear()

func _einfaedeln(l: Dictionary) -> void:
	var nah := 1e9
	for w: Array in Form.WEGE:
		var q: Array = w[0]
		for i in q.size() - 1:
			if q[i].y > 96.0 or q[i + 1].y > 96.0:
				continue
			var d := Form.zur_strecke(l.ort, q[i], q[i + 1])
			if d < nah:
				nah = d
				l.weg = q
				l.nr = i
	l.richtung = 1 if randf() < 0.5 else -1
	l.pause = randf_range(0.0, 2.5)
