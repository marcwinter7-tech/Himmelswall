extends Node3D
## Der Mauerkörper vom Boden bis unter die Krone, in Metern über dem Mauerfuß. Alles über der Krone wird im Shader gekappt,
## deshalb wächst die Mauer beim Hochbauen von selbst unter der Krone hervor. Kennt auch das Loch beim Durchbruch.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")

const HOCH := 36.0
const WEIT := 124.0
const KANTE := -0.35 ## Welthöhe, über der nichts von der Mauer zu sehen sein darf
const GESIMSE := [5.0, 11.0, 17.0, 23.0, 29.0]
const PFEILER := [22.4, 41.6, 60.8, 80.0, 99.2] ## außerhalb der Stelle, an der Brocken ankommen

var _stein: ShaderMaterial
var _teile: ShaderMaterial
var _gesimse := []
var _loch: MeshInstance3D
var _haufen: Array[MeshInstance3D] = []
var _schluss := {} ## Stockwerk: [Schlussstein, Mauerhöhe davor]

func bauen() -> void:
	_stein = Netzbau.stoff("mauerstein", {"kante": KANTE}, " wand")
	_teile = Netzbau.stoff("nahstoff", {"kante": KANTE}, " wand")
	_koerper()
	_gesims()
	_bloecke()
	_efeu()
	_loch = Netzbau.aufstellen(Modelle.netz("loch"), Netzbau.stoff("nahstoff", {}, " loch"), self)
	_loch.visible = false
	for i in 3:
		var h := Netzbau.aufstellen(Modelle.netz(["truemmer_a", "truemmer_a", "truemmer_b"][i]), Netzbau.stoff("nahstoff", {}, " loch"), self)
		h.visible = false
		_haufen.append(h)

func _koerper() -> void:
	var b := Netzbau.new()
	for s: float in [-1.0, 1.0]: # Feldseite, Dorfseite
		var z := 0.0 if s < 0.0 else 12.0
		var a := Vector3(-WEIT, 0, z)
		var e := Vector3(WEIT, 0, z)
		if s < 0.0:
			var t := a
			a = e
			e = t
		var f := Vector3(0, 0, s * 0.5) # Sockel
		b.viereck(e + f + Vector3.DOWN * 2.0, a + f + Vector3.DOWN * 2.0, a + f + Vector3.UP * 2.0, e + f + Vector3.UP * 2.0)
		b.viereck(e + f + Vector3.UP * 2.0, a + f + Vector3.UP * 2.0, a + Vector3.UP * 2.7, e + Vector3.UP * 2.7)
		b.viereck(e + Vector3.UP * 2.7, a + Vector3.UP * 2.7, a + Vector3.UP * HOCH, e + Vector3.UP * HOCH)
	# Flache Wandvorlagen alle 12,8 m
	for i in range(-8, 9):
		var x := i * 12.8 + 6.4
		for s: float in [0.0, 1.0]:
			b.kasten(Vector3(x - 0.9, -1.0, -0.42 if s == 0.0 else 12.0), Vector3(x + 0.9, HOCH, 0.0 if s == 0.0 else 12.42), Vector2.ZERO, false)
	# Durchgehende Gesimsbänder, vor denen in der Mitte die ausgearbeiteten Steine sitzen
	for h: float in GESIMSE:
		b.kasten(Vector3(-WEIT, h - 0.5, -0.30), Vector3(WEIT, h, 12.30))
	b.fertig(_stein, self)
	# Stützpfeiler in zwei Stufen
	var p := Netzbau.new()
	var kappen: Array[Transform3D] = []
	for x: float in PFEILER:
		for s: float in [-1.0, 1.0]:
			for seite: float in [-1.0, 1.0]:
				var w := 0.0 if seite < 0.0 else 12.0
				for stufe: Array in [[0.0, 7.4, 3.4, 3.2], [7.4, 13.6, 2.7, 1.9]]:
					var von := Vector3(s * x - stufe[2] / 2.0, stufe[0] - (1.5 if stufe[0] == 0.0 else 0.0), minf(w, w + seite * stufe[3]))
					p.kasten(von, Vector3(von.x + stufe[2], stufe[1], maxf(w, w + seite * stufe[3])), Vector2(0.12, 0.0))
					kappen.append(Transform3D(Basis.from_scale(Vector3(stufe[2] * 0.97, 1.0, stufe[3] * 0.95)), Vector3(s * x, stufe[1] - 0.1, w + seite * stufe[3] * 0.5)))
	p.fertig(_stein, self)
	Netzbau.menge(Modelle.netz("pfeilerkappe"), kappen, self, _teile)

func _gesims() -> void:
	for h: float in GESIMSE:
		var reihe := []
		for s in 2:
			var orte: Array[Transform3D] = []
			for i in range(-7, 7):
				orte.append(Netzbau.lage(Vector3(i * 6.4 + 3.2, h + 0.02, 0.0 if s == 0 else 12.0), PI if s == 0 else 0.0))
			reihe.append(Netzbau.menge(Modelle.netz("gesims"), orte, self, _teile))
		_gesimse.append(reihe)

