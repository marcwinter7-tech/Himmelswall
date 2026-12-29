extends VBoxContainer
## Oben links: Münzen, die hochzählen, freie Skillpunkte und das nächste Ziel mit Balken.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Balken := preload("res://src/oberflaeche/anzeige/balken.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")

var _sitzung: Node
var _muenze: TextureRect
var _zahl: Label
var _punkte: Label
var _punktereihe: Control
var _ziel: Label
var _ziel_zahl: Label
var _balken: Balken
var _gezeigt := -1.0
var _zuletzt := 0.0
var _huepfer := 0.0

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_muenze = Bauteile.bild("muenze", 62.0)
	_zahl = Bauteile.titel("0", 56, Thema.GOLD)
	_punkte = Bauteile.titel("0", 38, Thema.TUERKIS)
	_punktereihe = Bauteile.reihe(4, [Bauteile.luecke(18), Bauteile.bild("skillpunkt", 42.0), _punkte])
	add_child(Bauteile.reihe(10, [_muenze, _zahl, _punktereihe]))
	_ziel = Bauteile.text("", 24, Thema.CREME, true)
	_ziel_zahl = Bauteile.text("", 22, Thema.MATT)
	_balken = Balken.new(300.0, 18.0, true)
	_balken.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_balken.farbe = Thema.MESSING
	_balken.nachlauf = false
	var ueber := Bauteile.text("Nächstes Ziel", 20, Thema.MATT)
	var oben := Bauteile.reihe(26, [ueber, Bauteile.dehner(), _ziel_zahl])
	var kasten := Bauteile.kasten("Schild", Bauteile.spalte(4, [oben, _ziel, _balken]))
	kasten.custom_minimum_size.x = 350.0
	kasten.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(kasten)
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
	var frei: int = _sitzung.team.punkte_frei()
	_punktereihe.visible = frei > 0
	_punkte.text = str(frei)

func zeigen(delta: float) -> void:
	var soll: float = _sitzung.team.d.muenzen
	if _gezeigt < 0.0:
		_gezeigt = soll
		_zuletzt = soll
	if soll > _zuletzt + 0.5:
		_huepfer = 1.0
	_zuletzt = soll
	if absf(_gezeigt - soll) > 0.01:
		_gezeigt = move_toward(lerpf(_gezeigt, soll, minf(1.0, delta * 7.0)), soll, delta * 4.0)
	_zahl.text = Zahlen.kurz(_gezeigt)
	_huepfer = maxf(0.0, _huepfer - delta * 3.6)
	var m := 1.0 + 0.24 * sin(_huepfer * PI) * _huepfer
	_muenze.pivot_offset = _muenze.size * 0.5
	_muenze.scale = Vector2(m, m)
	_zahl.pivot_offset = Vector2(0.0, _zahl.size.y * 0.5)
	_zahl.scale = Vector2.ONE * (1.0 + (m - 1.0) * 0.45)
