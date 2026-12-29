extends Control
## Titelbild: Schriftzug und Hauptmenü. Dahinter läuft die Welt, deshalb bleibt alles andere durchsichtig.

signal spielen(platz: int, mit_freunden: bool)
signal beitreten(adresse: String)
signal beenden

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Spielstandwahl := preload("res://src/oberflaeche/menues/spielstandwahl.gd")
const Mitspielmaske := preload("res://src/oberflaeche/menues/mitspielmaske.gd")
const Einstellungsmenue := preload("res://src/oberflaeche/menues/einstellungsmenue.gd")
const Namensfrage := preload("res://src/oberflaeche/menues/namensfrage.gd")

var version := "": ## setzt spiel.gd, sonst steht hier die Nummer aus dem Projekt
	set(v):
		version = v
		if _version:
			_version.text = "Version " + v

var _haupt: Control
var _knoepfe: Array[Button] = []
var _version: Label
var _status: Label
var _statuskasten: Control
var _seiten := {}
var _logo: TextureRect
var _zeit := 0.0

func einrichten(einstellungen: RefCounted, klang: Node, speicher: Variant) -> void:
	theme = Thema.thema()
	Bewegung.folgen(einstellungen)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_haupt = Control.new()
	_haupt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_haupt)
	_haupt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_logo = Bauteile.bild_aus(Thema.bild("schriftzug"), 100.0)
	_haupt.add_child(_logo)
	_logo.position = Vector2(70, 44)
	_logo.size = Vector2(1120, 1120.0 * 492.0 / 1536.0)
	_logo.pivot_offset = _logo.size * 0.5
	var spalte := Bauteile.spalte(14)
	spalte.custom_minimum_size.x = 400.0
	for k: Array in [["Spielen", true, func() -> void: seite("spielen")], ["Mitspielen", false, func() -> void: seite("mitspielen")],
			["Einstellungen", false, func() -> void: seite("einstellungen")], ["Beenden", false, func() -> void: beenden.emit()]]:
		var b := Bauteile.knopf(k[0], klang, k[1])
		b.custom_minimum_size.y = 84.0 if k[1] else 72.0
		b.add_theme_font_size_override("font_size", 38 if k[1] else 31)
		b.pressed.connect(k[2])
		_knoepfe.append(b)
		spalte.add_child(b)
	_haupt.add_child(spalte)
	spalte.position = Vector2(130, 0)
	spalte.anchor_top = 1.0
	spalte.anchor_bottom = 1.0
	spalte.offset_top = -500.0
	spalte.offset_bottom = -130.0
	_version = Bauteile.text("", 22, Thema.CREME)
	Bauteile.umranden(_version, 6)
	_haupt.add_child(_version)
	_version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 26)
	_version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version = version if version != "" else str(ProjectSettings.get_setting("application/config/version", ""))
	for s: Array in [["spielen", Spielstandwahl.new()], ["mitspielen", Mitspielmaske.new()], ["einstellungen", Einstellungsmenue.new()], ["name", Namensfrage.new()]]:
		_seiten[s[0]] = s[1]
		add_child(s[1])
		s[1].geschlossen.connect(_zurueck.bind(s[0]))
	_seiten.spielen.einrichten(klang, speicher)
	_seiten.spielen.gewaehlt.connect(func(platz: int, freunde: bool) -> void: spielen.emit(platz, freunde))
	_seiten.mitspielen.einrichten(einstellungen, klang)
	_seiten.mitspielen.beitreten.connect(func(a: String) -> void: beitreten.emit(a))
	_seiten.einstellungen.einrichten(einstellungen, klang)
	_seiten.name.einrichten(einstellungen, klang)
	_status = Bauteile.text("", 25, Thema.HOLZ_DUNKEL, true)
	_statuskasten = Bauteile.kasten("Zettel", _status)
	_statuskasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_statuskasten)
	_statuskasten.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	_statuskasten.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_statuskasten.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_statuskasten.visible = false
	if str(einstellungen.werte.name) == "":
		seite("name")
	else:
		_knoepfe[0].grab_focus(true)

## Öffnet "spielen", "mitspielen", "einstellungen" oder "name"
func seite(name: String) -> void:
	_haupt.visible = false
	_seiten[name].oeffnen()

func _zurueck(name: String) -> void:
	_haupt.visible = true
	for i in _knoepfe.size(): # rutschen nacheinander herein
		Bewegung.rutschen(_knoepfe[i], Vector2(-24.0 - 16.0 * i, 0.0))
	_knoepfe[{"mitspielen": 1, "einstellungen": 2}.get(name, 0)].grab_focus(true)

## Zeile unten: Update, Verbindung, Fehler. Leerer Text räumt sie weg.
func melden(text: String) -> void:
	_status.text = text
	_statuskasten.visible = text != ""
	_statuskasten.reset_size()
	if text != "":
		Bewegung.huepfen(_statuskasten, 0.08)
	if _seiten.mitspielen.offen:
		_seiten.mitspielen.melden("") # die Zeile unten sagt es schon

func _process(delta: float) -> void:
	_zeit += delta
	_logo.position.y = 44.0 + 5.0 * sin(_zeit * 0.9)
