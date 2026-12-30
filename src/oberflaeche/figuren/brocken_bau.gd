extends RefCounted
## Baut die sichtbaren Brocken: Form, Gelenke für die Bewegung, Umrisslinie.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Arten := preload("res://src/oberflaeche/kampf/bewegung/arten.gd")

## Nur für die Dorfleute, sie bewegen sich nach figur.gdshaderinc. Brocken haben ihre Maße im eigenen Shader (bewegung/arten.gd).
## Drehpunkte: Rumpf (x = ungenutzt, y = Höhe), Bein links, Bein rechts, Arm links, Arm rechts, Kopf, Platte, Splitter, Augen, Stein
const GELENKE := {
	"mensch": [Vector3(0, 1.7, 0), Vector3(-.10, .76, 0), Vector3(.10, .76, 0), Vector3(-.285, 1.235, 0), Vector3(.285, 1.235, 0), Vector3(0, 1.36, 0), Vector3.ZERO, Vector3.ZERO, Vector3(0, 1.57, .16), Vector3.ZERO],
	"mensch_b": [Vector3(0, 1.7, 0), Vector3(-.10, .76, 0), Vector3(.10, .76, 0), Vector3(-.285, 1.235, 0), Vector3(.285, 1.235, 0), Vector3(0, 1.36, 0), Vector3.ZERO, Vector3.ZERO, Vector3(0, 1.57, .16), Vector3.ZERO],
	"mensch_c": [Vector3(0, 1.7, 0), Vector3(-.10, .76, 0), Vector3(.10, .76, 0), Vector3(-.285, 1.235, 0), Vector3(.285, 1.235, 0), Vector3(0, 1.36, 0), Vector3.ZERO, Vector3.ZERO, Vector3(0, 1.57, .16), Vector3.ZERO],
}
const SCHRITT := {"mensch": 0.6, "mensch_b": 0.6, "mensch_c": 0.6}

static var _stoffe := {}

static func stoff(art: String, toenung := Color.WHITE, umriss := true) -> ShaderMaterial:
	var k := art + str(toenung) + str(umriss)
	if not _stoffe.has(k):
		var bewegung := Arten.fuer(art)
		var m := ShaderMaterial.new()
		m.shader = bewegung.FIGUR
		m.set_shader_parameter("toenung", toenung)
		var u := ShaderMaterial.new()
		u.shader = bewegung.UMRISS
		if bewegung.FIGUR == Arten.Alt.FIGUR:
			for x: ShaderMaterial in [m, u]:
				x.set_shader_parameter("gelenk", PackedVector3Array(GELENKE[art]))
				x.set_shader_parameter("schritt_weite", SCHRITT[art])
		var masse: Dictionary = bewegung.masse(art)
		for x: ShaderMaterial in [m, u]:
			for name: String in masse:
				x.set_shader_parameter(name, masse[name])
		if art.begins_with("mensch"):
			u.set_shader_parameter("farbe_fern", Color("#1a1221")) # das Rissleuchten haben nur Brocken
		if umriss:
			m.next_pass = u
		_stoffe[k] = m
	return _stoffe[k]

static func bauen(art: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Modelle.netz(art)
	m.material_override = stoff(art)
	return m
