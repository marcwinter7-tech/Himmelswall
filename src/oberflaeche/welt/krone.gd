extends Node3D
## Die Mauerkrone, auf der man steht. Bleibt beim Hochbauen, wo sie ist. Maße kommen aus src/daten/orte.gd.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Orte := preload("res://src/daten/orte.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")
const Welle := preload("res://src/oberflaeche/welt/bauwelle.gd")

const NAH := 32.0 ## so weit reicht die fein gebaute Krone, dahinter eine schlichte
const GELAENDER_Z := 11.62
const LICHT := 0.55 ## so hell brennt eine Laterne

var fundamente: Array[MeshInstance3D] = []
var _laternen: Array[OmniLight3D] = []
var _stufe := 1 ## Grafikstufe
# Was beim Hochbau zittert, hüpft und flattert: [MultiMesh, Ruheplätze]
var _pfosten: Array = [] ## Laternen
var _lose: Array = [] ## je Sorte Fässer, Kisten, Säcke, Köcher
var _stangen: Array = []
var _banner: Array = []
var _fahnen: Array = []
var _laternenstoff: ShaderMaterial
var _unterseite: MeshInstance3D ## nur beim Hochbau zu sehen
var _plan := {} ## nur während des Hochbaus
var _blitze := true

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
	# Rohe Unterseite: beim Hochbau schwebt die Krone, und man sieht von unten dagegen
	var u := Netzbau.new()
	u.farbe = Color(0.44, 0.40, 0.39)
	u.viereck(Vector3(-124, -1.4, -0.1), Vector3(-124, -1.4, 12.1), Vector3(124, -1.4, 12.1), Vector3(124, -1.4, -0.1))
	u.farbe = Color(0.36, 0.32, 0.32)
	for i in range(-19, 20): # Querrippen
		u.kasten(Vector3(i * 6.4 - 0.45, -1.75, 0.3), Vector3(i * 6.4 + 0.45, -1.39, 11.7))
		u.viereck(Vector3(i * 6.4 - 0.45, -1.75, 0.3), Vector3(i * 6.4 - 0.45, -1.75, 11.7), Vector3(i * 6.4 + 0.45, -1.75, 11.7), Vector3(i * 6.4 + 0.45, -1.75, 0.3))
	_unterseite = u.fertig(nah, self, false)
	_unterseite.visible = false
	_ausstattung(nah)
	_stoffe()
	for p: Vector3 in Orte.TUERME:
		var f := Netzbau.aufstellen(Modelle.netz("fundament"), nah, self)
		f.position = p
		fundamente.append(f)

func grafik(stufe: int) -> void:
	_stufe = stufe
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
		l.light_energy = LICHT
		l.omni_range = 4.5
		l.distance_fade_enabled = true
		l.distance_fade_begin = 30.0
		add_child(l)
		_laternen.append(l)
	haufen["laterne"] = lat
	_laternenstoff = Netzbau.stoff("nahstoff", {"koernung": 1.0}, " laterne") # eigener Stoff, damit ihr Glas allein flackern kann
	for n: String in haufen:
		var m := Netzbau.menge(Modelle.netz(n), haufen[n], self, _laternenstoff if n == "laterne" else nah)
		if n == "laterne":
			_pfosten = [m.multimesh, haufen[n]]
		elif n != "absperrung":
			_lose.append([m.multimesh, haufen[n]])

