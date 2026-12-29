extends VBoxContainer
## Oben in der Mitte: Stockwerk, Welle und verbleibende Brocken. In der Pause die Zeit bis zur nächsten Welle.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")

var _sitzung: Node
var _titel: Label
var _brocken: Label
var _brockenreihe: Control
var _pause: Control
var _pause_text: Label
var _uhr: Label
var _laeuten: Control
var _gesamt := -1
var _besiegt := 0

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	add_theme_constant_override("separation", 0)
	alignment = BoxContainer.ALIGNMENT_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titel = Bauteile.titel("", 32)
	_brocken = Bauteile.titel("", 32, Thema.CREME)
	_brockenreihe = Bauteile.reihe(6, [Bauteile.bild("brocken", 40.0), _brocken])
	var oben := Bauteile.reihe(22, [_titel, _brockenreihe])
	oben.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_text = Bauteile.text("Nächste Welle in", 24, Thema.MATT)
	_uhr = Bauteile.titel("20", 34, Thema.GOLD)
	_uhr.custom_minimum_size.x = 48.0
	_uhr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_laeuten = Bauteile.reihe(8, [Bauteile.luecke(8), Bauteile.taste("glocke", 22), Bauteile.text("läuten", 24)])
	_pause = Bauteile.reihe(8, [_pause_text, _uhr, _laeuten])
	_pause.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Control in [_pause_text, _laeuten.get_child(2)]:
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var k := Bauteile.kasten("Schild", Bauteile.spalte(0, [oben, _pause]))
	k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(k)
	_sitzung.ereignis.connect(_ereignis)

func _ereignis(name: String, werte: Array) -> void:
	match name:
		"welle":
			_gesamt = werte[2]
			_besiegt = 0
		"besiegt": _besiegt += 1
		"pause", "durchbruch": _gesamt = -1

static func wellentext(sitzung: Node) -> String:
	var t: RefCounted = sitzung.team
	return "Stockwerk %d  ·  Welle %d von %d" % [int(t.d.kampf_stock), int(t.d.welle) + 1, t.wellen_zahl()]

func zeigen() -> void:
	var p: String = _sitzung.phase
	_titel.text = {"bau": "Stockwerk %d wird gebaut" % int(_sitzung.team.d.stock), "durchbruch": "Durchbruch!"}.get(p, wellentext(_sitzung))
	_brockenreihe.visible = p == "welle"
	if p == "welle":
		_brocken.text = str(maxi(_gesamt - _besiegt, _sitzung.brocken.size()))
	_pause.visible = p == "pause"
	if p == "pause":
		_pause_text.text = "Der Anführer kommt in" if _sitzung.team.ist_anfuehrerwelle() else "Nächste Welle in"
		var s := ceili(_sitzung.rest)
		_uhr.text = str(s)
		_uhr.add_theme_color_override("font_color", Thema.gefahr() if s <= 3 else Thema.GOLD)
		_laeuten.visible = _sitzung.rest > 1.0
