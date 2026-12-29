extends Node3D
## Leben an der Dorfseite der Mauer: Hängehäuser, Stege, Treppen, Laternen und der Aufzug. Wird mit jedem Stockwerk mehr.
## Höhen in Metern über dem Mauerfuß.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")
const Welle := preload("res://src/oberflaeche/welt/bauwelle.gd")

const WAND := 12.05
const KANTE := -0.35 ## wie in mauerwerk.gd
const AUFZUG_X := -17.0
const TREPPE_X := 15.5
## [Bauart, x, Fußbodenhöhe, ab Stockwerk]
const HAEUSER := [
	["b", -32.6, 6.0, 1], ["a", -24.6, 6.0, 1], ["c", -9.0, 6.0, 1], ["a", 3.6, 6.0, 1], ["b", 27.0, 6.0, 1], ["c", 37.0, 6.0, 1], ["a", -52.0, 6.6, 1], ["c", 52.0, 7.2, 1],
	["a", -28.6, 12.0, 2], ["c", -21.6, 12.0, 2], ["b", -5.0, 12.0, 2], ["a", 5.4, 12.0, 2], ["c", 24.4, 12.0, 2], ["a", 32.6, 12.0, 2], ["b", 48.0, 12.0, 2], ["c", -44.6, 12.0, 2],
	["c", -33.0, 18.0, 3], ["b", -26.0, 18.0, 3], ["a", -9.6, 18.0, 3], ["c", -2.6, 18.0, 3], ["a", 4.6, 18.0, 3], ["b", 27.4, 18.0, 3], ["c", 35.8, 18.0, 3], ["a", -47.0, 18.0, 3], ["a", 45.0, 18.0, 3],
	["a", -30.0, 24.0, 4], ["c", -7.0, 24.0, 4], ["a", 2.0, 24.0, 4], ["a", 28.0, 24.0, 4], ["c", 40.0, 24.0, 4],
]
## Stege: [Höhe, von x, bis x, ab Stockwerk]
const STEGE := [[6.0, -36.0, 40.0, 1], [12.0, -32.0, 36.0, 2], [18.0, -36.0, 40.0, 3], [24.0, -32.0, 32.0, 4]]

var _haeuser: Array = [] ## [Knoten, ab Stockwerk]
var _teile: Array = [] ## [Knoten, ab Stockwerk, Art, Ruheplätze]
var _geruest: MultiMeshInstance3D
var _bau := {} ## nur während des Hochbaus: was sich wann bewegt
var _korb: MeshInstance3D
var _zeit := 0.0
var _hoehe := 17.0

func bauen() -> void:
	var haus := Netzbau.stoff("haus", {"kante": KANTE}, " wand")
	var holz := Netzbau.stoff("nahstoff", {"kante": KANTE}, " wand")
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for h: Array in HAEUSER:
		var ein: Array[Transform3D] = [Transform3D()]
		var k := Node3D.new()
		k.position = Vector3(h[1], h[2], WAND)
		add_child(k)
		Netzbau.menge(Modelle.netz("haengehaus_" + h[0]), ein, k, haus, false, PackedColorArray(), PackedColorArray([Color(r.randf(), r.randf(), r.randf(), r.randf())]))
		Netzbau.schattenkoerper(Modelle.netz("haengehaus_%s_schatten" % h[0]), ein, k)
		_haeuser.append([k, h[3]])
	for s: Array in STEGE:
		var orte: Array[Transform3D] = []
		var lampen: Array[Transform3D] = []
		var x: float = s[1] + 2.0
		while x < s[2]:
			if absf(x - AUFZUG_X) > 2.6 and absf(x - TREPPE_X) > 5.0:
				orte.append(Transform3D(Basis(), Vector3(x, s[0], WAND)))
			if int(x) % 8 == 0:
				lampen.append(Transform3D(Basis(), Vector3(x + 2.0, s[0] + 2.1, WAND)))
			x += 4.0
		_teile.append([Netzbau.menge(Modelle.netz("steg"), orte, self, holz), s[3], "steg", orte])
		_teile.append([Netzbau.menge(Modelle.netz("wandlaterne"), lampen, self, holz, false), s[3], "laterne", lampen])
	for i in 4:
		var t: Array[Transform3D] = [Transform3D(Basis(), Vector3(TREPPE_X, i * 6.0, WAND))]
		if i == 0:
			t.append(Transform3D(Basis(), Vector3(-40.6, 0.0, WAND)))
		_teile.append([Netzbau.menge(Modelle.netz("treppe"), t, self, holz), maxi(1, i), "treppe", t])
	var g: Array[Transform3D] = []
	for i in 6:
		g.append(Transform3D(Basis(), Vector3(AUFZUG_X, i * 6.0, WAND)))
	# Gerüst und Korb haben eigene Stoffe, weil sie beim Hochbau eigene Kanten brauchen
	_geruest = Netzbau.menge(Modelle.netz("aufzug_geruest"), g, self, Netzbau.stoff("nahstoff", {"kante": KANTE}, " wand geruest"))
	_korb = Netzbau.aufstellen(Modelle.netz("aufzug_korb"), Netzbau.stoff("nahstoff", {"kante": KANTE}, " wand korb"), self)
	_korb.position = Vector3(AUFZUG_X, 0.3, WAND)

