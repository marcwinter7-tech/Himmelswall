extends RefCounted
## Baut die sichtbaren Brocken: Form, Gelenke für die Bewegung, Umrisslinie.

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Arten := preload("res://src/oberflaeche/kampf/bewegung/arten.gd")

## Nur für Arten, die sich noch nach figur.gdshaderinc bewegen. Arten mit eigener Bewegung haben ihre Maße im eigenen Shader.
## Drehpunkte: Rumpf (x = ungenutzt, y = Höhe), Bein links, Bein rechts, Arm links, Arm rechts, Kopf, Platte, Splitter, Augen, Stein
const GELENKE := {
	"laeufer": [Vector3(0, 1.8, 0), Vector3(-.36, .7, 0), Vector3(.36, .7, 0), Vector3(-.75, 1.2, 0), Vector3(.75, 1.2, 0), Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3.ZERO, Vector3(0, 1.12, .7), Vector3.ZERO],
	"panzerling": [Vector3(0, 2.6, 0), Vector3(-1, .95, 0), Vector3(1, .95, 0), Vector3.ZERO, Vector3.ZERO, Vector3(0, 1.2, .8), Vector3(0, 1.4, .6), Vector3.ZERO, Vector3(0, .82, 1.1), Vector3.ZERO],
	"werfer": [Vector3(0, 4, 0), Vector3(-.58, 1.3, 0), Vector3(.58, 1.3, 0), Vector3(-1.3, 3.0, 0), Vector3(1.4, 3.3, 0), Vector3(0, 3.6, .1), Vector3.ZERO, Vector3.ZERO, Vector3(0, 4.05, .8), Vector3.ZERO],
	"anfuehrer1": [Vector3(0, 6, 0), Vector3(-1.25, 2.1, -.2), Vector3(1.25, 2.1, -.2), Vector3(-2.4, 4.1, .3), Vector3(2.4, 4.1, .3), Vector3(0, 3.8, .6), Vector3.ZERO, Vector3.ZERO, Vector3(0, 4.4, 2.7), Vector3.ZERO],
	"anfuehrer2": [Vector3(0, 8, 0), Vector3(-1.35, 2.4, 0), Vector3(1.35, 2.4, 0), Vector3(-3.1, 5.7, .1), Vector3(3.1, 5.7, .1), Vector3(0, 6.2, .8), Vector3.ZERO, Vector3.ZERO, Vector3(0, 7.05, 2.2), Vector3.ZERO],
	"anfuehrer3": [Vector3(0, 11, 0), Vector3(-1.9, 3.2, -.1), Vector3(1.9, 3.2, -.1), Vector3(-4.0, 7.3, 0), Vector3(4.0, 7.3, 0), Vector3(0, 7.8, .5), Vector3(0, 5.3, 2.5), Vector3.ZERO, Vector3(0, 9.5, 2.6), Vector3.ZERO],
	"mensch": [Vector3(0, 1.7, 0), Vector3(-.10, .76, 0), Vector3(.10, .76, 0), Vector3(-.285, 1.235, 0), Vector3(.285, 1.235, 0), Vector3(0, 1.36, 0), Vector3.ZERO, Vector3.ZERO, Vector3(0, 1.57, .16), Vector3.ZERO],
	"mensch_b": [Vector3(0, 1.7, 0), Vector3(-.10, .76, 0), Vector3(.10, .76, 0), Vector3(-.285, 1.235, 0), Vector3(.285, 1.235, 0), Vector3(0, 1.36, 0), Vector3.ZERO, Vector3.ZERO, Vector3(0, 1.57, .16), Vector3.ZERO],
	"mensch_c": [Vector3(0, 1.7, 0), Vector3(-.10, .76, 0), Vector3(.10, .76, 0), Vector3(-.285, 1.235, 0), Vector3(.285, 1.235, 0), Vector3(0, 1.36, 0), Vector3.ZERO, Vector3.ZERO, Vector3(0, 1.57, .16), Vector3.ZERO],
}
const SCHRITT := {"laeufer": 0.75, "panzerling": 0.5, "werfer": 0.55, "anfuehrer1": 0.42, "anfuehrer2": 0.42, "anfuehrer3": 0.4, "mensch": 0.6, "mensch_b": 0.6, "mensch_c": 0.6}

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
