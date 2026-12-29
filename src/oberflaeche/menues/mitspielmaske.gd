extends "res://src/oberflaeche/menues/fenster.gd"
## Bei Freunden mitspielen: Name, Farbe und die Adresse, die der Gastgeber schickt.

signal beitreten(adresse: String)

const Spielerwahl := preload("res://src/oberflaeche/menues/spielerwahl.gd")

var _einstellungen: RefCounted
var _spieler: Spielerwahl
var _adresse: LineEdit
var _los: Button
var _meldung: Label

func einrichten(einstellungen: RefCounted, klang: Node) -> void:
	_einstellungen = einstellungen
	dunkel = 0.35
	_bauen(klang, "Bei Freunden mitspielen", 860.0)
	_spieler = Spielerwahl.new()
	_spieler.einrichten(einstellungen, klang)
	_adresse = LineEdit.new()
	_adresse.placeholder_text = "Zum Beispiel 203.0.113.7"
	_adresse.custom_minimum_size.y = 56.0
	_adresse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_adresse.text_changed.connect(func(_t: String) -> void: _pruefen())
	_adresse.text_submitted.connect(func(_t: String) -> void: _starten())
	var ein := Bauteile.knopf("Einfügen", klang, false, "kopieren")
	ein.pressed.connect(func() -> void:
		_adresse.text = DisplayServer.clipboard_get().strip_edges().left(80)
		_pruefen())
	var hilfe := Bauteile.absatz("Der Gastgeber findet seine Adresse im Pausenmenü und kopiert sie dort für dich.", 22, Thema.MATT)
	_meldung = Bauteile.absatz("", 23, Thema.GOLD)
	_meldung.visible = false
	var zurueck := Bauteile.knopf("Zurück", klang)
	zurueck.pressed.connect(schliessen)
	_los = Bauteile.knopf("Mitspielen", klang, true)
	_los.custom_minimum_size.x = 240.0
	_los.pressed.connect(_starten)
	inhalt.add_child(Bauteile.kasten("Feld", Bauteile.spalte(10, [Bauteile.titel("Wer bist du?", 28, Thema.MESSING), _spieler, Bauteile.luecke(0, 6),
		Bauteile.titel("Adresse", 28, Thema.MESSING), Bauteile.reihe(12, [_adresse, ein]), hilfe, _meldung])))
	inhalt.add_child(Bauteile.reihe(20, [zurueck, Bauteile.dehner(), _los]))

func _auffrischen() -> void:
	_spieler.lesen()
	_adresse.text = _einstellungen.werte.adresse
	_meldung.visible = false
	_pruefen()

func _erster_fokus() -> Control:
	return _adresse if _adresse.text == "" else _los

func _pruefen() -> void:
	_los.disabled = _adresse.text.strip_edges() == ""

func _starten() -> void:
	var a := _adresse.text.strip_edges()
	if a == "":
		return
	_einstellungen.setzen("adresse", a)
	melden("Verbinde …")
	beitreten.emit(a)

func melden(text: String) -> void:
	_meldung.text = text
	_meldung.visible = text != ""
