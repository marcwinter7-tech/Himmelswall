extends RefCounted
## Kleine Bausteine für alle Menüs und Anzeigen: Texte, Knöpfe, Symbole, Preise, Tasten.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Eingaben := preload("res://src/eingaben.gd")
const Werte := preload("res://src/daten/werte.gd")
const Skilltree := preload("res://src/daten/skilltree.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")

static func ton(klang: Node, name: String) -> void:
	if klang:
		klang.spiele(name)

static func text(inhalt: String, groesse := 24, farbe := Thema.CREME, fett := false) -> Label:
	var l := Label.new()
	l.text = inhalt
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	if fett:
		l.add_theme_font_override("font", Thema.schrift_fett)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Text, der umbricht. Die Breite gibt der Behälter vor.
static func absatz(inhalt: String, groesse := 24, farbe := Thema.CREME) -> Label:
	var l := text(inhalt, groesse, farbe)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## Überschrift in der kernigen Schrift mit dunklem Umriss
static func titel(inhalt: String, groesse := 40, farbe := Thema.CREME) -> Label:
	var l := text(inhalt, groesse, farbe)
	l.add_theme_font_override("font", Thema.schrift_titel)
	umranden(l, maxi(6, groesse / 4))
	return l

static func umranden(l: Label, breite := 8) -> void:
	l.add_theme_color_override("font_outline_color", Thema.UMRISS)
	l.add_theme_constant_override("outline_size", breite)

static func bild(name: String, groesse := 40.0) -> TextureRect:
	return bild_aus(Thema.symbol(name), groesse)

static func bild_aus(t: Texture2D, groesse := 40.0) -> TextureRect:
	var b := TextureRect.new()
	b.texture = t
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(groesse, groesse)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return b

static func knopf(inhalt: String, klang: Node, haupt := false, symbol := "") -> Button:
	var b := Button.new()
	b.text = inhalt
	if haupt:
		b.theme_type_variation = "Haupt"
	if symbol != "":
		b.icon = Thema.symbol(symbol)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.custom_minimum_size.y = 64.0
	vertonen(b, klang)
	return b

static func vertonen(b: BaseButton, klang: Node, name := "knopf") -> void:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Bewegung.knopf(b)
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			ton(klang, "knopf_drueber"))
	if name != "":
		b.pressed.connect(func() -> void: ton(klang, name))

static func reihe(abstand := 12, inhalt: Array = []) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", abstand)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in inhalt:
		r.add_child(c)
	return r

static func spalte(abstand := 12, inhalt: Array = []) -> VBoxContainer:
	var s := VBoxContainer.new()
	s.add_theme_constant_override("separation", abstand)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in inhalt:
		s.add_child(c)
	return s

## Kasten mit Rahmen aus dem Thema: "Tafel", "Feld", "Karte", "Zettel", "Schild"
static func kasten(art: String, inhalt: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = art
	if inhalt:
		p.add_child(inhalt)
	return p

static func dehner() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func luecke(b: float, h := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(b, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## Dünner Messingstrich
static func strich() -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(Thema.MESSING, 0.35)
	c.custom_minimum_size = Vector2(0, 2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## Taste als kleine Kappe, zum Beispiel "E" oder "Leertaste"
static func taste(name: String, groesse := 24) -> PanelContainer:
	return kappe(Eingaben.taste(name), groesse)

static func kappe(inhalt: String, groesse := 24) -> PanelContainer:
	var l := text(inhalt, groesse, Thema.HOLZ_DUNKEL, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var p := kasten("Taste", l)
	p.custom_minimum_size.x = groesse * 1.75
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

## Satz mit Tasten darin: "Halte {schiessen} zum Spannen" wird zu Text und Tastenkappen in einer Reihe, die umbricht
static func tastensatz(satz: String, groesse := 26, farbe := Thema.CREME) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 7)
	f.add_theme_constant_override("v_separation", 2)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for wort in satz.split(" ", false):
		if wort.begins_with("{"):
			var ende := wort.find("}")
			f.add_child(taste(wort.substr(1, ende - 1), groesse - 2))
			if ende < wort.length() - 1:
				f.add_child(text(wort.substr(ende + 1), groesse, farbe))
		else:
			var l := text(wort, groesse, farbe)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			f.add_child(l)
	return f

## Farbe eines Spielers
static func spielerfarbe(einstellungen: RefCounted, nr: int, sitzung: Node) -> Color:
	var s: Dictionary = sitzung.spieler.get(nr, {})
	var f: Color = einstellungen.FARBEN[int(s.get("farbe", 0)) % einstellungen.FARBEN.size()]
	return f.lightened(0.25)

static func spielername(nr: int, sitzung: Node) -> String:
	if nr == sitzung.ich and sitzung.spieler.size() < 2:
		return "Du"
	return str(sitzung.spieler.get(nr, {}).get("name", "Jemand"))

## Was gekauft wurde, für Meldungen: "Schmiede Stufe 4"
static func kaufname(id: String, team: RefCounted) -> String:
	var was := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"schmiede": return "Schmiede Stufe %d" % int(team.d.schmiede)
		"werkstatt": return "Werkstatt Stufe %d" % int(team.d.werkstatt)
		"stockwerk": return "Stockwerk %d" % (int(team.d.stock) + (1 if team.d.abschnitt_fertig else 0))
		"waffe": return str(Werte.WAFFEN[was].name)
		"turm": return str(Werte.TUERME[was].name)
		"skill": return "„%s“" % Skilltree.skill(was).name
	return id

static func leeren(k: Node) -> void:
	for c in k.get_children():
		k.remove_child(c)
		c.queue_free()
