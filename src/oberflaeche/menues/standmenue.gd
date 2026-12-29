extends "res://src/oberflaeche/menues/fenster.gd"
## Der Stand auf der Mauer mit vier Fächern: Waffen, Türme, Mauer, Skilltree. Das Spiel läuft dahinter weiter,
## deshalb stehen Münzen, Punkte, Welle und Mauerkraft oben dabei.

const Waren := preload("res://src/oberflaeche/menues/stand_waren.gd")
const Mauer := preload("res://src/oberflaeche/menues/stand_mauer.gd")
const Karte := preload("res://src/oberflaeche/menues/sternenkarte.gd")
const Nachfrage := preload("res://src/oberflaeche/menues/nachfrage.gd")
const Mauertafel := preload("res://src/oberflaeche/anzeige/mauertafel.gd")
const Muenzzahl := preload("res://src/oberflaeche/anzeige/muenzzahl.gd")
const Kaufmoment := preload("res://src/oberflaeche/menues/kaufmoment.gd")
const Kaufkarte := preload("res://src/oberflaeche/menues/kaufkarte.gd")
const Kachel := preload("res://src/oberflaeche/menues/kachel.gd")
const Abstimmungstafel := preload("res://src/oberflaeche/anzeige/abstimmungstafel.gd")
const Wellentafel := preload("res://src/oberflaeche/anzeige/wellentafel.gd")
const Werte := preload("res://src/daten/werte.gd")
const FAECHER := [["Waffen", "bogen"], ["Türme", "turm"], ["Mauer", "mauer"], ["Skilltree", "skillpunkt"]]
const GROESSE := Vector2(1740, 904)

var karte: Karte
var _sitzung: Node
var _waffen: Waren
var _tuerme: Waren
var _mauer: Mauer
var _seiten := []
var _reiter: Array[Button] = []
var _punkte: Array[Control] = []
var _jetzt := 0
var _geld: Muenzzahl
var _skillpunkte: Label
var _welle: Label
var _mauertafel: Mauertafel
var _antwort: Label
var _antwort_kasten: Control
var _antwort_zeit := 0.0
var _stimmen: Abstimmungstafel
var _frage: Nachfrage
var _moment := Kaufmoment.new()
var _frei := -1
var _warten := 0.0
var _anfuehrer := {} ## Kennung: Art der Anführer, die auf dem Feld waren
var _gefragt := "" ## was zuletzt gekauft werden sollte

func einrichten(sitzung: Node, einstellungen: RefCounted, klang: Node) -> void:
	_sitzung = sitzung
	Bewegung.folgen(einstellungen)
	dunkel = 0.34
	_bauen(klang)
	_mitte.remove_child(tafel)
	inhalt.queue_free()
	tafel.custom_minimum_size = GROESSE
	var mitte := Bauteile.spalte(-9, [_kopf(), tafel])
	_mitte.add_child(mitte)
	var stapel := Control.new()
	stapel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stapel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tafel.add_child(stapel)
	_waffen = Waren.new()
	_waffen.einrichten(sitzung, klang, false)
	_tuerme = Waren.new()
	_tuerme.einrichten(sitzung, klang, true)
	_mauer = Mauer.new()
	_mauer.einrichten(sitzung, klang)
	karte = Karte.new()
	karte.einrichten(sitzung, klang)
	karte.will_neu_verteilen.connect(_neu_verteilen_fragen)
	_seiten = [_waffen, _tuerme, _mauer, karte]
	for s: Control in _seiten:
		s.will_kaufen.connect(_kaufen)
		stapel.add_child(s)
		s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		s.visible = false
	# Die Karte füllt die ganze Tafel, der Messingrahmen liegt darüber
	var rand := Thema.rahmen("tafel")
	karte.offset_left = 13.0 - rand.content_margin_left
	karte.offset_right = rand.content_margin_right - 13.0
	karte.offset_top = 13.0 - rand.content_margin_top
	karte.offset_bottom = rand.content_margin_bottom - 13.0
	add_child(_moment)
	_moment.einrichten()
	_antwort = Bauteile.text("", 28, Thema.CREME, true)
	_antwort_kasten = Bauteile.kasten("Zettel", _antwort)
	_antwort.add_theme_color_override("font_color", Thema.HOLZ_DUNKEL)
	_antwort_kasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schweben(_antwort_kasten, 1.0, -34.0)
	_antwort_kasten.visible = false
	_stimmen = Abstimmungstafel.new()
	_schweben(_stimmen, 0.0, 2.0)
	_stimmen.einrichten(sitzung, klang, true)
	_frage = Nachfrage.new()
	add_child(_frage)
	_frage.einrichten(klang)
	for b: RefCounted in sitzung.brocken.values(): # wer mitten im Kampf dazukommt
		if b.ist_anfuehrer():
			_anfuehrer[b.id] = b.art
	sitzung.ereignis.connect(_ereignis)
	sitzung.team_geaendert.connect(func() -> void:
		if offen:
			_auffrischen())
	reiter(0)

