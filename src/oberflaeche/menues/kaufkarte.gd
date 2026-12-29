extends PanelContainer
## Große Karte für einen Kauf: Bild, Name, was er bringt (vorher → nachher), Preis und Sperrgrund.

signal will_kaufen(id: String)

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")

var knopf: Button
var zeilengroesse := 24
var _bild: TextureRect
var _name: Label
var _unter: Label
var _text: Label
var _zeilen: VBoxContainer
var _grund: Label
var _wort: Label
var _preis: Label
var _id := ""
var _blitz := 0.0

func einrichten(klang: Node) -> void:
	theme_type_variation = "Karte"
	_bild = Bauteile.bild("amboss", 84.0)
	_name = Bauteile.titel("", 34)
	_unter = Bauteile.text("", 23, Thema.MATT)
	var kopf := Bauteile.spalte(0, [_name, _unter])
	kopf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text = Bauteile.absatz("", 23, Thema.CREME)
	_zeilen = Bauteile.spalte(4)
	knopf = Bauteile.knopf("", null, true)
	Bauteile.vertonen(knopf, klang, "")
	_wort = Bauteile.titel("Kaufen", 26)
	_preis = Bauteile.titel("", 32)
	var auf := Bauteile.reihe(10, [_wort, Bauteile.bild("muenze", 36.0), _preis])
	auf.alignment = BoxContainer.ALIGNMENT_CENTER
	knopf.add_child(auf)
	auf.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	auf.offset_bottom = -5.0
	knopf.pressed.connect(func() -> void: will_kaufen.emit(_id))
	_grund = Bauteile.absatz("", 22, Thema.MATT)
	_grund.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(Bauteile.spalte(12, [Bauteile.reihe(16, [_bild, kopf]), _text, _zeilen, Bauteile.dehner(), _grund, knopf]))

## w: {id, bild (Texture2D), dunkel, name, unter, text, zeilen: [[Name, vorher, nachher, true wenn schlecht]], preis, grund}
## Ohne id gibt es keinen Knopf. grund leer: kaufbar.
func zeigen(w: Dictionary) -> void:
	_id = w.get("id", "")
	_bild.texture = w.bild
	_bild.modulate = Color("#6b5560") if w.get("dunkel", false) else Color.WHITE
	_name.text = w.name
	_unter.text = w.get("unter", "")
	_unter.visible = _unter.text != ""
	_text.text = w.get("text", "")
	_text.visible = _text.text != ""
	Bauteile.leeren(_zeilen)
	for z: Array in w.get("zeilen", []):
		_zeilen.add_child(wertzeile(z[0], z[1], z[2], zeilengroesse, z.size() > 3))
	var grund: String = w.get("grund", "")
	_grund.text = grund
	_grund.visible = grund != ""
	knopf.visible = _id != ""
	knopf_farbe(knopf, grund == "")
	_preis.text = Zahlen.kurz(w.get("preis", 0.0))
	for l: Label in [_wort, _preis]:
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_theme_color_override("font_color", Color("#3a2010") if grund == "" else Thema.GRAU)
		l.add_theme_constant_override("outline_size", 0 if grund == "" else 7)

## Gold, wenn es geht, sonst grau. Grau bleibt anklickbar, dann sagt der Stand, warum es nicht geht.
static func knopf_farbe(b: Button, geht: bool) -> void:
	b.theme_type_variation = "Haupt" if geht else ""
	for k: String in ["normal", "hover"]:
		if geht:
			b.remove_theme_stylebox_override(k)
		else:
			b.add_theme_stylebox_override(k, Thema.rahmen("knopf_gesperrt"))
	b.modulate = Color.WHITE if geht else Color(0.88, 0.84, 0.86)

## "Schaden   12 → 13,2". vorher leer: nur der neue Wert. schlecht: rot, weil es schwerer wird
static func wertzeile(name: String, vorher: String, nachher: String, groesse := 24, schlecht := false) -> HBoxContainer:
	var n := Bauteile.text(name, groesse, Thema.MATT)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var r := Bauteile.reihe(8, [n])
	if vorher != "":
		r.add_child(Bauteile.text(vorher, groesse, Thema.CREME))
		if nachher != "":
			r.add_child(Bauteile.text("→", groesse, Thema.MATT))
	if nachher != "":
		r.add_child(Bauteile.text(nachher, groesse, Thema.gefahr() if schlecht else Thema.gut(), true))
	return r

func blitzen() -> void:
	_blitz = 1.0
	set_process(true)

func _process(delta: float) -> void:
	_blitz = maxf(0.0, _blitz - delta * 2.4)
	self_modulate = Color.WHITE.lerp(Color(2.6, 2.2, 1.4), _blitz * _blitz)
	_bild.pivot_offset = _bild.size * 0.5
	_bild.scale = Vector2.ONE * (1.0 + 0.3 * sin(_blitz * PI) * _blitz)
	if _blitz <= 0.0:
		set_process(false)
