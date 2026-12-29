extends Node3D
## Wald, Büsche, Felsen, Gras, Blumen, Berge in der Ferne. Alles in Metern über dem Mauerfuß.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Form := preload("res://src/oberflaeche/welt/landform.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Druckwelle := preload("res://src/oberflaeche/welt/druckwelle.gd")

const GRAS_ANTEIL := [0.25, 0.65, 1.0] ## je Grafikstufe
const BLUMEN := [Color("#fff6ee"), Color("#f7d23e"), Color("#f08fb4"), Color("#c8433a"), Color("#8fa8f0")]
const SHADER := ["gras", "baum"] ## diese Stoffe bewegen sich beim Hochbau mit

var haeuser: PackedVector2Array ## hier stehen Häuser, also keine Bäume
var _gras: Array[MultiMeshInstance3D] = []
var _plan := {}
var _bau_grafik := 1
var _r := RandomNumberGenerator.new()

func bauen(belegt: PackedVector2Array) -> void:
	haeuser = belegt
	_r.seed = 77
	_wald()
	_felsen()
	_gras_streuen()
	_berge()

func grafik(stufe: int) -> void:
	for g in _gras:
		g.multimesh.visible_instance_count = int(g.multimesh.instance_count * GRAS_ANTEIL[stufe])

# --- Hochbau: Gras und Bäume zittern beim Grollen und biegen sich unter der Druckwelle ---

func bau_setzen(plan: Dictionary, _alt_hoch: float, stufe: int, _blitze: bool) -> void:
	_plan = plan
	_bau_grafik = stufe

func bau_stellen(t: float) -> void:
	Druckwelle.stellen(SHADER, _plan, t, _bau_grafik)

func bau_ende() -> void:
	Druckwelle.ruhe(SHADER)

func _frei(p: Vector2, abstand: float) -> bool:
	if p.y > 6.0:
		if Form.dorfweg(p) < abstand or p.distance_to(Form.MARKT) < Form.MARKT_RADIUS + 2.0 or absf(p.y - Form.bach_z(p.x)) < 6.0 or p.distance_to(Form.MUEHLE) < 9.0 or p.distance_to(Form.KIRCHE) < 12.0:
			return false
		for h in haeuser:
			if h.distance_squared_to(p) < 52.0:
				return false
	return true

func _wald() -> void:
	# Je Himmelsrichtung ein eigener Haufen, damit abgewandte Bäume gar nicht erst gezeichnet werden
	var haufen := {}
	var z := -330.0
	while z < 330.0:
		var weit := 7.0 if z < -170.0 or z > 200.0 else 5.6
		z += weit
		if z > -5.0 and z < 16.0:
			continue
		var x := -170.0
		while x < 170.0:
			x += weit * (1.5 if absf(x) > 112.0 else 1.0)
			var p := Vector2(x + _r.randf_range(-2.4, 2.4), z + _r.randf_range(-2.4, 2.4))
			var w := Form.wald(p.x, p.y)
			var einzeln := p.y > 16.0 and _r.randf() < 0.10 and w < 0.5
			if (_r.randf() > w * 0.92 and not einzeln) or not _frei(p, 3.4):
				continue
			var y := Form.hoehe(p.x, p.y)
			var steil := absf(Form.hoehe(p.x + 1.5, p.y) - y) / 1.5
			if steil > 0.95 or (absf(p.x) > 100.0 and _r.randf() < 0.3):
				continue
			var nah := einzeln or (w < 0.995 or absf(p.x) < 47.0) and p.y > -120.0 and p.y < 130.0
			var tanne := _r.randf() < (0.30 if absf(p.x) < 60.0 else 0.62)
			var art: String = ("tanne" if tanne else ["baum_a", "baum_b", "baum_c"][_r.randi() % 3]) if nah else ("tanne_fern" if tanne else "baum_fern")
			if einzeln and tanne:
				art = "baum_c"
			var k := "%s %s %s" % [art, p.y > 0.0, "m" if p.y < -165.0 or p.y > 190.0 else str(signf(p.x))]
			if not haufen.has(k):
				var leer: Array[Transform3D] = []
				haufen[k] = [art, leer, PackedColorArray()]
			var g := _r.randf_range(0.8, 1.25) * (0.75 if einzeln else 1.0)
			var b := Basis.from_euler(Vector3(_r.randf_range(-0.05, 0.05), _r.randf() * TAU, 0.0)).scaled(Vector3(g, g * _r.randf_range(0.9, 1.15), g))
			haufen[k][1].append(Transform3D(b, Vector3(p.x, y - 0.1, p.y)))
			var hell := _r.randf_range(0.88, 1.06)
			haufen[k][2].append(Color(hell * _r.randf_range(0.94, 1.08), hell, hell * 0.96))
	# Der Wald ganz hinten bleibt still, alle anderen Bäume biegen sich unter der Druckwelle
	var wald := Netzbau.stoff("baum", {"wind": 0.22, "biegsam": 0.1, "schwingen": 5.5}, " wald")
	for k: String in haufen:
		var h: Array = haufen[k]
		Netzbau.menge(Modelle.netz(h[0]), h[1], self, Modelle.stoff(Color.WHITE, false, 1.0, 0.22) if k.ends_with("m") else wald, not h[0].ends_with("fern"), h[2])

