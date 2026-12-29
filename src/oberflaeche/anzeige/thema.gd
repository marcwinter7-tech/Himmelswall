extends RefCounted
## Aussehen der ganzen Oberfläche: Farben, Schriften, Tafeln, Knöpfe. Alles holt sich sein Aussehen hier.
## Die Bilder dazu erzeugen werkzeuge/bilder/tafeln.py, symbole.py und umrisse.py.

const BILDER := "res://assets/bilder/"
const UMRISS := Color("#1a1221")
const CREME := Color("#f9eed8")
const MATT := Color("#cdb594")
const GRAU := Color("#9d8f8e")
const MESSING := Color("#f0bd5a")
const GOLD := Color("#ffd35a")
const TUERKIS := Color("#6fe8d8")
const HOLZ_DUNKEL := Color("#3a2218")
const ORANGE := Color("#ff9a2e")

const BEREICH := {
	"schuetze": Color("#f06a52"), "zerstoerer": Color("#ff9d3c"), "baumeister": Color("#e8c65a"),
	"boegen": Color("#8fce58"), "kugeln": Color("#e59a66"), "boeller": Color("#9a8fe0"), "faenger": Color("#4fc0bd"),
	"elemente": Color("#58aef0"), "risse": Color("#b583f5"), "rufe": Color("#f2cf4e"), "tuerme": Color("#cfc3b2"), "verbindungen": Color("#86eede"),
}

## Bild: [Rand links, oben, rechts, unten, Abstand des Inhalts links/rechts, oben, unten]
const RAND := {
	"tafel": [52, 52, 52, 52, 40, 34, 36], "tafel_rahmen": [52, 52, 52, 52, 0, 0, 0], "feld": [18, 18, 18, 18, 18, 14, 14], "feld_hell": [18, 18, 18, 18, 18, 14, 14],
	"karte": [18, 18, 18, 18, 18, 14, 14], "karte_drueber": [18, 18, 18, 18, 18, 14, 14], "karte_gesperrt": [18, 18, 18, 18, 18, 14, 14], "karte_fertig": [18, 18, 18, 18, 18, 14, 14],
	"eingabe": [18, 18, 18, 18, 18, 8, 8], "eingabe_fokus": [18, 18, 18, 18, 18, 8, 8],
	"knopf": [24, 24, 24, 28, 26, 10, 15], "knopf_drueber": [24, 24, 24, 28, 26, 10, 15], "knopf_gedrueckt": [24, 28, 24, 24, 26, 14, 11], "knopf_gesperrt": [24, 24, 24, 28, 26, 10, 15],
	"haupt": [24, 24, 24, 28, 26, 10, 15], "haupt_drueber": [24, 24, 24, 28, 26, 10, 15], "haupt_gedrueckt": [24, 28, 24, 24, 26, 14, 11],
	"fokus": [28, 28, 28, 28, 0, 0, 0],
	"reiter": [26, 34, 26, 6, 26, 20, 6], "reiter_drueber": [26, 34, 26, 6, 26, 20, 6], "reiter_aktiv": [26, 24, 26, 6, 26, 14, 8],
	"balken": [16, 16, 16, 16, 9, 9, 9], "balken_klein": [10, 9, 10, 9, 3, 3, 3], "fuellung": [9, 0, 9, 0, 0, 0, 0], "fuellung_klein": [7, 0, 7, 0, 0, 0, 0],
	"zettel": [20, 20, 20, 22, 22, 14, 18], "schild": [20, 20, 20, 20, 20, 12, 12], "taste": [14, 12, 14, 16, 12, 5, 11],
}
const GEKACHELT := ["tafel", "schild"]

static var farbenblind := false
static var _bilder := {}
static var _rahmen := {}
static var _thema: Theme
static var schrift: Font ## für Text
static var schrift_fett: Font
static var schrift_titel: Font ## für Überschriften und große Zahlen

# --- Farben mit Bedeutung ---

static func gefahr() -> Color:
	return Color("#ffd23c") if farbenblind else Color("#f0503c")

static func gut() -> Color:
	return Color("#4fa3ff") if farbenblind else Color("#86c94a")

static func schwach() -> Color:
	return Color("#ffffff") if farbenblind else ORANGE

# --- Bilder ---

static func bild(pfad: String) -> Texture2D:
	if not _bilder.has(pfad):
		_bilder[pfad] = load(BILDER + pfad + ".png") if ResourceLoader.exists(BILDER + pfad + ".png") else null
	return _bilder[pfad]

static func symbol(name: String) -> Texture2D:
	return bild("symbole/" + name)

static func hat_symbol(name: String) -> bool:
	return symbol(name) != null

## Schattenriss einer Waffe oder eines Turms, sonst das Zeichen des Bereichs
static func umriss(gruppe: Dictionary) -> Texture2D:
	var b := bild("umrisse/" + str(gruppe.id))
	return b if b else gruppen_symbol(gruppe)

## Farbiges Zeichen einer Waffe, eines Rufs oder Turms
static func gruppen_symbol(gruppe: Dictionary) -> Texture2D:
	var eigen: String = {"jagdbogen": "bogen", "pistole": "pistole", "schuetzenturm": "turm"}.get(gruppe.id, "")
	return symbol(eigen) if eigen != "" else symbol(gruppe.bereich)

static func rahmen(name: String) -> StyleBoxTexture:
	if not _rahmen.has(name):
		_rahmen[name] = _rahmen_bauen(name)
	return _rahmen[name]

