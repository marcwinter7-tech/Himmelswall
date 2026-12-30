extends CanvasLayer
## Alles, was man beim Schießen sieht. Liest nur aus Sitzung und Spieler. Ist ein Menü offen (spieler.gesperrt),
## tritt sie zurück: Es bleiben Ansagen, Meldungen, Abstimmung und der rote Rand.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Geldtafel := preload("res://src/oberflaeche/anzeige/geldtafel.gd")
const Wellentafel := preload("res://src/oberflaeche/anzeige/wellentafel.gd")
const Mauertafel := preload("res://src/oberflaeche/anzeige/mauertafel.gd")
const Munition := preload("res://src/oberflaeche/anzeige/munition.gd")
const Fadenkreuz := preload("res://src/oberflaeche/anzeige/fadenkreuz.gd")
const Ankuendigung := preload("res://src/oberflaeche/anzeige/ankuendigung.gd")
const Meldungen := preload("res://src/oberflaeche/anzeige/meldungen.gd")
const Abstimmungstafel := preload("res://src/oberflaeche/anzeige/abstimmungstafel.gd")
const Anfuehrerbalken := preload("res://src/oberflaeche/anzeige/anfuehrerbalken.gd")
const Schadensrand := preload("res://src/oberflaeche/anzeige/schadensrand.gd")
const Randpfeile := preload("res://src/oberflaeche/anzeige/randpfeile.gd")
const Teamliste := preload("res://src/oberflaeche/anzeige/teamliste.gd")
const Uebersicht := preload("res://src/oberflaeche/anzeige/uebersicht.gd")
const Hinweisgeber := preload("res://src/oberflaeche/anzeige/hinweisgeber.gd")
const RAND := 34.0
const ABSTIMMUNG_HOCH := 165.0 ## so weit rücken Ansagen und Feier nach unten, solange abgestimmt wird

var bauszene := func() -> bool: return false ## sagt, ob der Hochbau oder seine große Zahl noch läuft. Setzt auf_der_mauer.gd.
var _sitzung: Node
var _einstellungen: RefCounted
var _spieler: Node
var _grund: Control
var _kampf: Control ## nur sichtbar, solange kein Menü offen ist
var _geld: Geldtafel
var _wellen: Wellentafel
var _mauer: Mauertafel
var _munition: Munition
var _kreuz: Fadenkreuz
var _ansage: Ankuendigung
var _meldungen: Meldungen
var _stimmen: Abstimmungstafel
var _anfuehrer: Anfuehrerbalken
var _rand: Schadensrand
var _pfeile: Randpfeile
var _team: Teamliste
var _uebersicht: Uebersicht
var _hinweis: Hinweisgeber
var _benutzen: HBoxContainer
var _benutzen_text: Label
var _benutzen_was := ""

func einrichten(sitzung: Node, einstellungen: RefCounted, klang: Node, spieler: Node) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	_spieler = spieler
	Thema.farbenblind = einstellungen.werte.farbenblind
	Bauteile.Zahlen.wissenschaftlich = einstellungen.werte.wissenschaftlich
	_grund = _flaeche(self)
	_grund.theme = Thema.thema()
	_grund.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_rand = Schadensrand.new()
	_grund.add_child(_rand)
	_kampf = _flaeche(_grund)
	_pfeile = Randpfeile.new()
	_kreuz = Fadenkreuz.new()
	_kampf.add_child(_pfeile)
	_kampf.add_child(_kreuz)
	_geld = Geldtafel.new()
	_legen(_kampf, _geld, 0.0, 0.0, RAND, RAND - 8.0)
	_wellen = Wellentafel.new()
	_anfuehrer = Anfuehrerbalken.new()
	var oben := Bauteile.spalte(4, [_wellen, _anfuehrer])
	_legen(_kampf, oben, 0.5, 0.0, 0.0, RAND - 14.0)
	_team = Teamliste.new()
	_mauer = Mauertafel.new()
	_legen(_kampf, Bauteile.spalte(16, [_team, _mauer]), 0.0, 1.0, RAND, -RAND)
	_munition = Munition.new()
	_legen(_kampf, _munition, 1.0, 1.0, -RAND, -RAND)
	_benutzen_text = Bauteile.text("", 28, Thema.CREME, true)
	Bauteile.umranden(_benutzen_text, 9)
	_benutzen_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_benutzen = Bauteile.reihe(12, [Bauteile.taste("benutzen", 28), _benutzen_text])
	_benutzen.visible = false
	_legen(_kampf, _benutzen, 0.5, 0.62)
	_hinweis = Hinweisgeber.new()
	_legen(_kampf, _hinweis, 0.5, 0.80)
	_meldungen = Meldungen.new()
	_legen(_grund, _meldungen, 1.0, 0.0, -RAND, RAND)
	_ansage = Ankuendigung.new()
	_ansage.anchor_right = 1.0
	_ansage.anchor_top = 0.215
	_ansage.anchor_bottom = 0.215
	_ansage.offset_bottom = Ankuendigung.HOEHE
	_ansage.anchor_left = 0.12
	_ansage.anchor_right = 0.88
	_grund.add_child(_ansage)
	_stimmen = Abstimmungstafel.new()
	_legen(_grund, _stimmen, 0.5, 0.0, 0.0, 200.0)
	_uebersicht = Uebersicht.new()
	_grund.add_child(_uebersicht)
	_geld.einrichten(sitzung)
	_wellen.einrichten(sitzung)
	_anfuehrer.einrichten(sitzung)
	_team.einrichten(sitzung, einstellungen)
	_mauer.einrichten(sitzung)
	_munition.einrichten(sitzung)
	_kreuz.einrichten(sitzung, spieler)
	_pfeile.einrichten(sitzung, einstellungen)
	_rand.einrichten(sitzung, einstellungen)
	_ansage.einrichten(sitzung)
	_meldungen.einrichten(sitzung, einstellungen)
	_stimmen.einrichten(sitzung, klang)
	_uebersicht.einrichten(sitzung, einstellungen)
	_hinweis.einrichten(sitzung, spieler)
	einstellungen.geaendert.connect(_einstellung)
	if spieler and spieler.has_signal("benutzen_moeglich"):
		spieler.benutzen_moeglich.connect(_benutzen_zeigen)

