extends CenterContainer
## Übersicht auf der Tab-Taste: Statistik je Spieler und fürs Team.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")
const Wellentafel := preload("res://src/oberflaeche/anzeige/wellentafel.gd")

var _sitzung: Node
var _einstellungen: RefCounted
var _kopf: Label
var _gitter: GridContainer
var _team: GridContainer
var _warten := 0.0

func einrichten(sitzung: Node, einstellungen: RefCounted) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_kopf = Bauteile.titel("", 40)
	_kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gitter = GridContainer.new()
	_gitter.columns = 5
	_gitter.add_theme_constant_override("h_separation", 44)
	_gitter.add_theme_constant_override("v_separation", 10)
	_team = GridContainer.new()
	_team.columns = 4
	_team.add_theme_constant_override("h_separation", 30)
	_team.add_theme_constant_override("v_separation", 10)
	var k := Bauteile.kasten("Tafel", Bauteile.spalte(18, [_kopf, Bauteile.kasten("Feld", _gitter), Bauteile.kasten("Feld", _team)]))
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(k)
	visible = false

func zeigen(delta: float, an: bool) -> void:
	if an and not visible:
		_warten = 0.0
	visible = an
	_warten -= delta
	if an and _warten <= 0.0:
		_warten = 0.5
		_fuellen()

static func quote(teil: float, ganz: float) -> String:
	return Zahlen.prozent(teil / ganz) if ganz > 0.0 else "–"

func _fuellen() -> void:
	_kopf.text = Wellentafel.wellentext(_sitzung)
	Bauteile.leeren(_gitter)
	for t: String in ["Spieler", "Besiegt", "Schaden", "Trefferquote", "Schwachstellen"]:
		_zelle(_gitter, t, Thema.MATT, t != "Spieler", false)
	for nr: int in _sitzung.spieler:
		var s: Dictionary = _sitzung.spieler[nr]
		_zelle(_gitter, s.name, Bauteile.spielerfarbe(_einstellungen, nr, _sitzung), false, true)
		_zelle(_gitter, str(s.besiegt), Thema.CREME, true, true)
		_zelle(_gitter, Zahlen.kurz(s.schaden), Thema.CREME, true, true)
		_zelle(_gitter, quote(s.trifft, s.schuesse), Thema.CREME, true, true)
		_zelle(_gitter, quote(s.schwach, s.trifft), Thema.CREME, true, true)
	Bauteile.leeren(_team)
	var st: Dictionary = _sitzung.team.d.statistik
	for z: Array in teamwerte(_sitzung.team):
		_zelle(_team, z[0], Thema.MATT, false, false)
		_zelle(_team, z[1], Thema.CREME, true, true)

## Werte des ganzen Teams, auch für die Schlusstafel: [[Name, Wert], ...]
static func teamwerte(team: RefCounted) -> Array:
	var st: Dictionary = team.d.statistik
	return [["Brocken besiegt", Zahlen.kurz(st.besiegt)], ["Münzen verdient", Zahlen.kurz(st.verdient)],
		["Wellen gehalten", Zahlen.kurz(st.wellen)], ["Durchbrüche", Zahlen.kurz(st.durchbrueche)],
		["Trefferquote", quote(st.treffer, st.schuesse)], ["davon Schwachstellen", quote(st.schwach, st.treffer)],
		["Käufe", Zahlen.kurz(st.kaeufe)], ["Spielzeit", Zahlen.zeit(team.d.spielzeit)]]

func _zelle(g: GridContainer, text: String, farbe: Color, rechts: bool, fett: bool) -> void:
	var l := Bauteile.text(text, 26 if fett else 24, farbe, fett)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if rechts:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	g.add_child(l)
