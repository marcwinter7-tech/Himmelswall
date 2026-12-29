extends Node3D
## Die Mauerkrone, auf der man steht. Bleibt beim Hochbauen, wo sie ist. Maße kommen aus src/daten/orte.gd.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Orte := preload("res://src/daten/orte.gd")

const NAH := 32.0 ## so weit reicht die fein gebaute Krone, dahinter eine schlichte
const GELAENDER_Z := 11.62

var fundamente: Array[MeshInstance3D] = []
var _laternen: Array[OmniLight3D] = []

func bauen() -> void:
	var nah := Netzbau.stoff("nahstoff", {"koernung": 1.0})
	var boden: Array[Transform3D] = []
	for i in 5:
		boden.append(Transform3D(Basis(), Vector3(-NAH + i * 12.8, 0, 0)))
	Netzbau.menge(Modelle.netz("krone_boden"), boden, self, nah)
	# Zinnen: eine Lücke liegt bei x = 0
	var br := [[], [], []]
	var gel: Array[Transform3D] = []
	for i in 20:
		var x := -NAH + Orte.ZINNEN_ABSTAND * (i + 0.5)
		br[(i * 7 + i / 3) % 3].append(Transform3D(Basis(), Vector3(x, 0, 0)))
		gel.append(Transform3D(Basis(), Vector3(x, 0, GELAENDER_Z)))
	for k in 3:
		var o: Array[Transform3D] = []
		o.assign(br[k])
		Netzbau.menge(Modelle.netz(["bruestung_a", "bruestung_b", "bruestung_c"][k]), o, self, nah)
	Netzbau.menge(Modelle.netz("gelaender"), gel, self, nah)
	var fern: Array[Transform3D] = []
	var sims: Array[Transform3D] = []
	for i in 7:
		for s: float in [-1.0, 1.0]:
			fern.append(Transform3D(Basis(), Vector3(s * (NAH + 6.4 + i * 12.8), 0, 0)))
	for i in range(-14, 14):
		sims.append(Netzbau.lage(Vector3(i * 6.4 + 3.2, -0.05, 0.0), PI))
		sims.append(Netzbau.lage(Vector3(i * 6.4 + 3.2, -0.05, 12.0)))
	Netzbau.menge(Modelle.netz("krone_fern"), fern, self, nah)
	Netzbau.menge(Modelle.netz("krone_gesims"), sims, self, nah)
	# Unterbau, damit man nirgends hindurchsieht
	var b := Netzbau.new()
	b.kasten(Vector3(-124, -1.4, -0.1), Vector3(124, -0.30, 12.1))
	b.kasten(Vector3(-NAH, -0.1, 11.2), Vector3(NAH, 0.0, 12.55))
	b.fertig(Netzbau.stoff("mauerstein", {}, " krone"), self)
	_ausstattung(nah)
	_stoffe()
	for p: Vector3 in Orte.TUERME:
		var f := Netzbau.aufstellen(Modelle.netz("fundament"), nah, self)
		f.position = p
		fundamente.append(f)

func grafik(stufe: int) -> void:
	for l in _laternen:
		l.visible = stufe > 0

