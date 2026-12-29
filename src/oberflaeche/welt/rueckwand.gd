extends Node3D
## Leben an der Dorfseite der Mauer: Hängehäuser, Stege, Treppen, Laternen und der Aufzug. Wird mit jedem Stockwerk mehr.
## Höhen in Metern über dem Mauerfuß.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")

const WAND := 12.05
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
var _teile: Array = [] ## [Knoten, ab Stockwerk]
var _korb: MeshInstance3D
var _zeit := 0.0
var _hoehe := 17.0

func bauen() -> void:
	var haus := Netzbau.stoff("haus", {"kante": -0.35}, " wand")
	var holz := Netzbau.stoff("nahstoff", {"kante": -0.35}, " wand")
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
		_teile.append([Netzbau.menge(Modelle.netz("steg"), orte, self, holz), s[3]])
		_teile.append([Netzbau.menge(Modelle.netz("wandlaterne"), lampen, self, holz, false), s[3]])
	for i in 4:
		var t: Array[Transform3D] = [Transform3D(Basis(), Vector3(TREPPE_X, i * 6.0, WAND))]
		if i == 0:
			t.append(Transform3D(Basis(), Vector3(-40.6, 0.0, WAND)))
		_teile.append([Netzbau.menge(Modelle.netz("treppe"), t, self, holz), maxi(1, i)])
	var g: Array[Transform3D] = []
	for i in 6:
		g.append(Transform3D(Basis(), Vector3(AUFZUG_X, i * 6.0, WAND)))
	Netzbau.menge(Modelle.netz("aufzug_geruest"), g, self, holz)
	_korb = Netzbau.aufstellen(Modelle.netz("aufzug_korb"), holz, self)
	_korb.position = Vector3(AUFZUG_X, 0.3, WAND)

## Die Winde sitzt oben an der Krone und bleibt dort
func winde(krone: Node3D) -> void:
	var w := Netzbau.aufstellen(Modelle.netz("aufzug_winde"), Netzbau.stoff("nahstoff"), krone)
	w.position = Vector3(AUFZUG_X, -0.25, WAND + 0.5)

func stock_zeigen(stock: int, hoehe: float, mit_ploppen := false) -> void:
	_hoehe = hoehe
	var nr := 0
	for h: Array in _haeuser:
		var an: bool = h[1] <= stock
		if an and mit_ploppen and not h[0].visible:
			Netzbau.ploppen(h[0], 2.6 + nr * 0.28)
			nr += 1
		else:
			h[0].visible = an
	for t: Array in _teile:
		t[0].visible = t[1] <= stock

func _process(delta: float) -> void:
	# Der Aufzug fährt gemächlich auf und ab und hält oben und unten kurz an
	_zeit += delta
	var t := pingpong(_zeit / 14.0, 1.0)
	_korb.position.y = lerpf(0.3, _hoehe - 4.6, smoothstep(0.12, 0.88, t))
