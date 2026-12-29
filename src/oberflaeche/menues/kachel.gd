extends Button
## Eine Waffe oder ein Turm im Regal des Stands: gekauft, zu haben oder nur ein dunkler Umriss.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")

var ware := "" ## Kennung wie "waffe:pistole"
var gruppe := {}
var _bild: TextureRect
var _name: Label
var _unten: Label
var _muenze: TextureRect
var _puls := false
var _zeit := 0.0

func einrichten(id: String, g: Dictionary, klang: Node, groesse: Vector2) -> void:
	ware = id
	gruppe = g
	custom_minimum_size = groesse
	Bauteile.vertonen(self, klang, "")
	_bild = Bauteile.bild_aus(null, groesse.y - 66.0)
	_name = Bauteile.text(g.name, 21, Thema.CREME, true)
	_unten = Bauteile.text("", 20, Thema.MATT)
	_muenze = Bauteile.bild("muenze", 24.0)
	for l: Label in [_name, _unten]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var preis := Bauteile.reihe(4, [_muenze, _unten])
	preis.alignment = BoxContainer.ALIGNMENT_CENTER
	var s := Bauteile.spalte(-1, [_bild, _name, preis])
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## stand: "da", "kaufbar", "teuer", "spaeter"
func stellen(stand: String, text: String) -> void:
	var stil: String = {"da": "karte_fertig", "kaufbar": "karte", "teuer": "karte", "spaeter": "karte_gesperrt"}[stand]
	add_theme_stylebox_override("normal", Thema.rahmen(stil))
	add_theme_stylebox_override("pressed", Thema.rahmen(stil))
	add_theme_stylebox_override("hover", Thema.rahmen("karte_drueber" if stand != "spaeter" else stil))
	var fern := stand == "spaeter"
	_bild.texture = Thema.umriss(gruppe) if fern else Thema.gruppen_symbol(gruppe)
	_bild.modulate = Color("#6a5a68") if fern else Color.WHITE
	_name.add_theme_color_override("font_color", Color("#a8979c") if fern else Thema.CREME)
	_unten.text = text
	_unten.add_theme_color_override("font_color", Color("#a8979c") if fern else (Thema.gut() if stand == "da" else (Thema.GOLD if stand == "kaufbar" else Thema.MATT)))
	_muenze.visible = stand in ["kaufbar", "teuer"]
	_puls = stand == "kaufbar"
	set_process(_puls)
	if not _puls:
		self_modulate = Color.WHITE

func _process(delta: float) -> void:
	_zeit += delta
	self_modulate = Color.WHITE.lerp(Color(1.5, 1.35, 1.05), 0.5 + 0.5 * sin(_zeit * 4.0))
