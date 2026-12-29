extends Node3D
## Zahlen, die bei Treffern aufspringen, kurz überschwingen, im Bogen wegfliegen und verblassen.
## Schwachstelle groß und orange, Panzer klein und grau. Der letzte Treffer steht am größten und am längsten.

const Zahlen := preload("res://src/logik/zahlen.gd")
const SCHRIFT := preload("res://assets/schrift/Skranji-Bold.ttf")
const ZAHL := 36
const ART := { ## Farbe, Größe, Schwung nach oben, Dauer
	"treffer": [Color("#fff4dc"), 1.0, 1.0, 0.95], "schwach": [Color("#ff9a2e"), 1.6, 1.35, 1.15], "front": [Color("#aab2c8"), 0.75, 0.45, 0.7],
	"explosion": [Color("#ffd23f"), 1.0, 1.15, 0.95], "turm": [Color("#bfe3a0"), 0.75, 0.8, 0.85],
}
const HELL := Color("#fffdf2")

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
		_liste.append({"schild": l, "alter": 9.0, "wert": 0.0, "ort": Vector3.ZERO, "art": "treffer", "seite": 0.0, "wer": "", "puls": 9.0, "letzter": false, "dauer": 0.95})

func zeigen(id: int, ort: Vector3, wert: float, art: String) -> void:
	var wer := "%d %s" % [id, art]
	var z: Dictionary = _sammeln.get(wer, {})
	if z.is_empty() or z.wer != wer or z.alter > (0.12 if art != "turm" else 0.3):
		z = _liste[_naechste]
		_naechste = (_naechste + 1) % ZAHL
		z.wert = 0.0
		z.alter = 0.0
		z.ort = ort
		z.seite = randf_range(0.35, 1.0) * (1.0 if randf() < 0.5 else -1.0)
		z.letzter = false
		z.dauer = ART[art][3]
		z.art = art
		z.wer = wer
		_sammeln[wer] = z
	z.wert += wert
	z.puls = 0.0
	var l: Label3D = z.schild
	l.text = Zahlen.fein(maxf(z.wert, 0.1)) if z.wert < 10.0 else Zahlen.kurz(roundf(z.wert))
	l.modulate = ART[art][0]
	l.visible = true

## Dieser Treffer hat ihn besiegt: Seine jüngste Zahl springt noch einmal größer auf
func letzter(id: int) -> void:
	var jung: Dictionary = {}
	for z in _liste:
		if z.wer.begins_with("%d " % id) and z.alter < 0.1 and (jung.is_empty() or z.alter < jung.alter):
			jung = z
	if not jung.is_empty():
		jung.letzter = true
		jung.dauer = 1.35

func _process(delta: float) -> void:
	for z in _liste:
		if z.alter >= z.dauer:
			continue
		z.alter += delta
		z.puls += delta
		var l: Label3D = z.schild
		if z.alter >= z.dauer:
			l.visible = false
			_sammeln.erase(z.wer)
			continue
		var w: Array = ART[z.art]
		var a: float = z.alter / z.dauer
		# Springt groß auf, schwingt einmal unter die Endgröße und steht dann
		var p: float = z.puls
		var pop := 1.0 + 0.95 * exp(-p * 13.0) * cos(p * 21.0)
		var gross: float = w[1] * (1.4 if z.letzter else 1.0) * pop * (1.0 - 0.25 * smoothstep(0.6, 1.0, a))
		l.scale = Vector3.ONE * gross
		l.position = z.ort
		# Bogen: schnell hoch, langsamer werden, wieder sinken
		var t: float = z.alter
		l.offset = Vector2(z.seite * 120.0 * (1.0 - exp(-2.6 * t)), 40.0 + w[2] * (430.0 * t - 330.0 * t * t))
		var farbe: Color = HELL.lerp(w[0], smoothstep(0.03, 0.12, p))
		farbe.a = 1.0 - smoothstep(0.7, 1.0, a)
		l.modulate = farbe
		l.outline_modulate.a = farbe.a