## Die Winde sitzt oben an der Krone und bleibt dort
func winde(krone: Node3D) -> void:
	var w := Netzbau.aufstellen(Modelle.netz("aufzug_winde"), Netzbau.stoff("nahstoff"), krone)
	w.position = Vector3(AUFZUG_X, -0.25, WAND + 0.5)

## Der dritte Wert zählt nicht mehr (früher: aufploppen), welt.gd nennt ihn noch
func stock_zeigen(stock: int, hoehe: float, _mit_ploppen := false) -> void:
	_hoehe = hoehe
	for h: Array in _haeuser:
		h[0].visible = h[1] <= stock
	for t: Array in _teile:
		t[0].visible = t[1] <= stock

# --- Hochbau: das neue Stockwerk fährt Stück für Stück aus der Mauer (Vertrag siehe hochbau.gd, teile) ---

## Zeiten sind immer der Moment, in dem ein Teil an seinem Platz anschlägt
func bau_setzen(plan: Dictionary, alt_hoch: float, _grafik: int, _blitze: bool) -> void:
	var s: float = plan.s
	stock_zeigen(plan.stock - 1, alt_hoch)
	_bau = {"plan": plan, "alt": alt_hoch, "haeuser": [], "teile": [], "oben": ceili(alt_hoch / 6.0)}
	for h: Array in _haeuser:
		if h[1] == plan.stock:
			var k: Node3D = h[0]
			var schlag := 19.5 + 2.5 * Welle.rang(plan, k.position.x, 2.0, 48.0)
			_bau.haeuser.append([k, k.position, roundf(schlag * 4.0) / 4.0 * s])
	for t: Array in _teile:
		if t[1] != plan.stock:
			continue
		var zeiten := PackedFloat32Array()
		for o: Transform3D in t[3]:
			var rang := Welle.rang(plan, o.origin.x, 0.0, 40.0)
			match t[2]:
				"steg": zeiten.append((18.6 + 2.6 * rang) * s)
				"laterne": zeiten.append((19.4 + 2.6 * rang) * s)
				_: zeiten.append(20.0 * s) # Treppe
		_bau.teile.append([t[0], t[2], t[3], zeiten])