func _stoffe() -> void:
	var stangen: Array[Transform3D] = []
	var banner: Array[Transform3D] = []
	for i in range(-5, 5): # lange Banner auf den Wandvorlagen, außen und innen
		var x := i * 12.8 + 6.4
		for s in 2:
			var t := Netzbau.lage(Vector3(x, -2.55, -0.5 if s == 0 else 12.5), PI if s == 0 else 0.0)
			stangen.append(t)
			banner.append(t * Transform3D(Basis(), Vector3(0, -0.02, 0.34)))
	_stangen = [Netzbau.menge(Modelle.netz("bannerstange"), stangen, self, Netzbau.stoff("nahstoff"), false).multimesh, stangen]
	# Fein genug unterteilt, dass sich der Stoff beim Hochbau rund aufrollen kann
	_banner = [Netzbau.menge(Netzbau.bahn(2.2, 7.0, Vector3.RIGHT, Vector3.DOWN, 4, 42), banner, self, Netzbau.stoff("stoffbahn"), true, PackedColorArray(), _ruhig(banner.size())).multimesh, banner]
	var masten: Array[Transform3D] = []
	var fahnen: Array[Transform3D] = []
	for x: float in [-24.0, 24.0, -44.8, 44.8, -70.4, 70.4]:
		masten.append(Netzbau.lage(Vector3(x, 0, 11.35)))
		fahnen.append(Netzbau.lage(Vector3(x, 5.35, 11.35), 0.35))
	Netzbau.menge(Modelle.netz("fahnenmast"), masten, self, Netzbau.stoff("nahstoff"))
	_fahnen = [Netzbau.menge(Netzbau.bahn(1.5, 3.4, Vector3.UP, Vector3.RIGHT, 6, 18), fahnen, self, Netzbau.stoff("stoffbahn", {"art": 1, "masse": Vector2(1.5, 3.4)}, " fahne"), true, PackedColorArray(), _ruhig(fahnen.size())).multimesh, fahnen]

## Zusatzwerte des Stoff-Shaders für n Bahnen, die nur im Wind wehen
static func _ruhig(n: int) -> PackedColorArray:
	var r := PackedColorArray()
	r.resize(n)
	r.fill(Color(0, 0, 0, 0))
	return r

# --- Hochbau (Vertrag siehe hochbau.gd, teile) ---

func bau_setzen(plan: Dictionary, _alt_hoch: float, _grafik: int, blitze: bool) -> void:
	_plan = plan
	_blitze = blitze
	_unterseite.visible = true

func bau_stellen(t: float) -> void:
	if _plan.is_empty():
		return
	_banner_stellen(t)
	_fahnen_stellen(t)
	_laternen_stellen(t)
	if _stufe > 0:
		_lose_stellen(t)

func bau_ende() -> void:
	if _plan.is_empty():
		return
	_plan = {}
	_unterseite.visible = false
	for d: Array in [_pfosten, _stangen, _banner, _fahnen] + _lose:
		for i in d[1].size():
			d[0].set_instance_transform(i, d[1][i])
	for d: Array in [_banner, _fahnen]:
		for i in d[1].size():
			d[0].set_instance_custom_data(i, Color(0, 0, 0, 0))
	for l in _laternen:
		l.light_energy = LICHT
	_laternenstoff.set_shader_parameter("glut", 1.0)