## Hängt etwas mittig über alles, oben (0) oder unten (1)
func _schweben(c: Control, ay: float, dy: float) -> void:
	add_child(c)
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_top = dy
	c.offset_bottom = dy
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay > 0.5 else Control.GROW_DIRECTION_END

func _kopf() -> Control:
	var r := Bauteile.reihe(4)
	r.add_child(Bauteile.luecke(34))
	for i in FAECHER.size():
		var b := Bauteile.knopf(FAECHER[i][0], _klang, false, FAECHER[i][1])
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		b.pressed.connect(reiter.bind(i))
		var punkt := Bauteile.bild("pfeil_hoch", 34.0)
		b.add_child(punkt)
		punkt.anchor_left = 1.0
		punkt.anchor_right = 1.0
		punkt.offset_left = -30.0
		punkt.offset_right = 6.0
		punkt.offset_top = -8.0
		punkt.offset_bottom = 28.0
		_punkte.append(punkt)
		_reiter.append(b)
		r.add_child(b)
	r.add_child(Bauteile.dehner())
	_geld = Muenzzahl.new(36, true)
	_skillpunkte = Bauteile.titel("0", 36, Thema.TUERKIS)
	_welle = Bauteile.text("", 24, Thema.CREME, true)
	Bauteile.umranden(_welle, 7)
	_mauertafel = Mauertafel.new()
	_mauertafel.einrichten(_sitzung, 210.0, false)
	for c: Control in [_geld, _skillpunkte, _welle, _mauertafel]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var zu := Bauteile.knopf("Zu", _klang)
	zu.pressed.connect(schliessen)
	zu.custom_minimum_size = Vector2(92, 58)
	var werte := Bauteile.reihe(8, [_welle, Bauteile.luecke(8), _mauertafel, Bauteile.luecke(8), _geld, Bauteile.luecke(6), Bauteile.bild("skillpunkt", 40.0), _skillpunkte, Bauteile.luecke(10), zu])
	werte.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(werte)
	r.add_child(Bauteile.luecke(12))
	r.custom_minimum_size.y = 84.0
	return r

func reiter(i: int) -> void:
	var vorher := _jetzt
	_jetzt = clampi(i, 0, FAECHER.size() - 1)
	if offen and _jetzt != vorher: # der Reiter steigt hoch, sein Fach rutscht von der Seite nach
		Bewegung.rutschen(_reiter[_jetzt], Vector2(0.0, 9.0))
		if _seiten[_jetzt] != karte:
			Bewegung.rutschen(_seiten[_jetzt], Vector2(26.0 * signf(_jetzt - vorher), 0.0))
	for k in _reiter.size():
		var an := k == _jetzt
		_seiten[k].visible = an
		for stil: String in ["normal", "hover", "pressed", "hover_pressed"]:
			_reiter[k].add_theme_stylebox_override(stil, Thema.rahmen("reiter_aktiv" if an else ("reiter_drueber" if stil != "normal" else "reiter")))
		_reiter[k].custom_minimum_size.y = 80.0 if an else 72.0
		_reiter[k].add_theme_color_override("font_color", Thema.CREME if an else Thema.MATT)
	if offen:
		_auffrischen()
		if _seiten[_jetzt] == karte:
			_karte_auf()

