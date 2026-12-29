extends Node3D
## Dorfbewohner, die durch die Gassen laufen und beim Durchbruch in die Häuser flüchten.

const Form := preload("res://src/oberflaeche/welt/landform.gd")
const Modelle := preload("res://src/oberflaeche/modelle.gd")
const MENSCH := "res://src/oberflaeche/figuren/mensch.gd"
const ARTEN := ["mensch", "mensch_b", "mensch_c"]

const ZAHL := 16
const KLEIDER := [Color("#c8433a"), Color("#4f7fae"), Color("#e0a93a"), Color("#5f9e4a"), Color("#8c5fae"), Color("#c98a5a")]

var _leute: Array = [] ## {bild, weg, nr, richtung, ort, tempo, pause}
var _haeuser: PackedVector2Array
var _flucht := false

func bauen(haeuser: PackedVector2Array) -> void:
	_haeuser = haeuser
	Modelle.netz("haus_a") # lädt alle Modelle
	if not ResourceLoader.exists(MENSCH) or not Modelle._netze.has(ARTEN[0]):
		set_process(false)
		return
	var figur: GDScript = load(MENSCH)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in ZAHL:
		var m: Node3D = figur.new()
		add_child(m)
		var art: String = ARTEN[i % ARTEN.size()]
		m.bauen(art if Modelle._netze.has(art) else ARTEN[0], KLEIDER[i % KLEIDER.size()])
		m.scale = Vector3.ONE * r.randf_range(0.92, 1.06)
		var w: Array = Form.WEGE[[0, 1, 2, 3, 4, 5][i % 6]][0]
		var n := r.randi_range(0, mini(w.size(), 5) - 2)
		_leute.append({"bild": m, "weg": w, "nr": n, "richtung": 1, "ort": (w[n] as Vector2).lerp(w[n + 1], r.randf()), "neben": r.randf_range(-1.6, 1.6), "tempo": r.randf_range(1.0, 1.6), "pause": 0.0, "ziel": Vector2.ZERO})

func fluechten() -> void:
	_flucht = true
	for l: Dictionary in _leute:
		var nah := 1e9
		for h in _haeuser:
			if h.distance_to(l.ort) < nah:
				nah = h.distance_to(l.ort)
				l.ziel = h

func beruhigen() -> void:
	_flucht = false
	for l: Dictionary in _leute:
		l.bild.visible = true

func _process(delta: float) -> void:
	for l: Dictionary in _leute:
		var m: Node3D = l.bild
		if not m.visible:
			continue
		var tempo: float = l.tempo
		var ziel: Vector2
		if _flucht:
			ziel = l.ziel
			tempo = 4.6
			if ziel.distance_to(l.ort) < 3.2:
				m.visible = false
		else:
			l.pause -= delta
			if l.pause > 0.0:
				_haltung(l, 0.0, delta)
				continue
			var w: Array = l.weg
			ziel = w[l.nr + (1 if l.richtung > 0 else 0)]
			var a: Vector2 = w[l.nr]
			ziel += ((w[l.nr + 1] as Vector2) - a).orthogonal().normalized() * l.neben
			if ziel.distance_to(l.ort) < 0.6:
				var neu: int = l.nr + l.richtung
				if neu < 0 or neu > w.size() - 2 or w[neu].y > 96.0 or w[neu + 1].y > 96.0:
					l.richtung = -l.richtung
				else:
					l.nr = neu
				if randf() < 0.35:
					l.pause = randf_range(1.0, 5.0)
				continue
		var d: Vector2 = (ziel - l.ort).normalized()
		l.ort += d * tempo * delta
		m.position = Vector3(l.ort.x, Form.hoehe(l.ort.x, l.ort.y), l.ort.y)
		m.rotation.y = lerp_angle(m.rotation.y, atan2(d.x, d.y), minf(1.0, delta * 6.0))
		_haltung(l, tempo, delta)

func _haltung(l: Dictionary, tempo: float, delta: float) -> void:
	l.bild.lauf = Vector2(0.0, tempo)
	l.bild.stellen(delta)
