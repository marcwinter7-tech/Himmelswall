extends Node3D
## Titelansicht und Schlussbild: Die Kamera steigt über die Mauer, am Horizont tauchen die Riesenkronen des Wipfelmeers auf.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")

const DAUER := 12.0
const TIEF := -330.0

var _baeume: Array = [] ## [Knoten, Zielhöhe]

func bauen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in 30:
		var a := deg_to_rad(-72.0 + 144.0 * (i + r.randf() * 0.5) / 30.0)
		var reihe := i % 3
		var weit: float = [400.0, 560.0, 720.0][reihe] * r.randf_range(0.92, 1.08)
		var mittig := smoothstep(0.55, 0.12, absf(a)) # unter dem Riss niedriger, damit er frei bleibt
		var b := Netzbau.aufstellen(Modelle.netz("riesenbaum"), Netzbau.stoff("nahstoff", {"koernung": 2.2, "massstab": 0.55}, " krone"), self, false)
		b.scale = Vector3.ONE * r.randf_range(1.35, 2.0) * lerpf(1.0, 0.8, mittig)
		b.rotation.y = r.randf() * TAU
		b.position = Vector3(sin(a) * weit, TIEF, -cos(a) * weit)
		b.visible = false
		_baeume.append([b, lerpf(r.randf_range(28.0, 62.0) + reihe * 14.0, r.randf_range(-38.0, -14.0) + reihe * 9.0, mittig)])
	for i in 13: # Nebel zu ihren Füßen
		var a := deg_to_rad(-66.0 + 11.0 * i)
		var n := Netzbau.aufstellen(Modelle.netz(["wolke_a", "wolke_c"][i % 2]), Netzbau.stoff("wolke"), self, false)
		n.position = Vector3(sin(a) * 340.0, TIEF, -cos(a) * 340.0)
		n.scale = Vector3(2.4, 1.0, 1.6)
		n.rotation.y = -a
		n.visible = false
		_baeume.append([n, lerpf(34.0, -26.0, smoothstep(0.55, 0.12, absf(a)))])

## Von der Dorfseite aus: Dächer vorn, dahinter die gewaltige Mauer, darüber der Riss
static func titel() -> Transform3D:
	return Transform3D(Basis(), Vector3(24.0, -9.0, 122.0)).looking_at(Vector3(6.0, 14.0, 0.0))

## fortschritt 0..1, für Bilder auch von außen aufrufbar
func stellen(kamera: Camera3D, von: Transform3D, t: float) -> void:
	var hoch := smoothstep(0.0, 0.72, t)
	var ort := von.origin.lerp(Vector3(-6.0, 52.0, 34.0), hoch)
	var blick := (Basis.looking_at(Vector3(0.06, lerpf(-0.16, 0.10, hoch), -1.0))).get_rotation_quaternion()
	kamera.global_transform = Transform3D(Basis(von.basis.get_rotation_quaternion().slerp(blick, smoothstep(0.0, 0.4, t))), ort)
	for i in _baeume.size():
		var b: Array = _baeume[i]
		b[0].visible = t > 0.02
		b[0].position.y = lerpf(TIEF, b[1], 1.0 - pow(1.0 - clampf((t - 0.18 - (i * 7 % 30) * 0.008) / 0.45, 0.0, 1.0), 3.0))

## Bewegt eine eigene Kamera, damit die Spielfigur nicht dagegen arbeitet. Danach gilt wieder die alte.
func schluss(kamera: Camera3D) -> void:
	var k := Camera3D.new()
	k.fov = kamera.fov
	k.far = maxf(kamera.far, 4000.0)
	add_child(k)
	var von := kamera.global_transform
	stellen(k, von, 0.0)
	k.make_current()
	var t := create_tween()
	t.tween_method(func(w: float) -> void: stellen(k, von, w), 0.0, 1.0, DAUER)
	await t.finished
	if is_instance_valid(kamera):
		kamera.make_current()
	k.queue_free()
	for b: Array in _baeume:
		b[0].visible = false
