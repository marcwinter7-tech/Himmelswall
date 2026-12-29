extends VBoxContainer
## Oben in der Mitte: Stockwerk, Welle und verbleibende Brocken. In der Ruhe, dass die Welle auf die Glocke wartet,
## nach dem Läuten, wer es war, und der Countdown.

const Werte := preload("res://src/daten/werte.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const ZAHL_HOCH := 104.0

var _sitzung: Node
var _titel: Label
var _warnung: Control
var _brocken: Label
var _brockenreihe: Control
var _unten: Control
var _text: Label
var _uhr: Label ## kleiner Countdown in der Tafel, falls gerade eine Abstimmung oder Siegesfeier den Platz darunter braucht
var _laeuten: Control
var _platz: Control
var _zahl: Label
var _gesamt := -1
var _besiegt := 0

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	add_theme_constant_override("separation", 0)
	alignment = BoxContainer.ALIGNMENT_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titel = Bauteile.titel("", 32)
	_warnung = Bauteile.bild("anfuehrer", 44.0)
	_brocken = Bauteile.titel("", 32, Thema.CREME)
	_brockenreihe = Bauteile.reihe(6, [Bauteile.bild("brocken", 40.0), _brocken])
	var oben := Bauteile.reihe(22, [Bauteile.reihe(10, [_warnung, _titel]), _brockenreihe])
	oben.alignment = BoxContainer.ALIGNMENT_CENTER
	_text = Bauteile.text("", 24, Thema.CREME)
	_uhr = Bauteile.titel("", 34, Thema.GOLD)
	_laeuten = Bauteile.reihe(8, [Bauteile.taste("glocke", 22), Bauteile.text("läutet die Glocke", 24)])
	_unten = Bauteile.reihe(8, [_text, _uhr, _laeuten])
	_unten.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Control in [_text, _laeuten.get_child(1)]:
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var k := Bauteile.kasten("Schild", Bauteile.spalte(0, [oben, _unten]))
	k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(k)
	# Der große Countdown hängt frei unter der Tafel, damit er hüpfen kann, ohne sie zu verschieben
	_zahl = Bauteile.titel("", 92, Thema.GOLD)
	_zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zahl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_platz = Bauteile.luecke(0.0, ZAHL_HOCH)
	_platz.add_child(_zahl)
	_zahl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_platz)
	_sitzung.ereignis.connect(_ereignis)

func _ereignis(name: String, werte: Array) -> void:
	match name:
		"welle":
			_gesamt = werte[2]
			_besiegt = 0
		"besiegt": _besiegt += 1
		"pause", "durchbruch": _gesamt = -1

static func wellentext(sitzung: Node) -> String:
	return "Stockwerk %d  ·  %s" % [int(sitzung.team.d.kampf_stock), welle_von(sitzung)]

static func welle_von(sitzung: Node) -> String:
	return "Welle %d von %d" % [int(sitzung.team.d.welle) + 1, sitzung.team.wellen_zahl()]

static func anfuehrername(sitzung: Node) -> String:
	return Werte.BROCKEN[Werte.ANFUEHRER[int(sitzung.team.d.kampf_stock)]].name

## "Mia hat geläutet", am eigenen Rechner "Du hast geläutet"
static func laeutetext(sitzung: Node) -> String:
	if sitzung.laeuter == sitzung.ich:
		return "Du hast geläutet"
	if sitzung.spieler.has(sitzung.laeuter):
		return "%s hat geläutet" % sitzung.spieler[sitzung.laeuter].name
	return "Die Glocke hat geläutet"

## feiert: Der Platz unter der Tafel gehört gerade der Siegesfeier
func zeigen(feiert := false) -> void:
	var p: String = _sitzung.phase
	var ruhe := p == "pause"
	var vorlauf := p == "vorlauf"
	var anfuehrer: bool = (ruhe or vorlauf) and _sitzung.team.ist_anfuehrerwelle()
	match p:
		"bau": _titel.text = "Stockwerk %d wird gebaut" % int(_sitzung.team.d.stock)
		"durchbruch": _titel.text = "Durchbruch!"
		"pause": _titel.text = "Achtung, Anführer: %s" % anfuehrername(_sitzung) if anfuehrer else "Stockwerk %d" % int(_sitzung.team.d.kampf_stock)
		"vorlauf": _titel.text = "%s kommt!" % anfuehrername(_sitzung) if anfuehrer else "%s kommt" % welle_von(_sitzung)
		_: _titel.text = wellentext(_sitzung)
	_titel.add_theme_color_override("font_color", Thema.gefahr() if anfuehrer else Thema.CREME)
	_warnung.visible = anfuehrer
	_brockenreihe.visible = p == "welle"
	if p == "welle":
		_brocken.text = str(maxi(_gesamt - _besiegt, _sitzung.brocken.size()))
	_unten.visible = ruhe or vorlauf
	_laeuten.visible = ruhe
	if ruhe:
		_text.text = "%s bereit," % welle_von(_sitzung)
	elif vorlauf:
		_text.text = laeutetext(_sitzung)
	_countdown(vorlauf, anfuehrer, _sitzung.abstimmung.is_empty() and not feiert)

func _countdown(an: bool, anfuehrer: bool, platz: bool) -> void:
	_uhr.visible = an and not platz
	_platz.visible = an and platz
	if not an:
		return
	var s := clampi(ceili(_sitzung.rest), 1, int(Werte.VORLAUF))
	var da: float = clampf(s - _sitzung.rest, 0.0, 1.0) # wie lange diese Zahl schon steht
	for l: Label in [_uhr, _zahl]:
		l.text = str(s)
		l.add_theme_color_override("font_color", Thema.gefahr() if anfuehrer else Thema.GOLD)
	# Groß hereinfallen, kurz nachfedern, dann verblassen
	var fall := pow(1.0 - minf(da / 0.22, 1.0), 3.0)
	_zahl.pivot_offset = _zahl.size * 0.5
	_zahl.scale = Vector2.ONE * (1.0 + 0.9 * fall - 0.10 * sin(clampf((da - 0.1) / 0.3, 0.0, 1.0) * PI))
	_zahl.modulate.a = minf(da / 0.08, 1.0) * (1.0 - smoothstep(0.72, 1.0, da) * 0.8)
