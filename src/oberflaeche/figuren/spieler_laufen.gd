extends RefCounted
## Laufen, Rennen, Springen auf der Mauer. Ohne Physik-Motor: Grenzen und Kästen stehen in src/daten/orte.gd.

const Werte := preload("res://src/daten/werte.gd")
const Orte := preload("res://src/daten/orte.gd")
const RADIUS := 0.35
const FALL := 16.0

signal schritt_gemacht
signal gesprungen
signal gelandet(wucht: float)

var ort := Vector3.ZERO
var tempo := Vector3.ZERO
var am_boden := true
var phase := 0.0 ## Schrittphase in Radiant, ein Schritt je PI
var gang := 0.0 ## 0 steht, 1 läuft, bis 1.4 beim Rennen
var tuerme := 0 ## so viele Turmplätze sind bebaut und im Weg
var _weg := 0.0

## lauf: x = rechts, y = zurück (wie Input.get_vector), höchstens Länge 1
func schritt(delta: float, lauf: Vector2, gier: float, rennen: bool, springen: bool) -> void:
	lauf = lauf.limit_length(1.0)
	var soll := Vector3(lauf.x, 0.0, lauf.y).rotated(Vector3.UP, gier)
	soll *= Werte.TEMPO_RENNEN if rennen and lauf.y < 0.3 else Werte.TEMPO_LAUFEN
	var griff := (13.0 if soll.length_squared() > 0.01 else 11.0) if am_boden else 3.0
	var f := 1.0 - exp(-griff * delta)
	tempo.x += (soll.x - tempo.x) * f
	tempo.z += (soll.z - tempo.z) * f
	if am_boden and springen:
		tempo.y = Werte.SPRUNG
		am_boden = false
		gesprungen.emit()
	if not am_boden:
		tempo.y -= FALL * delta
	var vorher := ort
	ort += tempo * delta
	if ort.y <= 0.0 and not am_boden:
		ort.y = 0.0
		am_boden = true
		gelandet.emit(-tempo.y)
		tempo.y = 0.0
	_grenzen()
	var weit := Vector2(ort.x - vorher.x, ort.z - vorher.z).length()
	gang = lerpf(gang, clampf(weit / maxf(delta, 0.001) / Werte.TEMPO_LAUFEN, 0.0, 1.4) if am_boden else 0.0, 1.0 - exp(-10.0 * delta))
	if am_boden:
		# längere Schritte beim Rennen
		phase = fmod(phase + weit / lerpf(1.35, 1.8, clampf(gang - 1.0, 0.0, 0.4) / 0.4) * PI, TAU * 64.0)
		_weg += weit
		if _weg > lerpf(1.35, 1.8, clampf(gang - 1.0, 0.0, 0.4) / 0.4):
			_weg = 0.0
			schritt_gemacht.emit()

func _grenzen() -> void:
	for name: String in Orte.HINDERNISSE:
		if name.begins_with("turm") and int(name.trim_prefix("turm")) >= tuerme:
			continue
		var k: Array = Orte.HINDERNISSE[name]
		var dx: float = ort.x - k[0]
		var dz: float = ort.z - k[1]
		var rx: float = k[2] + RADIUS - absf(dx)
		var rz: float = k[3] + RADIUS - absf(dz)
		if rx <= 0.0 or rz <= 0.0:
			continue
		# auf dem kürzeren Weg hinausschieben, so gleitet man an der Kante entlang
		if rx < rz:
			ort.x += rx * (1.0 if dx >= 0.0 else -1.0)
			tempo.x = 0.0
		else:
			ort.z += rz * (1.0 if dz >= 0.0 else -1.0)
			tempo.z = 0.0
	if absf(ort.x) > Orte.LAUF_X:
		ort.x = signf(ort.x) * Orte.LAUF_X
		tempo.x = 0.0
	if ort.z < Orte.LAUF_Z_VORN or ort.z > Orte.LAUF_Z_HINTEN:
		ort.z = clampf(ort.z, Orte.LAUF_Z_VORN, Orte.LAUF_Z_HINTEN)
		tempo.z = 0.0

func an_stelle(p: Vector3) -> void:
	ort = p
	tempo = Vector3.ZERO
	am_boden = p.y <= 0.0
	_grenzen()