func _felsen() -> void:
	var a := {"fels_a": [], "fels_b": [], "fels_c": [], "busch": []}
	# Auf dem Feld nur am Rand (|x| > 30), damit nichts die Brocken verdeckt. Kleine Steine dürfen überall liegen.
	for i in 150:
		var p := Vector2(_r.randf_range(-62, 62), _r.randf_range(-165, -4))
		var art: String = ["fels_a", "fels_b", "busch", "busch", "fels_c", "fels_c"][_r.randi() % 6]
		if art != "fels_c" and absf(p.x) < (31.0 if art == "fels_a" else 34.0) or Form.feldweg(p.x, p.y) < 1.0:
			continue
		a[art].append([p, _r.randf_range(0.55, 1.15)])
	for i in 130:
		var p := Vector2(_r.randf_range(-74, 74), _r.randf_range(24, 190))
		if _frei(p, 1.0):
			a[["busch", "busch", "fels_c", "fels_a"][_r.randi() % 4]].append([p, _r.randf_range(0.45, 0.95)])
	for i in 40: # Ufersteine
		var x := _r.randf_range(-80, 80)
		if absf(x - Form.BRUECKE_X) > 5.0:
			a["fels_c"].append([Vector2(x, Form.bach_z(x) + (1.0 if i % 2 else -1.0) * _r.randf_range(3.8, 5.2)), _r.randf_range(0.6, 1.4)])
	for art: String in a:
		var orte: Array[Transform3D] = []
		for e: Array in a[art]:
			orte.append(Netzbau.lage(Vector3(e[0].x, Form.hoehe(e[0].x, e[0].y) - 0.08, e[0].y), _r.randf() * TAU, e[1]))
		Netzbau.menge(Modelle.netz(art), orte, self, Netzbau.stoff("baum", {"biegsam": 0.75, "schwingen": 8.0}, " busch") if art == "busch" else Modelle.stoff())
	# Felswände, in denen die Mauer links und rechts verschwindet
	var waende: Array[Transform3D] = []
	for s: float in [-1.0, 1.0]:
		for z: float in [-150.0, -118.0, -86.0, -56.0, -30.0, -9.0, 20.0, 44.0, 72.0, 104.0, 138.0]:
			var x := s * (101.0 + _r.randf_range(-3, 5))
			waende.append(Transform3D(Basis.from_euler(Vector3(0, -s * PI / 2.0 + _r.randf_range(-0.35, 0.35), 0)).scaled(Vector3(1.4, _r.randf_range(1.2, 1.6), 0.9)), Vector3(x, Form.hoehe(x - s * 8.0, z) - 4.0, z)))
	Netzbau.menge(Modelle.netz("felswand"), waende, self, Modelle.stoff())
	var schilf: Array[Transform3D] = []
	for i in 46:
		var x := _r.randf_range(-70, 70)
		if absf(x - Form.BRUECKE_X) > 5.0:
			var z := Form.bach_z(x) + (1.0 if i % 2 else -1.0) * _r.randf_range(3.2, 4.0)
			schilf.append(Netzbau.lage(Vector3(x, -1.0, z), _r.randf() * TAU, _r.randf_range(0.7, 1.1)))
	Netzbau.menge(Modelle.netz("schilf"), schilf, self, Netzbau.stoff("baum", {"wind": 2.0, "biegsam": 0.6, "schwingen": 9.0}, " schilf"), false)

