extends "res://src/oberflaeche/menues/fenster.gd"
## Tafel am Ende dieses Abschnitts: Fortsetzung folgt, dazu die Statistik des Teams.

signal zum_titel

const Uebersicht := preload("res://src/oberflaeche/anzeige/uebersicht.gd")

var _sitzung: Node
var _weiter: Button
var _satz: Label
var _werte: GridContainer

func einrichten(sitzung: Node, _einstellungen: RefCounted, klang: Node) -> void:
	_sitzung = sitzung
	dunkel = 0.3
	_bauen(klang, "Fortsetzung folgt", 980.0)
	_satz = Bauteile.absatz("", 26)
	_satz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_werte = GridContainer.new()
	_werte.columns = 4
	_werte.add_theme_constant_override("h_separation", 34)
	_werte.add_theme_constant_override("v_separation", 10)
	_weiter = Bauteile.knopf("", klang, true)
	_weiter.pressed.connect(schliessen)
	var titel := Bauteile.knopf("Zum Titelbild", klang)
	titel.pressed.connect(func() -> void:
		offen = false
		hide()
		zum_titel.emit())
	var knoepfe := Bauteile.reihe(20, [_weiter, titel])
	knoepfe.alignment = BoxContainer.ALIGNMENT_CENTER
	for c: Control in [Bauteile.kasten("Feld", Bauteile.spalte(16, [_satz, Bauteile.strich(), _werte])), knoepfe]:
		inhalt.add_child(c)

func _erster_fokus() -> Control:
	return _weiter

func _auffrischen() -> void:
	var t: RefCounted = _sitzung.team
	_satz.text = "Stockwerk %d ist bezahlt, und am Horizont wiegen sich die ersten Baumkronen. Was da oben auf euch wartet, kommt mit dem nächsten Update." % (int(t.d.stock) + 1)
	_weiter.text = "Weiter auf Stockwerk %d" % int(t.d.stock)
	Bauteile.leeren(_werte)
	for z: Array in Uebersicht.teamwerte(t):
		var n := Bauteile.text(z[0], 25, Thema.MATT)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var w := Bauteile.text(z[1], 26, Thema.GOLD, true)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_werte.add_child(n)
		_werte.add_child(w)
