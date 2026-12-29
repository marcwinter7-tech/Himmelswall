extends VBoxContainer
## Unten links: Mauerkraft, darüber die Dorfstimmung, aber nur wenn sie gelitten hat.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Balken := preload("res://src/oberflaeche/anzeige/balken.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")

var _sitzung: Node
var _balken: Balken
var _zahl: Label
var _bild: TextureRect
var _stimmung: Control
var _stimmung_text: Label
var _zeit := 0.0
var _mit_stimmung := true
var _vorher := -1.0

## breit: so lang ist der Balken
func einrichten(sitzung: Node, breit := 380.0, mit_stimmung := true) -> void:
	_sitzung = sitzung
	_mit_stimmung = mit_stimmung
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stimmung_text = Bauteile.text("", 24, Thema.CREME, true)
	Bauteile.umranden(_stimmung_text, 7)
	_stimmung = Bauteile.reihe(8, [Bauteile.luecke(8), Bauteile.bild("dorf", 38.0), _stimmung_text])
	add_child(_stimmung)
	_bild = Bauteile.bild("mauerkraft", 58.0)
	_balken = Balken.new(breit, 42.0)
	_zahl = Bauteile.titel("", 26)
	_zahl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zahl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_balken.add_child(_zahl)
	add_child(Bauteile.reihe(8, [_bild, _balken]))

func zeigen(delta: float) -> void:
	var voll: float = _sitzung.team.mauer_max()
	var da: float = clampf(_sitzung.mauer, 0.0, voll)
	var a := da / voll
	_balken.anteil = a
	_zahl.text = "%s / %s" % [Zahlen.kurz(ceilf(da)), Zahlen.kurz(voll)]
	if _vorher >= 0.0 and a < _vorher - 0.0001:
		Bewegung.quetschen(_bild, 0.09)
	elif _vorher >= 0.0 and _vorher < 0.985 and a >= 0.999: # frisch geflickt
		Bewegung.huepfen(_bild, 0.22)
		Bewegung.huepfen(_zahl, 0.08)
	_vorher = a
	_zeit += delta
	var knapp := a < 0.3
	var puls := 0.5 + 0.5 * sin(_zeit * 9.0)
	var f := Thema.gut().lerp(Thema.MESSING, clampf((0.75 - a) / 0.3, 0.0, 1.0))
	if knapp:
		f = Thema.gefahr().lerp(Color.WHITE, puls * 0.45)
	_balken.farbe = f
	_bild.pivot_offset = _bild.size * 0.5
	_bild.scale = Vector2.ONE * (1.0 + (0.1 * puls if knapp else 0.0))
	var st: float = _sitzung.team.d.stimmung
	_stimmung.visible = _mit_stimmung and st < 0.995
	if _stimmung.visible:
		_stimmung_text.text = "Dorfstimmung %s, Münzen %s" % [Zahlen.prozent(st), Zahlen.prozent(st - 1.0).replace("-", "−")]
