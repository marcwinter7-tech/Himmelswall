extends RefCounted
## Ein Brocken auf dem Feld. Die Bahn hängt nur davon ab, wie weit er schon ist (z).
## So genügt es, Mitspielern z zu schicken, x und Blickrichtung rechnen alle selbst aus.

const Werte := preload("res://src/daten/werte.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")

var id := 0
var art := "laeufer"
var start_x := 0.0
var ziel_x := 0.0
var phase := 0.0
var z := -Werte.LAUFWEG
var leben := 1.0
var leben_max := 1.0
var muenzen := 0.0
var schaden := 0.0
var wurf := 0.0
var wurf_rest := 0.0
var brennt := 0.0
var schub := 0.0 ## wird gerade zurückgestoßen (Meter)
var front_weg := false
var steht := false
var hoehe := 0.0
# Aus z berechnet
var ort := Vector3.ZERO
var dreh := 0.0

func stand_z() -> float:
	return -Werte.BROCKEN[art].vor_mauer

func bahn_x(zz: float) -> float:
	var t := clampf(1.0 + zz / Werte.LAUFWEG, 0.0, 1.0)
	return lerpf(start_x, ziel_x, t * t * (3.0 - 2.0 * t)) + sin(zz * 0.09 + phase) * 2.2 * smoothstep(0.0, 25.0, -zz)

func einordnen(mauer_hoehe: float) -> void:
	hoehe = mauer_hoehe
	var x := bahn_x(z)
	ort = Vector3(x, Gelaende.boden(x, minf(z, 0.0), mauer_hoehe), z)
	dreh = atan2(bahn_x(z + 1.0) - x, 1.0)

## Geschwindigkeit fürs Vorhalten
func bewegung() -> Vector3:
	if steht:
		return Vector3.ZERO
	return Vector3(sin(dreh), 0.0, cos(dreh)) * Werte.BROCKEN[art].tempo

func ist_anfuehrer() -> bool:
	return Werte.BROCKEN[art].has("anfuehrer")

func mitte() -> Vector3:
	var k: Array = Werte.BROCKEN[art].koerper[0]
	return ort + Vector3(k[0], k[1], k[2]).rotated(Vector3.UP, dreh)

func schwachpunkt() -> Vector3:
	var s: Array = Werte.BROCKEN[art].schwach
	return ort + Vector3(s[0], s[1], s[2]).rotated(Vector3.UP, dreh)

## Alles, was Mitspieler zum Aufstellen brauchen
func als_liste() -> Array:
	return [id, art, start_x, ziel_x, phase, z, leben, leben_max, front_weg, schaden]

func aus_liste(l: Array) -> void:
	id = l[0]; art = l[1]; start_x = l[2]; ziel_x = l[3]; phase = l[4]
	z = l[5]; leben = l[6]; leben_max = l[7]; front_weg = l[8]; schaden = l[9]
