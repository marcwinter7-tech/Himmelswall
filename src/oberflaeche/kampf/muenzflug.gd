extends Node3D
## Münzen springen aus besiegten Brocken und fliegen zum Spieler. Gutgeschrieben ist das Geld schon vorher.

signal angekommen

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const ZAHL := 90
const NULL := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -500, 0))

var _mm: MultiMesh
var _teile := [] ## je Münze null oder [Ort, Tempo, Alter, Wartezeit, Drehung]
var _naechste := 0
var _ziel := Vector3.ZERO

func _init() -> void:
	var orte: Array[Transform3D] = []
	for i in ZAHL:
		orte.append(NULL)
	_teile.resize(ZAHL)
	var m := Modelle.menge("muenze", orte, self, Modelle.stoff(Color.WHITE, false, 1.0), 0.0, false)
	m.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	_mm = m.multimesh

func werfen(ort: Vector3, zahl: int, weite: float) -> void:
	for i in zahl:
		_teile[_naechste] = [ort + Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * weite,
			Vector3(randf_range(-4, 4), randf_range(7, 13), randf_range(-4, 4)) * (0.6 + weite * 0.3), 0.0, 0.55 + i * 0.05, randf() * TAU]
		_naechste = (_naechste + 1) % ZAHL

func schritt(delta: float, spieler_ort: Vector3) -> void:
	delta = minf(delta, 0.05)
	_ziel = spieler_ort
	for i in ZAHL:
		var t: Variant = _teile[i]
		if t == null:
			continue
		t[2] += delta
		var g := 1.0
		if t[2] < t[3]:
			t[1].y -= 18.0 * delta
			t[0] += t[1] * delta
		else:
			# Im Bogen zum Spieler, je weiter weg, desto schneller
			var a: float = t[2] - t[3]
			var hin: Vector3 = _ziel - t[0]
			var weit := hin.length()
			t[0] += hin.normalized() * minf(weit, (18.0 + a * 130.0) * delta) + Vector3(0, maxf(0.0, 1.0 - a * 1.6) * 9.0 * delta, 0)
			g = clampf(weit / 6.0, 0.25, 1.0)
			if weit < 1.2 or a > 4.0:
				_teile[i] = null
				_mm.set_instance_transform(i, NULL)
				angekommen.emit()
				continue
		# In der Ferne größer, sonst sieht man sie nicht
		g *= clampf(spieler_ort.distance_to(t[0]) / 28.0, 0.35, 2.4)
		t[4] += delta * 9.0
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, t[4]) * Basis(Vector3.RIGHT, 0.4) * Basis.from_scale(Vector3.ONE * g), t[0]))