func _karte_auf() -> void:
	await get_tree().process_frame # erst dann steht die Größe fest
	if not offen or _seiten[_jetzt] != karte:
		return
	karte.oeffnen()
	karte.fokus()

func oeffnen() -> void:
	if not offen:
		_geld.gleich(_sitzung.team.d.muenzen)
	super()
	# Mit frischen Skillpunkten gleich zur Sternenkarte, das ist der Moment dafür
	if _sitzung.team.d.skills.is_empty() and karte.kaufbar():
		reiter(3)
	elif _seiten[_jetzt] == karte:
		_karte_auf()

func _erster_fokus() -> Control:
	return _reiter[_jetzt]

func _auffrischen() -> void:
	for s: Control in _seiten:
		s.auffrischen()
	for i in _seiten.size():
		var gibt_was: bool = _seiten[i].kaufbar()
		if gibt_was and not _punkte[i].visible:
			Bewegung.auftauchen(_punkte[i], 0.2)
		_punkte[i].visible = gibt_was
	var frei: int = _sitzung.team.punkte_frei()
	if _frei >= 0 and frei != _frei:
		Bewegung.huepfen(_skillpunkte, 0.3)
	_frei = frei
	_skillpunkte.text = str(frei)

func _kaufen(id: String) -> void:
	_gefragt = id
	_sitzung.kaufen(id)

## Kleines bleibt klein: Schmiede und Werkstatt schlagen auf ihrer Karte ein. Neues für das Regal bekommt den großen Moment.
## Fliegende Münzen sieht nur, wer selbst gekauft hat.
func _feiern(id: String, eigen: bool) -> void:
	var beutel: Control = _geld.bild if eigen else null
	var was := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"schmiede": _waffen.ausbau.blitzen(beutel)
		"werkstatt": _tuerme.ausbau.blitzen(beutel)
		"stockwerk": _mauer.karte.blitzen(beutel)
		"skill": karte.blitzen(was)
		"waffe", "turm":
			karte.blitzen("gruppe:" + was)
			var fach := _tuerme if id.begins_with("turm:") else _waffen
			var kachel := fach.kachel(id)
			if kachel:
				var platz: Control = kachel if fach.visible else _reiter[_seiten.find(fach)]
				_moment.zeigen(Thema.gruppen_symbol(kachel.gruppe), Bauteile.kaufname(id, _sitzung.team), "Neuer Turm auf eurer Mauer!" if fach == _tuerme else "Neue Waffe für alle!", platz)

## Wo jemand gerade vergeblich kaufen wollte, wird der Kopf geschüttelt
func _ablehnen() -> void:
	var k: Kaufkarte = null
	if _seiten[_jetzt] == _mauer:
		k = _mauer.karte
	elif _seiten[_jetzt] != karte:
		k = _seiten[_jetzt].karte_zu(_gefragt)
		var kachel: Kachel = _seiten[_jetzt].kachel(_gefragt)
		if kachel:
			Bewegung.schuetteln(kachel, 7.0)
	if k:
		k.ablehnen()
	Bewegung.schuetteln(_antwort_kasten, 12.0)

func _neu_verteilen_fragen() -> void:
	_frage.fragen("Skilltree leeren?", "Alle %d ausgegebenen Punkte kommen zurück und ihr verteilt sie neu. Das geht nur einmal pro Stockwerk." % _sitzung.team.punkte_ausgegeben(), "Ja, leeren", _sitzung.neu_verteilen)

