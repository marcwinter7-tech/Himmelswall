extends RefCounted
## Fliegende Pfeile und Kugeln und die Prüfung, was sie treffen. Rechnet ohne Bild und ohne Physik-Knoten.

const Werte := preload("res://src/daten/werte.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")

class Geschoss:
	var nr := 0
	var waffe := ""
	var ladung := 1.0
	var ort: Vector3
	var tempo: Vector3
	var fall := 0.0
	var weg := 0.0
	var dicke := 0.1
	var eigenes := true ## nur eigene Geschosse melden Treffer

var liste: Array[Geschoss] = []
var _nr := 0

func neu(waffe: String, ort: Vector3, tempo: Vector3, fall: float, ladung := 1.0, eigenes := true) -> Geschoss:
	var g := Geschoss.new()
	_nr += 1
	g.nr = _nr
	g.waffe = waffe
	g.ort = ort
	g.tempo = tempo
	g.fall = fall
	g.ladung = ladung
	g.eigenes = eigenes
	g.dicke = Werte.WAFFEN[waffe].dicke
	liste.append(g)
	return g

## Bewegt alle Geschosse. ziele: Liste aus {id, art, ort, dreh, front_weg}.
## Gibt zurück, was geendet hat: [{geschoss, art: "brocken"/"boden"/"mauer"/"weg", ort, ziel, schwach, front, entfernung}]
func schritt(delta: float, ziele: Array, mauer_hoehe: float) -> Array:
	var ende := []
	for i in range(liste.size() - 1, -1, -1):
		var g := liste[i]
		var von := g.ort
		g.tempo.y -= g.fall * delta
		var nach := von + g.tempo * delta
		var laenge := von.distance_to(nach)
		var bester := {}
		var beste := 2.0
		for z: Variant in ziele:
			var r := pruefen(von, nach, g.dicke + g.weg * Werte.TREFFER_HILFE, z.art, z.ort, z.dreh)
			if not r.is_empty() and r.t < beste:
				beste = r.t
				bester = r
				bester.ziel = z.id
				bester.front = r.front and not z.front_weg
		if beste <= 1.0:
			var p := von.lerp(nach, beste)
			ende.append({"geschoss": g, "art": "brocken", "ort": p, "ziel": bester.ziel, "schwach": bester.schwach, "front": bester.front, "entfernung": g.weg + laenge * beste})
			liste.remove_at(i)
			continue
		g.ort = nach
		g.weg += laenge
		var b := Gelaende.boden(nach.x, nach.z, mauer_hoehe)
		if nach.y < b and nach.z < 0.0:
			var t := clampf((von.y - b) / maxf(von.y - nach.y, 0.001), 0.0, 1.0)
			ende.append({"geschoss": g, "art": "boden", "ort": von.lerp(nach, t)})
			liste.remove_at(i)
		elif g.weg > Werte.WAFFEN[g.waffe].reichweite or nach.y < -60.0:
			ende.append({"geschoss": g, "art": "weg", "ort": nach})
			liste.remove_at(i)
	return ende

## Trifft die Strecke von–nach diesen Brocken? Leer oder {t, schwach, front}
static func pruefen(von: Vector3, nach: Vector3, dicke: float, art: String, ort: Vector3, dreh: float) -> Dictionary:
	var w: Dictionary = Werte.BROCKEN[art]
	var s: Array = w.schwach
	# grobe Prüfung zuerst: weit weg vom Brocken heißt fertig
	var mitte := ort + Vector3(0.0, s[1] * 0.5, 0.0)
	var weit: float = s[1] + s[3] + 4.0
	if Geometry3D.get_closest_point_to_segment(mitte, von, nach).distance_squared_to(mitte) > weit * weit:
		return {}
	var basis := Basis(Vector3.UP, dreh)
	var a := basis.inverse() * (von - ort)
	var b := basis.inverse() * (nach - ort)
	var t_koerper := 9.0
	for k: Array in w.koerper:
		t_koerper = minf(t_koerper, _kugel(a, b, Vector3(k[0], k[1], k[2]), k[3] + dicke))
	var t_schwach := _kugel(a, b, Vector3(s[0], s[1], s[2]), s[3] + dicke)
	if t_koerper > 1.0 and t_schwach > 1.0:
		return {}
	# Der Körper davor schützt die Schwachstelle, ein halber Meter Überlappung zählt noch
	var spiel := 0.5 / maxf(a.distance_to(b), 0.001)
	if t_schwach <= 1.0 and t_schwach <= t_koerper + spiel:
		return {"t": t_schwach, "schwach": true, "front": false}
	return {"t": t_koerper, "schwach": false, "front": w.has("front") and a.lerp(b, t_koerper).z > -0.4}

## Erster Schnitt der Strecke a–b mit einer Kugel als Anteil 0 bis 1, sonst 9
static func _kugel(a: Vector3, b: Vector3, m: Vector3, r: float) -> float:
	var d := b - a
	var f := a - m
	var aa := d.dot(d)
	if aa < 0.0000001:
		return 0.0 if f.length_squared() <= r * r else 9.0
	var bb := f.dot(d)
	var cc := f.dot(f) - r * r
	if cc <= 0.0:
		return 0.0
	var q := bb * bb - aa * cc
	if q < 0.0:
		return 9.0
	var t := (-bb - sqrt(q)) / aa
	return t if t >= 0.0 and t <= 1.0 else 9.0

## Richtung, mit der ein Schuss ein bewegtes Ziel trifft (für Bots und Helfer)
static func vorhalt(von: Vector3, ziel: Vector3, ziel_tempo: Vector3, tempo: float, fall: float) -> Vector3:
	var t := von.distance_to(ziel) / tempo
	var p := ziel
	for i in 6:
		p = ziel + ziel_tempo * t + Vector3(0.0, 0.5 * fall * t * t, 0.0)
		t = von.distance_to(p) / tempo
	return (p - von).normalized()
