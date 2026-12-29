extends RefCounted
## Zielen und Schießen: führt die Waffen, lässt Geschosse fliegen und meldet Treffer.
## Gerechnet wird ab der Bildmitte, gezeigt ab der Waffe. Beide Bahnen enden am selben Punkt.

const Werte := preload("res://src/daten/werte.gd")
const Waffe := preload("res://src/logik/waffe.gd")
const Geschosse := preload("res://src/logik/geschosse.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")

signal getroffen(schwach: bool)
signal abgefeuert(waffe: Waffe, ladung: float)

var waffen := {}
var art := "jagdbogen"
var geschosse := Geschosse.new()
var _spannt := false
var _laedt := false
var _abzug := false

func waffe(team: RefCounted) -> Waffe:
	if not waffen.has(art):
		waffen[art] = Waffe.new(art, team)
	return waffen[art]

## Bedient die Waffe. abzug = gedrückt, frei = darf überhaupt schießen. Gibt Klangnamen zurück.
func bedienen(delta: float, abzug: bool, frei: bool, zielt: bool, kamera: Camera3D, sitzung: Node, muendung: Callable, kampfbild: Node) -> PackedStringArray:
	var klaenge := PackedStringArray()
	var team: RefCounted = sitzung.team
	var w := waffe(team)
	if not frei:
		if w.ladung > 0.0:
			w.loslassen()
		abzug = false
	if abzug and not _abzug and w.laden_rest > 0.0:
		klaenge.append("pistole_leer")
	_abzug = abzug
	var schuesse := w.schritt(delta, abzug, team)
	for s: Dictionary in schuesse:
		_feuern(w, s, zielt, kamera, sitzung, muendung, kampfbild)
	if not schuesse.is_empty():
		klaenge.append("bogen_schuss" if art == "jagdbogen" else "pistole_schuss")
		abgefeuert.emit(w, schuesse[0].ladung)
	if w.ladung > 0.0 and not _spannt:
		klaenge.append("bogen_spannen")
	_spannt = w.ladung > 0.0
	if w.laden_rest > 0.0 and not _laedt:
		klaenge.append("pistole_laden")
	_laedt = w.laden_rest > 0.0
	# Andere Waffen laden im Hintergrund nicht weiter, aber ihre Pause läuft ab
	for a: String in waffen:
		if a != art:
			waffen[a].warten = maxf(0.0, waffen[a].warten - delta)
	return klaenge

func _feuern(w: Waffe, s: Dictionary, zielt: bool, kamera: Camera3D, sitzung: Node, muendung: Callable, kampfbild: Node) -> void:
	var team: RefCounted = sitzung.team
	var f := Waffe.flug(art, s.ladung, team)
	var grad := Waffe.streuung(art, s.ladung, zielt, team)
	var b := kamera.global_basis
	var winkel := randf() * TAU
	var weit := tan(deg_to_rad(grad)) * sqrt(randf())
	var richtung := (-b.z + b.x * cos(winkel) * weit + b.y * sin(winkel) * weit).normalized()
	var ort: Vector3 = kamera.global_position + b.x * float(s.seite)
	var tempo: Vector3 = richtung * f[0]
	var g := geschosse.neu(art, ort, tempo, f[1], s.ladung, true)
	sitzung.geschossen(art, ort, tempo, f[1], s.ladung)
	if kampfbild:
		var start: Vector3 = muendung.call(w.linke_hand) + b.x * float(s.seite) * 0.25
		# Die sichtbare Bahn beginnt an der Waffe und läuft bis zum Einschlag auf die gerechnete zu
		var t := _flugzeit(ort, tempo, f[1], g.dicke, sitzung)
		kampfbild.schuss_zeigen(art, start, tempo + (ort - start) / t, f[1], s.ladung, true, g.nr)

## Schätzt, wann der Schuss etwas trifft (Sekunden)
func _flugzeit(ort: Vector3, tempo: Vector3, fall: float, dicke: float, sitzung: Node) -> float:
	var hoehe: float = sitzung.hoehe()
	var p := ort
	var v := tempo
	for i in 40:
		v.y -= fall * 0.05
		var n := p + v * 0.05
		for z: Variant in sitzung.brocken.values():
			var r := Geschosse.pruefen(p, n, dicke, z.art, z.ort + z.bewegung() * (i * 0.05), z.dreh)
			if not r.is_empty():
				return maxf((i + r.t) * 0.05, 0.06)
		if n.z < 0.0 and n.y < Gelaende.boden(n.x, n.z, hoehe):
			return maxf((i + 0.5) * 0.05, 0.06)
		p = n
	return 2.0

func fliegen(delta: float, sitzung: Node, kampfbild: Node) -> void:
	if geschosse.liste.is_empty():
		return
	for e: Dictionary in geschosse.schritt(delta, sitzung.brocken.values(), sitzung.hoehe()):
		var g: Geschosse.Geschoss = e.geschoss
		if kampfbild:
			kampfbild.schuss_endet(g.nr, e.art, e.ort)
		if e.art == "brocken":
			sitzung.treffer(e.ziel, g.waffe, g.ladung, e.schwach, e.front, e.entfernung, e.ort)
			getroffen.emit(e.schwach)

func abraeumen(kampfbild: Node) -> void:
	for g in geschosse.liste:
		if kampfbild:
			kampfbild.schuss_endet(g.nr, "weg", g.ort)
	geschosse.liste.clear()
