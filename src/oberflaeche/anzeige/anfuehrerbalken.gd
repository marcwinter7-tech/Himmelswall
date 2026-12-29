extends VBoxContainer
## Leben des Anführers oben unter der Wellentafel.

const Werte := preload("res://src/daten/werte.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Balken := preload("res://src/oberflaeche/anzeige/balken.gd")
const Brocken := preload("res://src/logik/brocken.gd")

var _sitzung: Node
var _name: Label
var _balken: Balken

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	add_theme_constant_override("separation", -8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = Bauteile.titel("", 36, Color("#ffcf9a"))
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var kopf := Bauteile.reihe(8, [Bauteile.bild("anfuehrer", 60.0), _name])
	kopf.alignment = BoxContainer.ALIGNMENT_CENTER
	_balken = Balken.new(660.0, 36.0)
	_balken.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(kopf)
	add_child(_balken)
	visible = false

func zeigen() -> void:
	var b: Brocken = null
	if _sitzung.phase == "welle":
		for k: Brocken in _sitzung.brocken.values():
			if k.ist_anfuehrer():
				b = k
				break
	visible = b != null
	if b:
		_name.text = Werte.BROCKEN[b.art].name
		_balken.anteil = b.leben / b.leben_max
		_balken.farbe = Thema.gefahr()