static func _rahmen_bauen(name: String) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	var r: Array = RAND[name]
	s.texture = bild("tafeln/" + name)
	s.texture_margin_left = r[0]
	s.texture_margin_top = r[1]
	s.texture_margin_right = r[2]
	s.texture_margin_bottom = r[3]
	s.content_margin_left = r[4]
	s.content_margin_right = r[4]
	s.content_margin_top = r[5]
	s.content_margin_bottom = r[6]
	if name in GEKACHELT:
		s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT # sonst endet die Tafel mit einem halben Brett
		s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	if name == "fokus":
		s.set_expand_margin_all(5.0)
	return s

# --- Das Thema für alle Bedienteile ---

static func thema() -> Theme:
	if _thema:
		return _thema
	schrift = load("res://assets/schrift/FiraSansCondensed-Medium.ttf")
	schrift_fett = load("res://assets/schrift/FiraSansCondensed-Bold.ttf")
	var titel := FontVariation.new()
	titel.base_font = load("res://assets/schrift/Skranji-Bold.ttf")
	titel.fallbacks = [schrift_fett]
	schrift_titel = titel
	var t := Theme.new()
	t.default_font = schrift
	t.default_font_size = 24
	t.set_color("font_color", "Label", CREME)
	t.set_constant("line_spacing", "Label", 1)
	for art: String in ["Button", "Haupt"]:
		var b := "haupt" if art == "Haupt" else "knopf"
		if art == "Haupt":
			t.set_type_variation(art, "Button")
		t.set_stylebox("normal", art, rahmen(b))
		t.set_stylebox("hover", art, rahmen(b + "_drueber"))
		t.set_stylebox("pressed", art, rahmen(b + "_gedrueckt"))
		t.set_stylebox("hover_pressed", art, rahmen(b + "_gedrueckt"))
		t.set_stylebox("disabled", art, rahmen("knopf_gesperrt"))
		t.set_stylebox("focus", art, rahmen("fokus"))
		t.set_font("font", art, schrift_titel)
		t.set_font_size("font_size", art, 26)
		var f := Color("#3a2010") if art == "Haupt" else CREME
		for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(k, art, f)
		t.set_color("font_disabled_color", art, GRAU)
		t.set_color("icon_disabled_color", art, Color(0.55, 0.5, 0.55, 0.8))
		t.set_color("font_outline_color", art, Color("#ffe2a0") if art == "Haupt" else UMRISS)
		t.set_constant("outline_size", art, 0 if art == "Haupt" else 7)
		t.set_constant("h_separation", art, 10)
		t.set_constant("icon_max_width", art, 34)
	for art: Array in [["Tafel", "tafel"], ["Feld", "feld"], ["FeldHell", "feld_hell"], ["Karte", "karte"], ["Zettel", "zettel"], ["Schild", "schild"], ["Taste", "taste"]]:
		t.set_type_variation(art[0], "PanelContainer")
		t.set_stylebox("panel", art[0], rahmen(art[1]))
	t.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())
	t.set_stylebox("normal", "LineEdit", rahmen("eingabe"))
	t.set_stylebox("focus", "LineEdit", rahmen("eingabe_fokus"))
	t.set_stylebox("read_only", "LineEdit", rahmen("eingabe"))
	t.set_color("font_color", "LineEdit", CREME)
	t.set_color("font_uneditable_color", "LineEdit", CREME)
	t.set_color("font_placeholder_color", "LineEdit", Color(MATT, 0.6))
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color("#8a6230"))
	t.set_constant("caret_width", "LineEdit", 3)
	var schiene := rahmen("balken_klein").duplicate() as StyleBoxTexture
	schiene.content_margin_top = 10.0
	schiene.content_margin_bottom = 10.0
	t.set_stylebox("slider", "HSlider", schiene)
	var voll := rahmen("fuellung_klein").duplicate() as StyleBoxTexture
	voll.modulate_color = MESSING
	voll.content_margin_top = 7.0
	voll.content_margin_bottom = 7.0
	t.set_stylebox("grabber_area", "HSlider", voll)
	t.set_stylebox("grabber_area_highlight", "HSlider", voll)
	for k: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(k, "HSlider", bild("tafeln/griff"))
	t.set_stylebox("focus", "HSlider", rahmen("fokus"))
	for k: String in ["checked", "checked_disabled"]:
		t.set_icon(k, "CheckButton", bild("tafeln/schalter_an"))
	for k: String in ["unchecked", "unchecked_disabled"]:
		t.set_icon(k, "CheckButton", bild("tafeln/schalter_aus"))
	for k: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(k, "CheckButton", StyleBoxEmpty.new())
	var schein := rahmen("fokus").duplicate() as StyleBoxTexture
	for seite in [SIDE_LEFT, SIDE_RIGHT]: # der Rahmen soll die Schrift nicht berühren
		schein.set_expand_margin(seite, schein.get_expand_margin(seite) + 10)
	t.set_stylebox("focus", "CheckButton", schein)
	t.set_constant("icon_max_width", "CheckButton", 0)
	t.set_constant("h_separation", "CheckButton", 14)
	var lauf := rahmen("balken_klein")
	var griff := rahmen("fuellung_klein").duplicate() as StyleBoxTexture
	griff.modulate_color = MESSING
	t.set_stylebox("scroll", "VScrollBar", lauf)
	for k: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(k, "VScrollBar", griff)
	_thema = t
	return t
