extends RefCounted
## Wie sich der Jagdbogen biegt. Dieselbe Formel steckt in assets/shader/ansicht.gdshaderinc,
## so sitzt die Sehne immer genau in den Kerben der Wurfarme.

const ARM_AB := 0.17
const KERBE := Vector2(0.603, 0.168) ## Höhe und Tiefe der Kerbe im entspannten Bogen
const PFEIL := Vector3(-0.011, 0.0735, 0.168) ## Hier sitzt der Pfeil auf der ruhenden Sehne
const ZUG := 0.23 ## So weit wird die Sehne in der Ich-Ansicht gezogen
const STUFEN := 24

static var _tafel := PackedFloat32Array()

## Krümmung der Wurfarme für einen Zug in Metern. Die Sehne bleibt dabei gleich lang.
static func kruemmung(zug: float) -> float:
	if _tafel.is_empty():
		for i in STUFEN + 1:
			_tafel.append(_suchen(ZUG * 1.6 * i / STUFEN))
	var x := clampf(zug / (ZUG * 1.6), 0.0, 1.0) * STUFEN
	var i := mini(int(x), STUFEN - 1)
	return lerpf(_tafel[i], _tafel[i + 1], x - i)

static func kerbe(k: float, seite: float) -> Vector3:
	var s := KERBE.x - ARM_AB
	if absf(k) < 0.0005:
		return Vector3(0.0, seite * KERBE.x, KERBE.y)
	var a := k * s
	return Vector3(0.0, seite * (ARM_AB + sin(a) / k - KERBE.y * sin(a)), (1.0 - cos(a)) / k + KERBE.y * cos(a))

static func _suchen(zug: float) -> float:
	var hand := PFEIL + Vector3(0.0, 0.0, zug)
	var lang := KERBE.x * 2.0
	var unten := 0.0
	var oben := 4.0
	for i in 24:
		var k := (unten + oben) * 0.5
		if kerbe(k, 1.0).distance_to(hand) + kerbe(k, -1.0).distance_to(hand) > lang:
			unten = k
		else:
			oben = k
	return oben
