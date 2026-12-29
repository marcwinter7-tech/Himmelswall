extends PanelContainer
## Abstimmung über das nächste Stockwerk: wer gefragt hat, Stimmen, Restzeit, J oder N.
## Hängt beim Schießen in der Anzeige und zusätzlich im Stand.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Balken := preload("res://src/oberflaeche/anzeige/balken.gd")

var _sitzung: Node
var _frage: Label
var _stimmen: Label
var _knoepfe: HBoxContainer
var _ja: Button
var _nein: Button
var _balken: Balken
var _dauer := 30.0
var _ja_zahl := -1

## flach: alles in einer Zeile, damit es im Stand über die Reiter passt
func einrichten(sitzung: Node, klang: Node, flach := false) -> void:
	_sitzung = sitzung
	theme_type_variation = "Zettel"
	_dauer = sitzung.Werte.ABSTIMMUNG
	_frage = Bauteile.text("", 26, Thema.HOLZ_DUNKEL, true)
	_frage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stimmen = Bauteile.text("", 24, Thema.HOLZ_DUNKEL)
	_stimmen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ja = Bauteile.knopf("", klang, true)
	_nein = Bauteile.knopf("", klang)
	for b: Button in [_ja, _nein]:
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 48.0 if flach else 56.0
	_ja.pressed.connect(func() -> void: _sitzung.stimme(true))
	_nein.pressed.connect(func() -> void: _sitzung.stimme(false))
	_knoepfe = Bauteile.reihe(14, [_ja, _nein, _stimmen])
	_knoepfe.alignment = BoxContainer.ALIGNMENT_CENTER
	_balken = Balken.new(150.0 if flach else 420.0, 16.0, true)
	_balken.nachlauf = false
	if flach:
		for c: Control in [_frage, _balken]:
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_knoepfe.add_child(c)
		_knoepfe.move_child(_frage, 0)
		add_child(_knoepfe)
		visible = false
		return
	_balken.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(Bauteile.spalte(8, [_frage, _knoepfe, _balken]))
	visible = false

func zeigen() -> void:
	var a: Dictionary = _sitzung.abstimmung
	visible = not a.is_empty()
	if not visible:
		_ja_zahl = -1
		return
	if _ja_zahl < 0:
		Bewegung.auftauchen(self, 0.7)
	elif a.ja.size() > _ja_zahl: # noch eine Stimme dafür
		Bewegung.huepfen(_stimmen, 0.3)
	_ja_zahl = a.ja.size()
	var ich: int = _sitzung.ich
	var fuer: bool = ich in a.ja
	var name := "Du willst" if a.von == ich else "%s will" % Bauteile.spielername(a.von, _sitzung)
	_frage.text = "%s Stockwerk %d bauen" % [name, int(_sitzung.team.d.stock) + 1]
	_ja.visible = not fuer
	_ja.text = "Ja  (%s)" % Bauteile.Eingaben.taste("ja")
	_nein.visible = not fuer or a.von == ich
	_nein.text = "%s  (%s)" % ["Abbrechen" if a.von == ich else "Nein", Bauteile.Eingaben.taste("nein")]
	var noetig: int = _sitzung.spieler.size() / 2 + 1
	var beschlossen: bool = a.ja.size() >= noetig # steht nur noch da, wenn gerade gekämpft wird
	_stimmen.text = "Beschlossen, gebaut wird nach der Welle" if beschlossen else "%d von %d Stimmen" % [a.ja.size(), noetig]
	_balken.visible = not beschlossen
	_balken.anteil = a.rest / _dauer

## J und N gelten überall, auch im Stand
func taste(e: InputEvent) -> bool:
	if not visible or _sitzung.abstimmung.is_empty():
		return false
	for s: String in ["ja", "nein"]:
		if e.is_action_pressed(s):
			_sitzung.stimme(s == "ja")
			if s == "nein" and _sitzung.abstimmung.get("von", 0) != _sitzung.ich:
				_nein.visible = false
			return true
	return false
