extends VBoxContainer
## Oben links: Münzen, die hochzählen, freie Skillpunkte und das nächste Ziel mit Balken.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Balken := preload("res://src/oberflaeche/anzeige/balken.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Funken := preload("res://src/oberflaeche/anzeige/funken.gd")
const Muenzzahl := preload("res://src/oberflaeche/anzeige/muenzzahl.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")
const GRUPPE := "geldtafel"
const PUNKTEZIEL := "punkteziel" ## Gruppe: hierhin fliegen gewonnene Skillpunkte

var _sitzung: Node
var _beutel: Muenzzahl
var _punkte: Label
var _punktebild: TextureRect
var _punktereihe: Control
var _kasten: Control
var _ziel: Label
var _ziel_zahl: Label
var _balken: Balken
var _frei := -1
var _bereit := true ## erst nach dem ersten Blick wird gefeiert

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	add_to_group(GRUPPE)
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beutel = Muenzzahl.new(56, false)
	_punkte = Bauteile.titel("0", 38, Thema.TUERKIS)
	_punktebild = Bauteile.bild("skillpunkt", 42.0)
	_punktebild.add_to_group(PUNKTEZIEL)
	_punktereihe = Bauteile.reihe(4, [Bauteile.luecke(18), _punktebild, _punkte])
	var dahinter := Control.new() # ohne Breite, damit "+15" nichts verschiebt
	dahinter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dahinter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dahinter.add_child(_beutel.dazu)
	_beutel.dazu.position = Vector2(10.0, -24.0)
	add_child(Bauteile.reihe(10, [_beutel, _punktereihe, dahinter]))
	_ziel = Bauteile.text("", 24, Thema.CREME, true)
	_ziel_zahl = Bauteile.text("", 22, Thema.MATT)
	_balken = Balken.new(300.0, 18.0, true)
	_balken.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_balken.farbe = Thema.MESSING
	_balken.nachlauf = false
	var ueber := Bauteile.text("Nächstes Ziel", 20, Thema.MATT)
	var oben := Bauteile.reihe(26, [ueber, Bauteile.dehner(), _ziel_zahl])
	_kasten = Bauteile.kasten("Schild", Bauteile.spalte(4, [oben, _ziel, _balken]))
	_kasten.custom_minimum_size.x = 350.0
	_kasten.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_kasten)
	_sitzung.team_geaendert.connect(_ziel_zeigen)
	_ziel_zeigen()

func _ziel_zeigen() -> void:
	var z: Array = _sitzung.team.ziel()
	_ziel.text = z[0]
	_balken.visible = z[2] > 0.0
	_ziel_zahl.visible = z[2] > 0.0
	if z[2] > 0.0:
		_balken.anteil = z[1] / z[2]
		_balken.farbe = Thema.gut() if z[1] >= z[2] else Thema.MESSING
		_ziel_zahl.text = "bereit!" if z[1] >= z[2] else "%s / %s" % [Zahlen.kurz(z[1]), Zahlen.kurz(z[2])]
		_ziel_zahl.add_theme_color_override("font_color", Thema.gut() if z[1] >= z[2] else Thema.MATT)
	var bereit: bool = z[2] > 0.0 and z[1] >= z[2]
	if bereit and not _bereit and is_visible_in_tree():
		Bewegung.huepfen(_kasten, 0.10)
		Bewegung.huepfen(_ziel_zahl, 0.35, 0.05)
		Funken.holen(self).glanz(_kasten.get_global_rect())
	_bereit = bereit
	var frei: int = _sitzung.team.punkte_frei()
	_punktereihe.visible = frei > 0
	_punkte.text = str(frei)
	if _frei >= 0 and frei != _frei:
		punkt_da()
	_frei = frei

## Ein Skillpunkt ist angekommen
func punkt_da() -> void:
	Bewegung.huepfen(_punktebild, 0.45)
	Bewegung.huepfen(_punkte, 0.25)

func zeigen(delta: float) -> void:
	_beutel.zeigen(_sitzung.team.d.muenzen, delta)
