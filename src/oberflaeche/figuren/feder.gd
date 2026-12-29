extends RefCounted
## Eine gedämpfte Feder für alles, was nachschwingen soll. Genau gerechnet, darum bei jeder Bildrate gleich.

var wert := Vector3.ZERO
var tempo := Vector3.ZERO
var takt: float ## Schwingungen je Sekunde
var daempfung: float ## 0 schwingt ewig, 1 kommt ohne Überschwingen zur Ruhe

func _init(schwingungen: float, d: float, anfang := Vector3.ZERO) -> void:
	takt = schwingungen
	daempfung = d
	wert = anfang

## Ein Bild weiter in Richtung ziel. ruhig = true nimmt das Überschwingen weg (Einstellung "wackeln" ist aus).
func schritt(delta: float, ziel := Vector3.ZERO, ruhig := false) -> Vector3:
	var w := TAU * takt
	var x := wert - ziel
	var d := 1.0 if ruhig else daempfung
	if d > 0.995:
		var e := exp(-w * delta)
		var s := tempo + x * w
		wert = ziel + (x + s * delta) * e
		tempo = (tempo - s * w * delta) * e
		return wert
	var wd := w * sqrt(1.0 - d * d)
	var h := exp(-d * w * delta)
	var c := cos(wd * delta)
	var s := sin(wd * delta)
	wert = ziel + (x * c + (tempo + x * (d * w)) * (s / wd)) * h
	tempo = (tempo * c - (tempo * (d * w) + x * (w * w)) * (s / wd)) * h
	return wert

## Anstoßen, sodass die Feder aus der Ruhe ungefähr so weit ausschlägt. sofort = Anteil, der ohne Anlauf da ist.
func stoss(weite: Vector3, sofort := 0.0) -> void:
	wert += weite * sofort
	var d := minf(daempfung, 0.99)
	tempo += weite * ((1.0 - sofort) * TAU * takt * exp(d / sqrt(1.0 - d * d) * acos(d)))