func _ausstattung(nah: Material) -> void:
	# [Modell, x, z, Drehung in Grad, Größe]. Alles steht am Rand, wo man nicht hinläuft.
	var a := [
		["fass", -3.9, 11.05, 10, 1.0], ["fass", -4.75, 11.12, 80, 0.92], ["kiste", -5.8, 11.05, 6, 0.86],
		["kiste", 3.7, 11.05, -5, 0.9], ["sack", 4.55, 11.05, 40, 1.0], ["sack", 4.95, 11.2, 130, 0.85],
		["kiste", -13.6, 11.0, 12, 1.0], ["kiste", -14.6, 11.05, -4, 0.9], ["kiste", -14.05, 11.0, 30, 0.75, 0.85], ["fass", -12.6, 11.05, 0, 1.0],
		["fass", 12.4, 11.05, 50, 1.0], ["fass", 13.2, 11.1, 5, 0.95], ["sack", 14.1, 11.05, 70, 1.0], ["kiste", 15.4, 11.05, 8, 0.9],
		["fass", -21.6, 11.0, 0, 1.0], ["sack", -20.8, 11.1, 20, 1.0], ["kiste", 21.6, 11.0, -12, 1.0], ["fass", 20.6, 11.1, 0, 0.9],
		["kiste", -26.4, 2.2, 14, 1.15], ["kiste", -27.6, 2.0, -6, 1.1], ["kiste", -27.0, 2.1, 25, 0.95, 0.98], ["fass", -26.2, 3.6, 0, 1.1], ["fass", -27.1, 4.1, 40, 1.0], ["sack", -26.0, 9.3, 0, 1.1], ["sack", -26.6, 9.9, 90, 1.0], ["kiste", -27.6, 9.4, 40, 1.1],
		["fass", 26.3, 2.0, 10, 1.1], ["fass", 27.2, 2.5, 60, 1.05], ["fass", 26.6, 2.9, 20, 1.0], ["kiste", 26.4, 9.6, -10, 1.15], ["kiste", 27.6, 9.2, 12, 1.1], ["kiste", 26.9, 9.4, 35, 0.9, 1.0], ["sack", 26.2, 8.3, 0, 1.0],
	]
	# Köcher lehnen innen an den Zinnen
	for x: float in [-1.6, 4.8, -8.0, 11.2, -14.4, 17.6, -20.8]:
		a.append(["koecher", x - 0.3, 1.0, x * 40.0, 0.82])
	for s: float in [-1.0, 1.0]:
		for i in 4: # Absperrung quer über den Laufweg
			a.append(["absperrung", s * (Orte.LAUF_X + 1.1), 1.0 + 1.4 + i * 2.75, 90, 0.86])
	var haufen := {}
	for e: Array in a:
		if not haufen.has(e[0]):
			var leer: Array[Transform3D] = []
			haufen[e[0]] = leer
		haufen[e[0]].append(Netzbau.lage(Vector3(e[1], e[5] if e.size() > 5 else 0.0, e[2]), deg_to_rad(e[3]), e[4]))
	var lat: Array[Transform3D] = []
	for x: float in [-28.8, -19.2, -9.6, 9.6, 19.2, 28.8]:
		lat.append(Netzbau.lage(Vector3(x, 0, 11.3), deg_to_rad(90.0)))
		var l := OmniLight3D.new()
		l.position = Vector3(x, 1.95, 10.8)
		l.light_color = Color("#ffb45a")
		l.light_energy = 0.55
		l.omni_range = 4.5
		l.distance_fade_enabled = true
		l.distance_fade_begin = 30.0
		add_child(l)
		_laternen.append(l)
	haufen["laterne"] = lat
	for n: String in haufen:
		Netzbau.menge(Modelle.netz(n), haufen[n], self, nah)

func _stoffe() -> void:
	var stangen: Array[Transform3D] = []
	var banner: Array[Transform3D] = []
	for i in range(-5, 5): # lange Banner auf den Wandvorlagen, außen und innen
		var x := i * 12.8 + 6.4
		for s in 2:
			var t := Netzbau.lage(Vector3(x, -2.55, -0.5 if s == 0 else 12.5), PI if s == 0 else 0.0)
			stangen.append(t)
			banner.append(t * Transform3D(Basis(), Vector3(0, -0.02, 0.34)))
	Netzbau.menge(Modelle.netz("bannerstange"), stangen, self, Netzbau.stoff("nahstoff"), false)
	Netzbau.menge(Netzbau.bahn(2.2, 7.0, Vector3.RIGHT, Vector3.DOWN), banner, self, Netzbau.stoff("stoffbahn"))
	var masten: Array[Transform3D] = []
	var fahnen: Array[Transform3D] = []
	for x: float in [-24.0, 24.0, -44.8, 44.8, -70.4, 70.4]:
		masten.append(Netzbau.lage(Vector3(x, 0, 11.35)))
		fahnen.append(Netzbau.lage(Vector3(x, 5.35, 11.35), 0.35))
	Netzbau.menge(Modelle.netz("fahnenmast"), masten, self, Netzbau.stoff("nahstoff"))
	Netzbau.menge(Netzbau.bahn(1.5, 3.4, Vector3.UP, Vector3.RIGHT, 6, 18), fahnen, self, Netzbau.stoff("stoffbahn", {"art": 1, "masse": Vector2(1.5, 3.4)}, " fahne"))