## Beim Ruck schnalzen die langen Banner hoch und die Stangen rücken dicht unter die schwebende Krone. In den Details
## sacken die Stangen als Welle wieder an ihren Platz, die Banner fallen schwer herunter und straffen sich mit einem Schnalzer.
func _banner_stellen(t: float) -> void:
	const HOCH := 0.42 # Dauer des Aufrollens
	const FALL := 0.62 # Dauer des Entrollens
	var m: Dictionary = _plan.marken
	var s: float = _plan.s
	var auf: float = m.schluss + 0.09 # ab hier liegt die Krone
	var frei := smoothstep(2.6, 3.6, Plan.hub(t)) # erst wenn die Stangen über der alten Mauer sind, dürfen sie nach innen
	for i in _banner[1].size():
		var ort: Transform3D = _stangen[1][i]
		var x := ort.origin.x
		var rang := Welle.rang(_plan, x, 6.4, 57.6)
		var ab := 22.25 * s if _plan.gross else (20.25 + 2.0 * rang) * s # jetzt ist es ganz unten und strafft sich
		var los: float = m.ruck + 0.10 * absf(x) / 57.6
		var hoch := Welle.feder((t - m.ruck) / 0.35) - Welle.feder((t - ab + FALL + 0.2) / 0.45)
		var rollen := smoothstep(0.0, 1.0, (t - los) / HOCH)
		rollen -= 0.05 * Welle.huepfer(t - los - HOCH, 0.2, 0.7) # die Rolle schlägt oben an
		if t > ab - FALL:
			rollen = 1.0 - pow(clampf((t - ab + FALL) / FALL, 0.0, 1.0), 1.9)
		var zucken := 0.05 * Welle.grollen(_plan, t) # Auftakt: der Stoff bebt mit der Mauer
		zucken += 0.30 * _stoss(t - los, 0.5) + 0.22 * _stoss(t - ab, 0.6) + 0.25 * _stoss(t - auf, 0.9)
		var schwung := 0.85 * Welle.schwingen(t - ab, 0.62, 1.1) # nach außen und zurück
		schwung += 1.3 * Welle.schwingen(t - m.schluss, 0.9, 1.8) # die Krone fällt, der Stoff bauscht sich
		var ruck := Vector3(0.0, 0.36, -0.40 * frei) * hoch
		ruck.y += 0.05 * Welle.schwingen(t - ab, 0.14, 0.4) + 0.10 * Welle.huepfer(t - auf, 0.16, 0.5) # die Stange federt unter dem Gewicht
		_stangen[0].set_instance_transform(i, ort.translated_local(ruck))
		_banner[0].set_instance_transform(i, (_banner[1][i] as Transform3D).translated_local(ruck))
		_banner[0].set_instance_custom_data(i, Color(rollen, zucken, _lauf(t * 27.0 + x), schwung))

## Kleine Fahnen: zittern im Auftakt, peitschen beim Ruck und beim Schlussstein, wehen danach groß und stolz
func _fahnen_stellen(t: float) -> void:
	var m: Dictionary = _plan.marken
	var stolz: float = smoothstep(m.licht, m.licht + 0.6, t) * (1.0 - smoothstep(m.ende - 0.9, m.ende - 0.05, t))
	for i in _fahnen[1].size():
		var x: float = _fahnen[1][i].origin.x
		var spaet := absf(x) * 0.004 # der Stoß läuft nach außen
		var zucken := 0.13 * Welle.grollen(_plan, t) + 0.42 * _stoss(t - m.ruck - spaet, 1.1) + 0.55 * _stoss(t - m.schluss - spaet, 1.3)
		var nick := -1.1 * Welle.schwingen(t - m.ruck - spaet, 0.8, 1.3) + 1.5 * Welle.schwingen(t - m.schluss - spaet, 0.8, 1.5)
		var takt := t * 31.0
		if stolz > 0.0: # große, ruhige Wellen
			zucken += 0.24 * stolz
			takt = m.licht * 31.0 + (t - m.licht) * 8.0
		_fahnen[0].set_instance_custom_data(i, Color(0.0, zucken, _lauf(takt + x), nick))
		var zittern := 0.010 * Welle.zittern(t, x) * Welle.grollen(_plan, t) + 0.05 * Welle.schwingen(t - m.ruck - spaet, 0.22, 0.9) + 0.06 * Welle.schwingen(t - m.schluss - spaet, 0.22, 0.9)
		var ort: Transform3D = _fahnen[1][i]
		_fahnen[0].set_instance_transform(i, Transform3D(Basis(Vector3.BACK, zittern) * ort.basis, ort.origin))

