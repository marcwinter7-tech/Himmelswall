extends "res://src/oberflaeche/menues/fenster.gd"
## Kleine Nachfrage vor Dingen, die sich nicht zurücknehmen lassen: Spielstand löschen, Skilltree leeren.

var _frage: Label
var _text: Label
var _ja: Button
var _nein: Button
var _dann := Callable()

func einrichten(klang: Node) -> void:
	_bauen(klang, "", 680.0)
	_frage = Bauteile.titel("", 40)
	_frage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text = Bauteile.absatz("", 26)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ja = Bauteile.knopf("", klang, true)
	_nein = Bauteile.knopf("Lieber nicht", klang)
	for b: Button in [_ja, _nein]:
		b.custom_minimum_size.x = 230.0
	_ja.pressed.connect(func() -> void:
		schliessen()
		_dann.call())
	_nein.pressed.connect(schliessen)
	var r := Bauteile.reihe(20, [_ja, _nein])
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for c: Control in [_frage, Bauteile.kasten("Feld", _text), r]:
		inhalt.add_child(c)

func fragen(frage: String, text: String, ja: String, dann: Callable) -> void:
	_frage.text = frage
	_text.text = text
	_ja.text = ja
	_dann = dann
	oeffnen()

func _erster_fokus() -> Control:
	return _nein
