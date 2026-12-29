extends "res://src/oberflaeche/kampf/bewegung/grund.gd"
## Bewegung wie vor dem Bewegungssystem: gemeinsamer Sinus-Gang aus figur.gdshaderinc.
## Gilt für jede Art, bis sie ihre eigene Bewegung bekommt. Dann erbt ihre Datei von grund.gd statt von hier.

const FIGUR := preload("res://assets/shader/figur.gdshader")
const UMRISS := preload("res://assets/shader/figur_umriss.gdshader")
## Schritte je Meter
const TAKT := {"laeufer": 1.7, "panzerling": 1.5, "werfer": 1.35, "anfuehrer1": 0.72, "anfuehrer2": 0.66, "anfuehrer3": 0.55}

var _hieb_zeit := randf()
var _wurf := 9.0
var _alter := 5.0

func einrichten(f: MeshInstance3D, b: RefCounted, frisch: bool) -> void:
	figur = f
	brocken = b
	_alter = 0.0 if frisch else 5.0
	platte = 0.0 if b.front_weg else 1.0
	figur.set_instance_shader_parameter("wachsen", 0.02 if frisch else 1.0)

func schritt(delta: float, weg: float, vor: bool, _dreht: float) -> void:
	_alter += delta
	var laeuft := weg > delta * 0.4 and vor
	gang = move_toward(gang, 1.0 if laeuft else 0.0, delta * 4.0)
	var alt := takt
	takt += (minf(weg, 1.0) if vor else -weg * 0.4) * TAKT[brocken.art]
	if brocken.ist_anfuehrer() and gang > 0.5 and floori(alt / PI) != floori(takt / PI):
		meldet.emit("stampft", 1.0)
	# An der Mauer: gleichmäßig zuschlagen
	if brocken.steht and brocken.schaden > 0.0:
		var vorher := _hieb_zeit
		_hieb_zeit = fmod(_hieb_zeit + delta * (0.7 if brocken.ist_anfuehrer() else 1.1), 1.0)
		var s := _hieb_zeit
		hieb = smoothstep(0.0, 0.55, s) * (1.0 - smoothstep(0.55, 0.68, s))
		if vorher < 0.62 and s >= 0.62:
			meldet.emit("hieb", 0.45 if not brocken.ist_anfuehrer() else 1.2)
	else:
		hieb = move_toward(hieb, 0.0, delta * 3.0)
	_wurf += delta
	var arm := smoothstep(0.0, 0.12, _wurf) * (1.0 - smoothstep(0.25, 0.8, _wurf))
	blitz = move_toward(blitz, 0.0, delta * 6.5)
	feuer = move_toward(feuer, 1.0 if brocken.brennt > 0.0 else 0.0, delta * 3.0)
	for p: Array in [["takt", takt], ["gang", gang], ["hieb", hieb], ["wurf_arm", arm], ["stein", smoothstep(1.2, 2.4, _wurf)], ["platte", platte], ["blitz", blitz], ["feuer", feuer]]:
		figur.set_instance_shader_parameter(p[0], p[1])
	if _alter < 1.2:
		var w := clampf(_alter / 0.8, 0.02, 1.0)
		figur.set_instance_shader_parameter("wachsen", w * (1.0 + 0.35 * sin(w * PI)))

func treffer(wie: String, _richtung: Vector3) -> void:
	blitz = (1.0 if wie == "schwach" else 0.65) * (1.0 if blitze else MATT)

func werfen() -> void:
	_wurf = 0.0

func sterben(_wie: String, _richtung: Vector3) -> bool:
	return false
