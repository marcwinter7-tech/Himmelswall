extends VBoxContainer
## Kleine Liste der Mitspieler links, nur wenn man nicht allein ist.

const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")

var _sitzung: Node
var _einstellungen: RefCounted
var _zeilen := {} ## Nummer: [Zeile, Farbpunkt, Name, Benommen-Zeichen]

func einrichten(sitzung: Node, einstellungen: RefCounted) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func zeigen() -> void:
	var da: Dictionary = _sitzung.spieler
	visible = da.size() > 1
	if da.size() != _zeilen.size() or not da.has_all(_zeilen.keys()):
		Bauteile.leeren(self)
		_zeilen.clear()
		for nr: int in da:
			var name := Bauteile.text(da[nr].name, 24, Bauteile.spielerfarbe(_einstellungen, nr, _sitzung), true)
			Bauteile.umranden(name, 7)
			var weg := Bauteile.bild("benommen", 30.0)
			var z := Bauteile.reihe(8, [Bauteile.bild("person", 28.0), name, weg])
			(z.get_child(0) as TextureRect).modulate = Bauteile.spielerfarbe(_einstellungen, nr, _sitzung)
			add_child(z)
			_zeilen[nr] = [z, name, weg]
	for nr: int in _zeilen:
		(_zeilen[nr][2] as Control).visible = da[nr].benommen > 0.0
