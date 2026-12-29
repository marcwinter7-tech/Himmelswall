extends RefCounted
## Eine gedämpfte Feder: Der Wert läuft weich zum Ziel, schießt etwas darüber und schwingt aus.
## Bleibt auch bei wenigen Bildern je Sekunde ruhig, weil sie in kleinen Schritten rechnet.

const SCHRITT := 1.0 / 120.0

var wert := 0.0
var ziel := 0.0
var tempo := 0.0
var haerte := 320.0 ## höher: schneller
var daempfung := 0.42 ## 1 schwingt gar nicht über, 0,3 federt deutlich nach

func _init(start := 0.0, hart := 320.0, daempft := 0.42) -> void:
	wert = start
	ziel = start
	haerte = hart
	daempfung = daempft

func schritt(delta: float) -> float:
	var rest := minf(delta, 0.1)
	var reibung := 2.0 * daempfung * sqrt(haerte)
	while rest > 0.0:
		var d := minf(rest, SCHRITT)
		tempo += ((ziel - wert) * haerte - tempo * reibung) * d
		wert += tempo * d
		rest -= d
	return wert

## Anstoßen, höchstens bis zu dieser Geschwindigkeit. So schaukeln sich viele Stöße hintereinander nicht auf.
func stoss(kraft: float, hoechstens := INF) -> void:
	var grenze := maxf(absf(kraft), hoechstens if hoechstens < INF else absf(tempo + kraft))
	tempo = clampf(tempo + kraft, -grenze, grenze)

func ruht(genau := 0.0008) -> bool:
	return absf(wert - ziel) < genau and absf(tempo) < genau * 30.0

func beruhigen() -> void:
	wert = ziel
	tempo = 0.0
