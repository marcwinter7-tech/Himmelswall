extends "res://src/oberflaeche/menues/fenster.gd"
## Menü auf Esc: weiter, Einstellungen, Adresse für Freunde, zurück zum Titelbild.

signal zum_titel

const Einstellungsmenue := preload("res://src/oberflaeche/menues/einstellungsmenue.gd")
const Nachfrage := preload("res://src/oberflaeche/menues/nachfrage.gd")

var _sitzung: Node
var _weiter: Button
var _adressen: VBoxContainer
var _adresskasten: Control
var _adresstext: Label
var _hinweis: Label
var _einstellungsmenue: Einstellungsmenue
var _frage: Nachfrage
var _zuletzt := {}
var _warten := 0.0

func einrichten(sitzung: Node, einstellungen: RefCounted, klang: Node) -> void:
	_sitzung = sitzung
	_bauen(klang, "Kurze Pause", 660.0)
	_weiter = Bauteile.knopf("Weiter", klang, true)
	_weiter.pressed.connect(schliessen)
	var einst := Bauteile.knopf("Einstellungen", klang)
	var titel := Bauteile.knopf("Zum Titelbild", klang)
	_hinweis = Bauteile.absatz("", 22, Thema.CREME)
	_hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Bauteile.umranden(_hinweis, 6)
	_adresstext = Bauteile.absatz("", 22, Thema.MATT)
	_adressen = Bauteile.spalte(8)
	_adresskasten = Bauteile.kasten("Feld", Bauteile.spalte(8, [Bauteile.titel("Freunde einladen", 28, Thema.MESSING), _adresstext, _adressen]))
	for c: Control in [_weiter, einst, _adresskasten, titel, _hinweis]:
		inhalt.add_child(c)
	_einstellungsmenue = Einstellungsmenue.new()
	add_child(_einstellungsmenue)
	_einstellungsmenue.einrichten(einstellungen, klang)
	_einstellungsmenue.geschlossen.connect(func() -> void:
		_mitte.visible = true
		_weiter.grab_focus(true))
	einst.pressed.connect(func() -> void:
		_mitte.visible = false
		_einstellungsmenue.oeffnen())
	_frage = Nachfrage.new()
	add_child(_frage)
	_frage.einrichten(klang)
	titel.pressed.connect(_zum_titel)

func _erster_fokus() -> Control:
	return _weiter

func _zum_titel() -> void:
	var fuer_alle := "Du bist der Gastgeber. Wenn du gehst, endet die Partie für alle. " if _sitzung.spieler.size() > 1 else ""
	if _sitzung.gastgeber and _sitzung.phase == "welle":
		_frage.fragen("Mitten in der Welle gehen?", fuer_alle + "Das zählt als Durchbruch: eine Welle zurück und kurz etwas weniger Einkommen. Alles Gekaufte bleibt.", "Ja, gehen", _gehen)
	elif _sitzung.gastgeber and fuer_alle != "":
		_frage.fragen("Partie beenden?", fuer_alle + "Der Spielstand wird vorher gesichert.", "Ja, beenden", _gehen)
	else:
		_gehen()

func _gehen() -> void:
	offen = false
	hide()
	zum_titel.emit()

func _auffrischen() -> void:
	if _sitzung.gastgeber:
		_hinweis.text = "Das Spiel steht still, der Spielstand wird gesichert." if _sitzung.allein else "Zu mehreren läuft das Spiel weiter!"
		if _sitzung.phase == "welle":
			_hinweis.text = ("Das Spiel steht still." if _sitzung.allein else "Zu mehreren läuft das Spiel weiter!") + " Wer die Welle jetzt verlässt, verliert sie wie bei einem Durchbruch."
	else:
		_hinweis.text = "Das Spiel läuft weiter, die anderen halten die Stellung."
	_adressen_zeigen()

func _process(delta: float) -> void:
	_warten -= delta
	if offen and _warten <= 0.0:
		_warten = 1.0
		_adressen_zeigen() # der Router antwortet oft erst nach ein paar Sekunden

func _adressen_zeigen() -> void:
	var a: Dictionary = _sitzung.adressen() if _sitzung.gastgeber and _sitzung.has_method("adressen") else {}
	_adresskasten.visible = not a.is_empty() and a.get("status", "") != "aus"
	if a == _zuletzt:
		return
	_zuletzt = a.duplicate(true)
	Bauteile.leeren(_adressen)
	_adresstext.text = a.get("text", "")
	if str(a.get("internet", "")) != "":
		_adresse("Übers Internet", str(a.internet))
	for l: Variant in a.get("lokal", []):
		_adresse("Im selben Netz", str(l))

func _adresse(name: String, adresse: String) -> void:
	var n := Bauteile.text(name, 23, Thema.MATT)
	n.custom_minimum_size.x = 150.0
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var feld := LineEdit.new()
	feld.text = adresse
	feld.editable = false
	feld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feld.custom_minimum_size.y = 52.0
	var k := Bauteile.knopf("Kopieren", _klang, false, "kopieren")
	k.add_theme_font_size_override("font_size", 23)
	k.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(adresse)
		k.text = "Kopiert!"
		k.icon = Thema.symbol("haken"))
	_adressen.add_child(Bauteile.reihe(10, [n, feld, k]))