func _ereignis(name: String, werte: Array) -> void:
	if name == "erscheint" and str(werte[0][1]).begins_with("anfuehrer"):
		_anfuehrer[werte[0][0]] = str(werte[0][1])
	if not offen:
		return
	match name:
		"glocke":
			_sagen("%s, gleich kommt die Welle!" % Wellentafel.laeutetext(_sitzung), true)
		"besiegt":
			if _anfuehrer.has(werte[0]):
				_sagen("%s besiegt!  +%s Münzen" % [Werte.BROCKEN[_anfuehrer[werte[0]]].name, Bauteile.Zahlen.kurz(werte[1])], true, 3.5)
		"gekauft":
			var id: String = werte[1]
			_auffrischen()
			_feiern(id, werte[0] == _sitzung.ich)
			if werte[0] == _sitzung.ich:
				Bauteile.ton(_klang, "skill" if id.begins_with("skill:") else "kauf")
				_sagen("%s!" % Bauteile.kaufname(id, _sitzung.team), true)
			else:
				_sagen("%s hat %s gekauft" % [Bauteile.spielername(werte[0], _sitzung), Bauteile.kaufname(id, _sitzung.team)], true)
		"geht_nicht":
			if werte[0] == _sitzung.ich:
				Bauteile.ton(_klang, "geht_nicht")
				_sagen(werte[1], false)
				_ablehnen()
		"hochbau", "abschnitt_fertig":
			schliessen() # Den großen Moment soll man sehen

func _sagen(text: String, gut: bool, dauer := 2.2) -> void:
	_antwort.text = text
	_antwort.add_theme_color_override("font_color", Color("#2f6a1c") if gut else Color("#a8281c"))
	_antwort_kasten.visible = true
	_antwort_kasten.reset_size()
	_antwort_zeit = dauer
	if gut:
		Bewegung.huepfen(_antwort_kasten, 0.12)

func _process(delta: float) -> void:
	if not offen:
		return
	_antwort_zeit -= delta
	_antwort_kasten.modulate.a = clampf(_antwort_zeit * 3.0, 0.0, 1.0)
	_geld.zeigen(_sitzung.team.d.muenzen, delta)
	_mauertafel.zeigen(delta)
	_stimmen.zeigen()
	_mitte.offset_top = 78.0 if _stimmen.visible else 0.0 # rückt unter die Abstimmung
	var w := wellensatz(_sitzung)
	_welle.text = w[0]
	_welle.add_theme_color_override("font_color", Thema.gefahr() if w[1] else Thema.CREME)
	_warten -= delta
	if _warten <= 0.0:
		_warten = 0.5
		_mauer.auffrischen()

## Kurz, was die Wellen gerade machen: [Satz, ob es drängt]
static func wellensatz(sitzung: Node) -> Array:
	var t: RefCounted = sitzung.team
	var boss: bool = t.ist_anfuehrerwelle()
	match sitzung.phase:
		"pause": return ["Der Anführer wartet", true] if boss else ["Welle %d von %d bereit" % [int(t.d.welle) + 1, t.wellen_zahl()], false]
		"vorlauf": return ["%s in %d s" % ["Anführer" if boss else "Welle", maxi(1, ceili(sitzung.rest))], true]
		"bau": return ["Die Mauer wächst", false]
		"durchbruch": return ["Durchbruch!", true]
	return ["Welle läuft", true]

func _unhandled_input(e: InputEvent) -> void:
	if not offen or _frage.offen:
		return
	if e.is_action_pressed("glocke") and _sitzung.phase == "pause":
		get_viewport().set_input_as_handled()
		_sagen("Läuten geht, sobald der Stand zu ist", false)
		return
	if e.is_action_pressed("benutzen"):
		get_viewport().set_input_as_handled()
		schliessen()
		return
	for r: Array in [["ui_page_up", -1], ["ui_page_down", 1]]:
		if e.is_action_pressed(r[0]):
			get_viewport().set_input_as_handled()
			reiter(posmod(_jetzt + r[1], FAECHER.size()))
			_reiter[_jetzt].grab_focus()
			return
	if _stimmen.taste(e):
		get_viewport().set_input_as_handled()
		return
	super(e)
