extends RefCounted
## Der Schlussstein eines Stockwerks: der letzte, gewaltige Stein, der beim Hochbau einschlägt und danach für immer
## auf der Feldseite in der Mitte der Mauer sitzt. Ursprung unten in der Mitte, Rücken in der Mauer (+z), Schauseite nach -z.
## Der Körper kommt aus Blender (werkzeuge/modelle/mauer.py, drei Fassungen und eine Prunkfassung), die Stockwerkszahl wird
## aus römischen Ziffern daraufgesetzt. Alles wird zu einem einzigen Netz verschmolzen: ein Zeichenaufruf je Stein.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")

const FASSUNGEN := ["schlussstein_a", "schlussstein_b", "schlussstein_c"]
const ROEMISCH := [[40, "xl"], [10, "x"], [9, "ix"], [5, "v"], [4, "iv"], [1, "i"]]
const BREITEN := {"i": 0.40, "v": 0.84, "x": 0.84, "l": 0.66} ## wie in mauer.py, bei 1 m Höhe
const MITTE := 2.1 ## Höhe der Zahl über dem Fuß des Steins
const LUFT := 0.07 ## zwischen zwei Ziffern
## Zahl auf der Platte: Tiefe der Platte, Platz in der Breite, Höhe höchstens und mindestens, Farbe (hoch 1/2,2), Glühen
const SCHLICHT := {"vor": 0.93, "platz": 3.10, "hoch": 1.50, "tief": 1.20, "farbe": Color(0.40, 0.20, 0.22), "glut": 0.0}
const PRUNK := {"vor": 1.005, "platz": 2.25, "hoch": 1.30, "tief": 0.95, "farbe": Color(1.0, 0.86, 0.50), "glut": 0.25}

static func bauen(stock: int, eltern: Node3D) -> Node3D:
	var prunk: bool = Plan.ist_gross(stock)
	var r := RandomNumberGenerator.new()
	r.seed = stock * 7919 + 11
	# Jeder Stein hat einen eigenen, leicht wärmeren oder kühleren Ton
	var ton := r.randf_range(-0.03, 0.03)
	var hell := r.randf_range(0.96, 1.02)
	var netz := Verbund.new()
	netz.dazu("schlussstein_gross" if prunk else FASSUNGEN[stock % FASSUNGEN.size()], Transform3D(), Color(hell + ton, hell, hell - ton))
	_zahl(netz, roemisch(stock), PRUNK if prunk else SCHLICHT)
	return netz.fertig(eltern)

## 2 bis 48 (geht bis 89)
static func roemisch(zahl: int) -> String:
	var s := ""
	for z: Array in ROEMISCH:
		while zahl >= z[0] and not (z[0] == 40 and zahl >= 50):
			s += z[1]
			zahl -= z[0]
	return s

## Kurze Zahlen stehen groß in der Mitte, lange werden erst kleiner und dann schmaler
static func _zahl(netz: Verbund, text: String, m: Dictionary) -> void:
	var weit := LUFT * (text.length() - 1)
	for z in text:
		weit += BREITEN[z]
	var hoch := clampf(m.platz / weit, m.tief, m.hoch)
	var schmal: float = minf(hoch, m.platz / weit)
	var x := -weit / 2.0
	for z in text:
		x += BREITEN[z] / 2.0
		netz.dazu("ziffer_" + z, Transform3D(Basis.from_scale(Vector3(schmal, hoch, 1.0)), Vector3(x * schmal, MITTE, m.vor)), m.farbe, m.glut)
		x += BREITEN[z] / 2.0 + LUFT

## Sammelt Modelle in einem Netz. Die Modelle schauen nach +z und werden dabei zur Feldseite (-z) gedreht.
class Verbund:
	var _p := PackedVector3Array()
	var _n := PackedVector3Array()
	var _f := PackedColorArray()
	var _uv := PackedVector2Array()
	var _i := PackedInt32Array()

	func dazu(name: String, lage: Transform3D, farbe: Color, glut := -1.0) -> void:
		var a := Modelle.netz(name).surface_get_arrays(0)
		var t := Transform3D(Basis(Vector3.UP, PI)) * lage
		var o := _p.size()
		_p.append_array(t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		var nb := t.basis.inverse().transposed()
		for n: Vector3 in a[Mesh.ARRAY_NORMAL]:
			_n.append((nb * n).normalized())
		for f: Color in a[Mesh.ARRAY_COLOR]:
			_f.append(f * farbe)
		for u: Vector2 in a[Mesh.ARRAY_TEX_UV]:
			_uv.append(u if glut < 0.0 else Vector2(glut, 0.0))
		for i: int in a[Mesh.ARRAY_INDEX]:
			_i.append(o + i)

	func fertig(eltern: Node3D) -> MeshInstance3D:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _p
		a[Mesh.ARRAY_NORMAL] = _n
		a[Mesh.ARRAY_COLOR] = _f
		a[Mesh.ARRAY_TEX_UV] = _uv
		a[Mesh.ARRAY_INDEX] = _i
		return Netzbau.aufstellen(Netzbau.aus_feldern(a), Netzbau.stoff("nahstoff"), eltern)
