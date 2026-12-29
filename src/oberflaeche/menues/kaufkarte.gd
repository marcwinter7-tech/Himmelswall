extends PanelContainer
## Große Karte für einen Kauf: Bild, Name, was er bringt (vorher → nachher), Preis und Sperrgrund.

signal will_kaufen(id: String)

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Funken := preload("res://src/oberflaeche/anzeige/funken.gd")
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
var _zeilen_stand := [] ## was gerade in den Zeilen steht und in welchen Farben, damit sie nicht grundlos neu gebaut werden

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
	var zeilen: Array = w.get("zeilen", [])
	var stand := [zeilen, Thema.farbenblind]
	if stand != _zeilen_stand:
		_zeilen_stand = stand
		Bauteile.leeren(_zeilen)
		for z: Array in zeilen:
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

## Gekauft! von: Dort liegt das Geld, von da fliegen Münzen auf die Karte. Mit der ersten Münze kommt der Schlag.
func blitzen(von: Control = null) -> void:
	var funken := Funken.holen(self)
	if von == null or not is_visible_in_tree():
		_einschlag(1.0)
		return
	Bewegung.quetschen(_bild, 0.06)
	funken.fliegen("muenze", 6, Funken.mitte(von), Funken.mitte(_bild), 40.0, 0.3, 0.035, func(nr: int) -> void:
		if nr == 0:
			_einschlag(1.0)
		else:
			Bewegung.huepfen(_bild, 0.07)
	)

func _einschlag(staerke: float) -> void:
	if not is_visible_in_tree():
		return
	_blitz = maxf(_blitz, Bewegung.blitz())
	set_process(true)
	var funken := Funken.holen(self)
	var m := Funken.mitte(_bild)
	Bewegung.huepfen(_bild, 0.32 * staerke)
	Bewegung.kippen(_bild, -7.0)
	Bewegung.quetschen(self, 0.012)
	funken.spruehen("stern", 7, m, 20.0, 420.0, 20.0, 0.6)
	funken.ring(m, 92.0, Thema.GOLD, 0.35, 8.0)
	funken.glanz(get_global_rect(), 0.45, 0.25)
	Bewegung.huepfen(_unter, 0.10)
	# Die neuen Werte nicken der Reihe nach
	for i in mini(_zeilen.get_child_count(), 6):
		var r := _zeilen.get_child(i)
		Bewegung.huepfen(r.get_child(r.get_child_count() - 1), 0.22, 0.05 + 0.05 * i)

## Das geht nicht: Nur der Knopf und der Grund schütteln den Kopf
func ablehnen() -> void:
	Bewegung.schuetteln(knopf, 9.0)
	if _grund.visible:
		Bewegung.huepfen(_grund, 0.08)

func _process(delta: float) -> void:
	_blitz = maxf(0.0, _blitz - delta * 3.0)
	self_modulate = Color.WHITE.lerp(Color(2.2, 1.9, 1.3), _blitz * _blitz)
	if _blitz <= 0.0:
		set_process(false)