## Laternen: beben und flackern im Auftakt, verlöschen fast beim Ruck, hüpfen beim Schlussstein und brennen danach heller
func _laternen_stellen(t: float) -> void:
	var m: Dictionary = _plan.marken
	var stark := 1.0 if _blitze else 0.35
	var gr := Welle.grollen(_plan, t)
	var lohn: float = smoothstep(m.licht - 0.4, m.licht + 0.5, t) * (1.0 - smoothstep(m.ende - 0.8, m.ende - 0.05, t))
	var glut := 0.0
	for i in _laternen.size():
		var ort: Transform3D = _pfosten[1][i]
		var spaet := absf(ort.origin.x) * 0.004
		var a: float = t - m.ruck - spaet
		var b: float = t - m.schluss - spaet
		var kipp := Vector2(Welle.zittern(t, i), Welle.zittern(t + 3.0, i + 9.0)) * 0.017 * gr
		kipp += Vector2(0.10 * Welle.schwingen(a, 0.30, 1.1) + 0.11 * Welle.schwingen(b, 0.30, 1.2), 0.05 * Welle.schwingen(a, 0.23, 0.9) + 0.06 * Welle.schwingen(b, 0.23, 0.9))
		var hoch := 0.05 * Welle.huepfer(a, 0.16, 0.5) + 0.20 * Welle.huepfer(b, 0.24, 0.7)
		var lage := Transform3D(Basis.from_euler(Vector3(kipp.y, 0.0, kipp.x)) * ort.basis, ort.origin + Vector3(0.0, hoch, 0.0))
		_pfosten[0].set_instance_transform(i, lage)
		var hell := 1.0 - 0.7 * gr * stark * smoothstep(-0.4, 0.8, Welle.zittern(t * 0.55, i + 4.0))
		for tau: float in [a, b]:
			if tau > 0.0 and tau < 1.6: # duckt sich im Luftzug und lodert dann auf
				hell += stark * (-0.95 * exp(-tau * 9.0) + 0.9 * smoothstep(0.08, 0.3, tau) * exp(-tau * 3.2) * (1.0 - tau / 1.6))
		glut += hell / _laternen.size()
		_laternen[i].light_energy = LICHT * maxf(hell + 1.4 * lohn, 0.0)
	_laternenstoff.set_shader_parameter("glut", maxf(glut + 0.5 * lohn, 0.05))

## Fässer, Kisten, Säcke und Köcher klappern im Auftakt und machen beim Ruck und beim Schlussstein einen Satz
func _lose_stellen(t: float) -> void:
	var m: Dictionary = _plan.marken
	var gr := Welle.grollen(_plan, t)
	var nr := 0
	for d: Array in _lose:
		for i in d[1].size():
			nr += 1
			var ort: Transform3D = d[1][i]
			var spaet := absf(ort.origin.x) * 0.004 + 0.015 * (nr % 3)
			var hoch := 0.018 * gr * absf(Welle.zittern(t, nr))
			hoch += 0.10 * Welle.huepfer(t - m.ruck - spaet, 0.18, 0.55) + 0.24 * Welle.huepfer(t - m.schluss - spaet, 0.27, 0.8)
			hoch *= 1.0 + ort.origin.y * 0.5 # was oben steht, hüpft höher und stößt nicht durch das Untere
			var kipp := 0.012 * gr * Welle.zittern(t + 1.0, nr) + 0.05 * Welle.schwingen(t - m.ruck - spaet, 0.25, 0.6) + 0.08 * Welle.schwingen(t - m.schluss - spaet, 0.33, 0.9)
			d[0].set_instance_transform(i, Transform3D(Basis(Vector3.BACK if nr % 2 else Vector3.RIGHT, kipp) * ort.basis, ort.origin + Vector3(0.0, hoch, 0.0)))

## Kurzer Stoß bei tau = 0, der über dauer ausklingt
static func _stoss(tau: float, dauer: float) -> float:
	return exp(-tau * 3.0 / dauer) * (1.0 - tau / dauer) if tau > 0.0 and tau < dauer else 0.0

## Der Lauf des Peitschens bleibt klein (Zusatzwerte sind mancherorts ungenau), ohne dass die Wellen im Shader springen
static func _lauf(w: float) -> float:
	return fposmod(w, 20.0 * PI)