func _gras_streuen() -> void:
	var stoff := Netzbau.stoff("gras")
	for teil in 4: # drei Streifen Feld, ein Streifen Dorf
		var gras: Array[Transform3D] = []
		var blumen: Array[Transform3D] = []
		var farben := PackedColorArray()
		var von: float = [-4.0, -42.0, -90.0, 24.0][teil]
		var bis: float = [-42.0, -90.0, -155.0, 100.0][teil]
		for i: int in [3000, 2600, 1900, 1800][teil]:
			var p := Vector2(_r.randf_range(-50, 50), lerpf(von, bis, _r.randf()))
			# in Flecken wachsen lassen
			var fleck := sin(p.x * 0.31 + sin(p.y * 0.21) * 2.0) * sin(p.y * 0.27 + 1.0)
			if fleck < _r.randf_range(-0.7, 0.35):
				continue
			var weg := Form.feldweg(p.x, p.y) if teil < 3 else (99.0 if _frei(p, 0.5) else 0.0)
			if weg < 0.4:
				continue
			var t := Netzbau.lage(Vector3(p.x, Form.hoehe(p.x, p.y) - 0.03, p.y), _r.randf() * TAU, _r.randf_range(0.8, 1.6))
			if weg > 1.5 and fleck > 0.45 and _r.randf() < 0.38:
				blumen.append(t)
				farben.append(BLUMEN[int(absf(sin(floorf(p.x / 9.0) * 3.1 + floorf(p.y / 9.0) * 5.7)) * 4.99)])
			else:
				gras.append(t)
		_gras.append(Netzbau.menge(Modelle.netz("grasbueschel"), gras, self, stoff, false))
		_gras.append(Netzbau.menge(Modelle.netz("blume"), blumen, self, stoff, false, farben))

func _berge() -> void:
	var arten: Array = [[], []]
	for e: Array in [ # Winkel in Grad (0 = über dem Feld), Entfernung, Größe
			[-62, 560, 2.3], [-46, 640, 2.9], [-31, 760, 2.6], [-17, 900, 2.0], [16, 900, 2.1], [29, 740, 2.7], [44, 620, 2.8], [60, 540, 2.2], [78, 560, 1.8], [-80, 560, 1.9],
			[104, 600, 2.0], [122, 700, 2.4], [140, 780, 2.8], [158, 860, 2.3], [178, 940, 2.6], [-160, 840, 2.2], [-142, 760, 2.7], [-124, 680, 2.4], [-104, 600, 1.9]]:
		var w: float = deg_to_rad(e[0])
		var g: float = e[2]
		var b := Basis.from_euler(Vector3(0, -w + _r.randf_range(-0.3, 0.3), 0)).scaled(Vector3(g, g * _r.randf_range(0.8, 1.05), g))
		arten[_r.randi() % 2].append(Transform3D(b, Vector3(sin(w) * e[1], -12.0, -cos(w) * e[1])))
	for i in 2:
		var orte: Array[Transform3D] = []
		orte.assign(arten[i])
		Netzbau.menge(Modelle.netz(["berg_a", "berg_b"][i]), orte, self, Modelle.stoff(), false)
