extends RefCounted
## Bodenhöhe des Schlachtfelds. Regeln und Bild benutzen dieselbe Formel, damit Brocken auf dem Boden stehen.
## y = 0 ist der Laufweg oben auf der Mauer, der Boden liegt um die Mauerhöhe darunter.

static func huegel(x: float, z: float) -> float:
	var nah := smoothstep(4.0, 26.0, -z) # am Mauerfuß eben
	var h := sin(x * 0.055 + z * 0.021) * 0.9 + sin(z * 0.06 - x * 0.017 + 1.3) * 0.8 + sin(x * 0.13 + 2.0) * sin(z * 0.11) * 0.45
	# hinten steigt das Feld leicht an, so sieht man ferne Brocken besser
	return (h + smoothstep(60.0, 150.0, -z) * 5.0) * nah

static func boden(x: float, z: float, mauer_hoehe: float) -> float:
	return huegel(x, z) - mauer_hoehe
