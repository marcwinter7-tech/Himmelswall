extends RefCounted
## Einfache Formen für kleine Teilchen, einmal gebaut und dann geteilt. Wenige Dreiecke, klare Flächen.

## Kantiger Splitter: verzogener Zwanzigflächner
static func splitter() -> ArrayMesh:
	var g := (1.0 + sqrt(5.0)) / 2.0
	var p: Array[Vector3] = [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g),
		Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var z := RandomNumberGenerator.new()
	z.seed = 5
	for i in p.size():
		p[i] = p[i].normalized() * 0.5 * z.randf_range(0.65, 1.1)
	return _flaechen(p, [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])

## Langer Kristall mit sechs Seiten
static func kristall() -> ArrayMesh:
	return _spindel(6, 0.24, 0.5, 0.16)

## Funke: dünne Spindel, der Shader streckt sie in Flugrichtung
static func funke() -> ArrayMesh:
	return _spindel(4, 0.16, 0.5, 0.12)

## Moosfetzen: längliches Blatt mit Knick, von beiden Seiten sichtbar
static func blatt() -> ArrayMesh:
	var p: Array[Vector3] = [Vector3(0, 0, -0.6), Vector3(-0.3, 0.1, -0.1), Vector3(0.3, 0.1, -0.1), Vector3(0, -0.04, 0.0), Vector3(-0.2, 0.14, 0.25), Vector3(0.2, 0.14, 0.25), Vector3(0, 0.12, 0.6)]
	return _flaechen(p, [0, 3, 1, 0, 2, 3, 1, 3, 4, 2, 5, 3, 3, 6, 4, 3, 5, 6], false)

static func _spindel(n: int, dick: float, lang: float, mitte: float) -> ArrayMesh:
	var p: Array[Vector3] = [Vector3(0, lang, 0), Vector3(0, -lang, 0)]
	var e: Array = []
	for i in n:
		var w := TAU * i / n
		p.append(Vector3(cos(w) * dick, mitte, sin(w) * dick))
	for i in n:
		var a := 2 + i
		var b := 2 + (i + 1) % n
		e.append_array([0, a, b, 1, b, a])
	return _flaechen(p, e)

## Dreiecke mit eigener Normale je Fläche. nach_aussen dreht jede Fläche von der Mitte weg.
static func _flaechen(p: Array[Vector3], ecken: Array, nach_aussen := true) -> ArrayMesh:
	var orte := PackedVector3Array()
	var normalen := PackedVector3Array()
	for i in range(0, ecken.size(), 3):
		var a := p[ecken[i]]
		var b := p[ecken[i + 1]]
		var c := p[ecken[i + 2]]
		var n := (c - a).cross(b - a).normalized() # Godot: im Uhrzeigersinn ist vorn
		if nach_aussen and n.dot(a + b + c) < 0.0:
			var t := b
			b = c
			c = t
			n = -n
		orte.append_array([a, b, c])
		normalen.append_array([n, n, n])
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = orte
	d[Mesh.ARRAY_NORMAL] = normalen
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	return m
