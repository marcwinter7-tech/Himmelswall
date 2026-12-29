extends Node3D
## Zahlen, die bei Treffern aufspringen. Schwachstelle groß und orange, Panzer klein und grau.

const Zahlen := preload("res://src/logik/zahlen.gd")
const SCHRIFT := preload("res://assets/schrift/Skranji-Bold.ttf")
const ZAHL := 36
const ART := { ## Farbe, Größe
	"treffer": [Color("#fff4dc"), 1.0], "schwach": [Color("#ff9a2e"), 1.55], "front": [Color("#aab2c8"), 0.8],
	"explosion": [Color("#ffd23f"), 1.0], "turm": [Color("#bfe3a0"), 0.75],
}

var _liste: Array[Dictionary] = []
var _naechste := 0
var _sammeln := {} ## Brocken und Art: laufende Zahl, damit Dauerfeuer nicht das Bild füllt

func _init() -> void:
	for i in ZAHL:
		var l := Label3D.new()
		l.font = SCHRIFT
		l.font_size = 64
		l.outline_size = 20
		l.outline_modulate = Color("#1a1221")
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.no_depth_test = true
		l.render_priority = 10
		l.outline_render_priority = 9
		l.pixel_size = 0.0007
		l.visible = false
		add_child(l)
		_liste.append({"schild": l, "alter": 9.0, "wert": 0.0, "ort": Vector3.ZERO, "art": "treffer", "seite": 0.0, "wer": ""})

func zeigen(id: int, ort: Vector3, wert: float, art: String) -> void:
	var wer := "%d %s" % [id, art]
	var z: Dictionary = _sammeln.get(wer, {})
	if z.is_empty() or z.wer != wer or z.alter > (0.12 if art != "turm" else 0.3):
		z = _liste[_naechste]
		_naechste = (_naechste + 1) % ZAHL
		z.wert = 0.0
		z.alter = 0.0
		z.ort = ort
		z.seite = randf_range(-0.6, 0.6)
		z.art = art
		z.wer = wer
		_sammeln[wer] = z
	z.wert += wert
	var l: Label3D = z.schild
	l.text = Zahlen.fein(maxf(z.wert, 0.1)) if z.wert < 10.0 else Zahlen.kurz(roundf(z.wert))
	l.modulate = ART[art][0]
	l.visible = true

func _process(delta: float) -> void:
	for z in _liste:
		if z.alter >= 0.95:
			continue
		z.alter += delta
		var l: Label3D = z.schild
		if z.alter >= 0.95:
			l.visible = false
			_sammeln.erase(z.wer)
			continue
		var a: float = z.alter / 0.95
		var pop := 1.0 + 0.7 * maxf(0.0, 1.0 - z.alter / 0.13)
		l.scale = Vector3.ONE * float(ART[z.art][1]) * pop
		l.position = z.ort
		l.offset = Vector2(z.seite * 130.0 * a, 40.0 + 150.0 * (1.0 - (1.0 - a) * (1.0 - a)))
		l.modulate.a = 1.0 - smoothstep(0.65, 1.0, a)
		l.outline_modulate.a = l.modulate.a
