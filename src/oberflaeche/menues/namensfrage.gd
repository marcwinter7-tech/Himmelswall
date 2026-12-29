extends "res://src/oberflaeche/menues/fenster.gd"
## Beim allerersten Start: Wie heißt du?

const Spielerwahl := preload("res://src/oberflaeche/menues/spielerwahl.gd")

var _spieler: Spielerwahl
var _los: Button

func einrichten(einstellungen: RefCounted, klang: Node) -> void:
	esc_schliesst = false
	dunkel = 0.35
	_bauen(klang, "Willkommen auf der Mauer!", 780.0)
	_spieler = Spielerwahl.new()
	_spieler.einrichten(einstellungen, klang)
	_spieler.feld.text_changed.connect(func(_t: String) -> void: _pruefen())
	_spieler.feld.text_submitted.connect(func(_t: String) -> void:
		if not _los.disabled:
			schliessen())
	_los = Bauteile.knopf("Los geht's", klang, true)
	_los.custom_minimum_size.x = 260.0
	_los.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_los.pressed.connect(schliessen)
	inhalt.add_child(Bauteile.kasten("Feld", Bauteile.spalte(12, [Bauteile.absatz("Wie heißt du, und welche Farbe hat dein Schal? Beides sehen auch deine Freunde.", 25), _spieler])))
	inhalt.add_child(_los)
	_pruefen()

func _pruefen() -> void:
	_los.disabled = _spieler.feld.text.strip_edges() == ""

func _erster_fokus() -> Control:
	return _spieler.feld