func bau_stellen(t: float) -> void:
	if _bau.is_empty():
		return
	var m: Dictionary = _bau.plan.marken
	for h: Array in _bau.haeuser:
		_haus_stellen(h[0], h[1], t - h[2])
	for e: Array in _bau.teile:
		e[0].visible = t >= m.details
		for i in e[2].size():
			e[0].multimesh.set_instance_transform(i, _teil_lage(e[1], e[2][i], t - e[3][i]))
	# Das Gerüst des Aufzugs schiebt sich wie ein Fernrohr in drei Rucken nach oben, der Korb fährt danach höher
	var auf := 0.0
	for i in 3:
		auf += Welle.feder((t - (18.5 + i) * _bau.plan.s) / 0.6) / 3.0
	var oben: int = _bau.oben
	if oben < _geruest.multimesh.instance_count:
		_geruest.multimesh.set_instance_transform(oben, _geruest_ort(oben - 1.0 + auf))
	if t < m.schluss + 0.09: # danach stellt die Regie die Kanten wie im Spiel
		_geruest.material_override.set_shader_parameter("kante", global_position.y + _bau.alt + lerpf(0.01, Plan.STOCK_HOEHE + KANTE, auf))
		_korb.material_override.set_shader_parameter("kante", KANTE) # das Seil reicht immer bis zur Winde an der Krone
	_hoehe = _bau.alt + Plan.STOCK_HOEHE * smoothstep(m.stille, m.ende, t)

func bau_ende() -> void:
	if _bau.is_empty():
		return
	for h: Array in _bau.haeuser:
		h[0].transform = Transform3D(Basis(), h[1])
	for e: Array in _bau.teile:
		for i in e[2].size():
			e[0].multimesh.set_instance_transform(i, e[2][i])
	if _bau.oben < _geruest.multimesh.instance_count:
		_geruest.multimesh.set_instance_transform(_bau.oben, _geruest_ort(_bau.oben))
	var stock: int = _bau.plan.stock
	var hoch: float = _bau.alt + Plan.STOCK_HOEHE
	_bau = {}
	stock_zeigen(stock, hoch)

static func _geruest_ort(nr: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(AUFZUG_X, nr * 6.0, WAND))

## Häuser fahren wie Schubladen aus der Mauer, schießen etwas zu weit und setzen sich
func _haus_stellen(k: Node3D, platz: Vector3, tau: float) -> void:
	const FAHRT := 0.42
	k.visible = tau > -FAHRT
	if not k.visible:
		return
	var weg := pow(clampf(1.0 + tau / FAHRT, 0.0, 1.0), 1.4)
	var nach := Welle.schwingen(tau, 0.34, 0.75)
	k.position = platz + Vector3(0.0, 0.0, -4.8 * (1.0 - weg) + 0.55 * nach)
	k.scale = Vector3(1.0 - 0.035 * nach, 1.0 + 0.07 * nach, 1.0)

func _teil_lage(art: String, ort: Transform3D, tau: float) -> Transform3D:
	match art:
		"steg": # klappt an der Wand hängend herauf
			var u := clampf(1.0 + tau / 0.34, 0.0, 1.0)
			var winkel := PI * 0.5 * (1.0 - u * u) - 0.26 * Welle.schwingen(tau, 0.3, 0.6)
			if u <= 0.0:
				return ort.scaled_local(Vector3.ONE * 0.001)
			return ort * Transform3D(Basis(Vector3.RIGHT, winkel).scaled_local(Vector3(1.0, 1.0, smoothstep(0.0, 0.3, u))), Vector3(0.0, 0.0, -1.1 * (1.0 - smoothstep(0.0, 0.3, u))))
		"treppe": # faltet sich von unten nach oben auf
			var u := Welle.feder((tau + 0.35) / 1.0)
			return ort.scaled_local(Vector3(1.0, maxf(u, 0.001), clampf(u * 2.0, 0.001, 1.0)))
	return ort.scaled_local(Vector3.ONE * maxf(Welle.feder((tau + 0.1) / 0.6), 0.001))

func _process(delta: float) -> void:
	# Der Aufzug fährt gemächlich auf und ab und hält oben und unten kurz an
	_zeit += delta
	var t := pingpong(_zeit / 14.0, 1.0)
	_korb.position.y = lerpf(0.3, _hoehe - 4.6, smoothstep(0.12, 0.88, t))