func _einstellung(_name: String) -> void:
	Thema.farbenblind = _einstellungen.werte.farbenblind
	Bauteile.Zahlen.wissenschaftlich = _einstellungen.werte.wissenschaftlich

static func _flaeche(eltern: Node) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eltern.add_child(c)
	return c

## Hängt ein Teil an eine Stelle des Bildschirms. Es wächst immer vom Rand weg.
static func _legen(eltern: Node, c: Control, ax: float, ay: float, dx := 0.0, dy := 0.0) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = dx
	c.offset_right = dx
	c.offset_top = dy
	c.offset_bottom = dy
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH if ax == 0.5 else (Control.GROW_DIRECTION_BEGIN if ax == 1.0 else Control.GROW_DIRECTION_END)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay > 0.5 else Control.GROW_DIRECTION_END
	eltern.add_child(c)

func _benutzen_zeigen(was: String) -> void:
	_benutzen.visible = was != ""
	_benutzen_was = was
	_benutzen_text.text = {"stand": "Stand öffnen", "aufhelfen": "Halten zum Aufhelfen"}.get(was, "")

## Waffe in der Hand. Der Spieler gibt sie als Funktion oder als Eigenschaft her.
func _waffe() -> RefCounted:
	if _spieler == null:
		return null
	return _spieler.waffe() if _spieler.has_method("waffe") else _spieler.get("waffe")

func _process(delta: float) -> void:
	if _sitzung == null:
		return
	var frei: bool = _spieler == null or not _spieler.gesperrt
	var tab := frei and InputMap.has_action("uebersicht") and Input.is_action_pressed("uebersicht")
	var w := _waffe()
	_kampf.visible = frei and not tab
	if _kampf.visible:
		_wellen.zeigen(_ansage.feiert())
		_anfuehrer.zeigen()
		_team.zeigen()
		_mauer.zeigen(delta)
		_munition.zeigen(w)
		_kreuz.zeigen(delta, w)
		_pfeile.zeigen(delta)
		if _benutzen_was == "glocke": # was kommt, kann sich ändern, während man davorsteht
			_benutzen_text.text = "Glocke läuten: %s kommt" % (Wellentafel.anfuehrername(_sitzung) if _sitzung.team.ist_anfuehrerwelle() else Wellentafel.welle_von(_sitzung))
		_benutzen.modulate.a = 0.0 if _sitzung.spieler.get(_sitzung.ich, {}).get("benommen", 0.0) > 0.0 else 1.0
	_geld.zeigen(delta)
	_hinweis.zeigen(0.0 if _sitzung.angehalten else delta, w, frei and not tab)
	_rand.zeigen(delta)
	if not bauszene.call(): # was währenddessen gekauft wird, sagt sie danach an
		_ansage.zeigen(0.0 if _sitzung.angehalten else delta)
	_meldungen.zeigen(delta)
	_meldungen.visible = frei # der Stand sagt selbst, wer was gekauft hat
	_stimmen.zeigen()
	_stimmen.visible = _stimmen.visible and frei # im Stand hängt eine eigene
	_ansage.ausweichen(ABSTIMMUNG_HOCH if _stimmen.visible else 0.0, delta)
	_uebersicht.zeigen(delta, tab)

func _unhandled_input(e: InputEvent) -> void:
	if _stimmen and _stimmen.taste(e):
		get_viewport().set_input_as_handled()
