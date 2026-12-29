extends RefCounted
## Wie die Landschaft auf den Hochbau antwortet, als reine Funktion der Zeit: Grollen im Auftakt, kleiner Stoß beim Ruck,
## Zittern unter den schweren Blöcken und die große Druckwelle nach dem Schlussstein. Bewegt wird in druckwelle.gdshaderinc.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")

const TEMPO := 64.0 ## Meter je Sekunde, wie WELLE_TEMPO im Shader
const MITTE := Vector2(0.0, 6.0) ## Mitte der Mauer in x, z
const AUS := Vector4(0.0, 6.0, -100.0, 0.0)
const STILL := Vector4(0.0, 0.0, 1.0, 0.0)

## Mitte x, z, Radius, Stärke der laufenden Welle
static func welle(plan: Dictionary, t: float) -> Vector4:
	var tau: float = t - plan.marken.schluss
	if tau > 0.0:
		var g := 1.3 if plan.gross else 1.0
		if tau < 2.6 * g:
			return Vector4(MITTE.x, MITTE.y, TEMPO * tau, g * (1.0 - smoothstep(1.8 * g, 2.6 * g, tau)))
		return AUS
	tau = t - plan.marken.ruck
	if tau > 0.0 and tau < 1.1: # nur ein Stoß nahe der Mauer
		return Vector4(MITTE.x, MITTE.y, TEMPO * tau, 0.28 * (1.0 - smoothstep(0.3, 1.1, tau)))
	return AUS

## Ort x, z, Reichweite, Stärke des Zitterns. Es zählt immer nur das stärkste.
static func beben(plan: Dictionary, t: float, grafik: int) -> Vector4:
	var ruck: float = plan.marken.ruck
	var grollen := smoothstep(0.1, ruck, t) if t < ruck else exp(-(t - ruck) * 4.0)
	var b := Vector4(MITTE.x, MITTE.y, 150.0, grollen if grollen > 0.02 else 0.0)
	if grafik == 0:
		return b
	for k: Dictionary in plan.kerne: # die nahen Blöcke lassen das Gras am Mauerfuß kurz erzittern
		if k.nah and t >= k.t and t < k.t + 0.6:
			var s := 0.8 * exp(-(t - k.t) * 7.0)
			if s > b.w:
				b = Vector4((k.j + 0.5) * 6.4, -4.0 if k.seite < 0.0 else 16.0, 24.0, s)
	return b

## Stellt alle Stoffe dieser Shader auf den Zeitpunkt t
static func stellen(shader: Array, plan: Dictionary, t: float, grafik: int) -> void:
	_setzen(shader, welle(plan, t), beben(plan, t, grafik), t)

static func ruhe(shader: Array) -> void:
	_setzen(shader, AUS, STILL, 0.0)

static func _setzen(shader: Array, w: Vector4, b: Vector4, t: float) -> void:
	for n: String in shader:
		for m in Netzbau.alle(n):
			m.set_shader_parameter("druckwelle", w)
			m.set_shader_parameter("beben", b)
			m.set_shader_parameter("bauzeit", t)