## Einzelne Quader ragen heraus, genau im Verband des Mauerstein-Shaders
func _bloecke() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for s in 2:
		var orte: Array[Transform3D] = []
		var farben := PackedColorArray()
		for i in 420:
			var reihe := r.randi_range(3, 34)
			if reihe % 6 == 4: # dort sitzt das Gesims
				continue
			var spalte := r.randi_range(-26, 25)
			var links := _fuge(spalte, reihe) * 2.4
			var rechts := _fuge(spalte + 1, reihe) * 2.4
			var vor := r.randf_range(0.10, 0.26)
			var m := Vector3((links + rechts) / 2.0, reihe + 0.5, -vor / 2.0 + 0.1 if s == 0 else 12.0 + vor / 2.0 - 0.1)
			if fposmod(m.x - 6.4 + 0.9 + 1.2, 12.8) < 4.2: # Wandvorlage
				continue
			orte.append(Transform3D(Basis.from_scale(Vector3(rechts - links - 0.08, 0.93, vor + 0.2)), m))
			var hell := r.randf_range(0.56, 0.72)
			farben.append(Color(hell, hell * r.randf_range(0.93, 0.97), hell * r.randf_range(0.86, 0.96)))
		Netzbau.menge(Modelle.netz("mauerblock"), orte, self, _teile, false, farben)

static func _fuge(spalte: int, reihe: int) -> float:
	return spalte + 0.5 * (reihe % 2) + 0.17 * sin(spalte * 2.3 + reihe * 4.1)

func _efeu() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for art in 2:
		var orte: Array[Transform3D] = []
		for i in 26:
			var vorn := i % 2 == 0
			var x := r.randf_range(19.0, 88.0) * (1.0 if r.randf() < 0.5 else -1.0) if vorn else r.randf_range(-88.0, 88.0)
			orte.append(Transform3D(Basis.from_euler(Vector3(0, PI if vorn else 0.0, 0)).scaled(Vector3(r.randf_range(0.9, 1.5), r.randf_range(0.9, 1.7), 1.2)), Vector3(x, -0.2, -0.45 if vorn else 12.45)))
		Netzbau.menge(Modelle.netz(["efeu_a", "efeu_b"][art]), orte, self, _teile, false)

## Gesimse und Schlusssteine über der Krone ausblenden
func stock_zeigen(hoehe: float) -> void:
	for i in GESIMSE.size():
		for g: Node3D in _gesimse[i]:
			g.visible = GESIMSE[i] < hoehe - 1.0
	for n: int in _schluss:
		_schluss[n][0].visible = _schluss[n][1] + 5.0 < hoehe

## Der Schlussstein eines Stockwerks: sitzt auf der Feldseite in der Mitte, alt_hoch ist die Mauerhöhe vor diesem Stockwerk.
## Sein Ruheplatz ist (0, alt_hoch + Plan.SCHLUSS_HOEHE[0], 0). Beim Hochbau fliegt er dorthin (hochbau.gd).
func schlussstein(stock: int, alt_hoch: float) -> Node3D:
	if not _schluss.has(stock):
		var b := Netzbau.new()
		b.farbe = Color(0.78, 0.74, 0.66)
		b.kasten(Vector3(-2.8, 0.0, -0.8), Vector3(2.8, 4.5, 0.9), Vector2(-0.6, 0.0))
		b.farbe = Color(0.88, 0.70, 0.30) # Messing
		b.kasten(Vector3(-1.3, 1.2, -0.95), Vector3(1.3, 3.6, -0.78), Vector2(0.0, 0.0))
		var m := b.fertig(Netzbau.stoff("nahstoff"), self)
		m.position = Vector3(0.0, alt_hoch + Plan.SCHLUSS_HOEHE[0], 0.0)
		_schluss[stock] = [m, alt_hoch]
	return _schluss[stock][0]

## Welthöhen, über denen die Mauer (stein) und alles, was an ihr hängt (teile), nicht gezeichnet werden. Normal ist beides KANTE.
func kante_setzen(stein: float, teile: float) -> void:
	for m in Netzbau.alle("mauerstein wand"):
		m.set_shader_parameter("kante", stein)
	for n: String in ["nahstoff wand", "haus wand"]:
		for m in Netzbau.alle(n):
			m.set_shader_parameter("kante", teile)

## Loch bei x aufbrechen. Die Öffnung wächst in einem Augenblick auf volle Größe.
func aufbrechen(x: float) -> void:
	_loch.position = Vector3(x, 0, 0)
	_loch.visible = true
	_haufen[0].position = Vector3(x + 1.0, 0, -3.4)
	_haufen[1].position = Vector3(x - 1.0, 0, 16.0)
	_haufen[1].rotation.y = 2.6
	_haufen[2].position = Vector3(x + 5.0, 0, 21.0)
	for h in _haufen:
		h.visible = true
		h.scale = Vector3(0.3, 0.05, 0.3)
		h.create_tween().tween_property(h, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(func(w: float) -> void: _oeffnung(x, w), 0.15, 1.0, 0.25)

func _oeffnung(x: float, w: float) -> void:
	for n: String in ["mauerstein wand", "nahstoff wand"]:
		for m in Netzbau.alle(n):
			m.set_shader_parameter("loch", Vector3(x, global_position.y, w))

func reparieren() -> void:
	if not _loch.visible:
		return
	_oeffnung(0.0, 0.0)
	_loch.visible = false
	for h in _haufen:
		h.visible = false
