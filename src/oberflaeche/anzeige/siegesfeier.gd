extends Control
## Der Höhepunkt nach einem Anführer: Sein Name schlägt groß ein, die Beute zählt hoch, die Skillpunkte ploppen einzeln auf
## und fliegen am Ende in die Anzeige. Bleibt im oberen Drittel, damit man daneben weiterkämpfen kann.
## Gestartet und weitergedreht von ankuendigung.gd.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Funken := preload("res://src/oberflaeche/anzeige/funken.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")
const Geldtafel := preload("res://src/oberflaeche/anzeige/geldtafel.gd")
# Zeitplan in Sekunden nach dem letzten Treffer. Der Anführer bäumt sich auf und zerplatzt nach 1,27 s (halt und tod_dauer in
# bewegung/anfuehrer.gd), genau dann schlägt der Name ein. Der Klang liest PUNKTE und GEHALTEN hier ab (klangregie.gd).
const SCHLAG := 1.3
const BEUTE := 1.85
const PUNKTE := 2.4
const PUNKT_ABSTAND := 0.2
const SATZ := 3.1
const GEHALTEN := SATZ + 0.2
const FLUG := 4.4
const ENDE := 5.2
const HOEHE := 0.30 ## Bildschirmhöhe der Mitte

var laeuft := false
var zeit := 0.0
var _beute := 0.0
var _punkte := 0
var _satz := ""
var _satz_zeile: Label
var _satz_dran := false ## die Satzzeile steht schon, jetzt kommt nichts mehr dazu
var _titel: Label
var _unter: Label
var _muenzen: Label
var _muenzreihe: Control
var _punktreihe: HBoxContainer
var _sterne: Array[Control] = []
var _kopf: Control
var _alles: VBoxContainer
var _dran := 0 ## wie viele Schritte des Zeitplans schon geschehen sind

func einrichten() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titel = Bauteile.titel("", 92, Thema.GOLD)
	_titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unter = Bauteile.titel("besiegt!", 54)
	_unter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kopf = Bauteile.spalte(-22, [_titel, _unter])
	_muenzen = Bauteile.titel("", 54, Thema.GOLD)
	_muenzreihe = Bauteile.reihe(8, [Bauteile.bild("muenze", 62.0), _muenzen])
	_punktreihe = Bauteile.reihe(6)
	var beute := Bauteile.reihe(44, [_muenzreihe, _punktreihe])
	beute.alignment = BoxContainer.ALIGNMENT_CENTER
	beute.custom_minimum_size.y = 70.0
	_satz_zeile = Bauteile.titel(" ", 40)
	_satz_zeile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alles = Bauteile.spalte(4, [_kopf, beute, _satz_zeile])
	add_child(_alles)
	_alles.anchor_left = 0.0
	_alles.anchor_right = 1.0
	_alles.anchor_top = HOEHE
	_alles.anchor_bottom = HOEHE
	_alles.grow_vertical = Control.GROW_DIRECTION_BOTH
	visible = false

func feiern(name: String, beute: float) -> void:
	abbrechen()
	laeuft = true
	zeit = 0.0
	_dran = 0
	_beute = beute
	_punkte = 0
	_satz = ""
	_satz_dran = false
	_titel.text = name
	_muenzen.text = "+0"
	Bauteile.leeren(_punktreihe)
	_sterne.clear()
	for c: Control in [_kopf, _muenzreihe, _satz_zeile]:
		c.modulate.a = 0.0
	_alles.modulate.a = 1.0
	visible = true

## Solange die Punkte noch nicht dran waren, gehören sie zur Feier. Sonst false: dann sagt die Ansage sie an.
func punkte(zahl: int) -> bool:
	if not laeuft or zeit > PUNKTE:
		return false
	_punkte = zahl
	for i in mini(zahl, 8):
		var b := Bauteile.bild("skillpunkt", 62.0)
		b.modulate.a = 0.0
		_punktreihe.add_child(b)
		_sterne.append(b)
	return true

## Die Welle ist auch noch gehalten: kommt als Satz dazu
func gehalten(sauber: bool) -> bool:
	if not laeuft or _satz_dran:
		return false
	_satz = "Gehalten, ohne einen Kratzer!" if sauber else "Die Mauer hält!"
	return true

func abbrechen() -> void:
	laeuft = false
	visible = false

func zeigen(delta: float) -> void:
	if not laeuft:
		return
	zeit += delta
	var plan := [SCHLAG, BEUTE]
	for i in _sterne.size():
		plan.append(PUNKTE + PUNKT_ABSTAND * i)
	plan.append(maxf(SATZ, PUNKTE + PUNKT_ABSTAND * _sterne.size() + 0.25))
	plan.append(FLUG)
	while _dran < plan.size() and zeit >= plan[_dran]:
		_schritt(_dran, _sterne.size())
		_dran += 1
	# Vor dem Schlag stürzt der Name von vorn heran, danach übernimmt die Feder
	var a := clampf((zeit - SCHLAG + 0.16) / 0.16, 0.0, 1.0)
	_kopf.modulate.a = minf(1.0, a * 1.5)
	_kopf.pivot_offset = _kopf.size * 0.5
	_kopf.scale = Vector2.ONE * lerpf(2.3, 1.0, a * a)
	var z := clampf((zeit - BEUTE) / 0.55, 0.0, 1.0)
	_muenzen.text = "+" + Zahlen.kurz(_beute * (1.0 - pow(1.0 - z, 3.0)) + 0.001)
	_alles.modulate.a = clampf((ENDE - zeit) / 0.45, 0.0, 1.0)
	queue_redraw()
	if zeit >= ENDE:
		abbrechen()

func _schritt(i: int, sterne: int) -> void:
	var funken := Funken.holen(self)
	if i == 0:
		_einschlag(funken)
	elif i == 1:
		_muenzreihe.modulate.a = 1.0
		Bewegung.auftauchen(_muenzreihe, 0.3)
		funken.spruehen("muenze", 7, Funken.mitte(_muenzreihe), 40.0, 460.0, 34.0, 0.8)
	elif i < 2 + sterne:
		var s := _sterne[i - 2]
		s.modulate.a = 1.0
		Bewegung.auftauchen(s, 0.15)
		Bewegung.kippen(s, 9.0)
		funken.ring(Funken.mitte(s), 64.0, Thema.TUERKIS, 0.35, 7.0)
		funken.spruehen("stern", 4, Funken.mitte(s), 10.0, 300.0, 20.0, 0.5, Funken.TUERKIS)
	elif i == 2 + sterne:
		_satz_dran = true
		var text := _satz
		if text == "" and _punkte > 0:
			text = "%d Skillpunkte warten am Stand" % _punkte
		if text != "":
			_satz_zeile.text = text
			_satz_zeile.modulate.a = 1.0
			_satz_zeile.add_theme_color_override("font_color", Thema.gut().lightened(0.5) if _satz != "" else Thema.TUERKIS)
			Bewegung.auftauchen(_satz_zeile, 0.6)
	else:
		_wegfliegen(funken)

func _einschlag(funken: Control) -> void:
	var m := Funken.mitte(_kopf)
	Bewegung.quetschen(_kopf, 0.16)
	Bewegung.kippen(_kopf, 2.2)
	if Bewegung.wackeln:
		Bewegung.rutschen(_alles, Vector2(0.0, 26.0))
	funken.schein(m, 620.0, Color(1.0, 0.9, 0.6, 0.85 * Bewegung.blitz()), 0.45)
	funken.ring(m, 620.0, Color(Thema.GOLD, 0.9), 0.6, 16.0)
	funken.ring(m, 400.0, Color(1, 1, 1, 0.7), 0.42, 8.0)
	var b := _titel.get_minimum_size().x * 0.5
	for s: float in [-1.0, 0.0, 1.0]: # auf ganzer Breite des Namens
		funken.spruehen("stein", 6, m + Vector2(s * b, 20.0), 30.0, 640.0, 11.0, 1.0, Funken.STEIN)
		funken.spruehen("stern", 6, m + Vector2(s * b, 0.0), 30.0, 700.0, 30.0, 0.9)

## Die Skillpunkte wandern dorthin, wo sie von jetzt an stehen
func _wegfliegen(funken: Control) -> void:
	for ziel: Control in get_tree().get_nodes_in_group(Geldtafel.PUNKTEZIEL):
		if not ziel.is_visible_in_tree():
			continue
		for i in _sterne.size():
			_sterne[i].modulate.a = 0.0
			funken.fliegen("skillpunkt", 1, Funken.mitte(_sterne[i]), Funken.mitte(ziel), 58.0, 0.5 + 0.09 * i, 0.0, func(_nr: int) -> void: get_tree().call_group(Geldtafel.GRUPPE, "punkt_da"))

func _draw() -> void:
	if not laeuft or zeit < SCHLAG + 0.01: # vorher wären die Strahlen kein Vieleck
		return
	var seit := zeit - SCHLAG
	var weg := clampf((ENDE - zeit) / 0.6, 0.0, 1.0)
	var auf := 1.0 - pow(1.0 - clampf(seit / 0.35, 0.0, 1.0), 3.0)
	var m := Vector2(size.x * 0.5, _alles.position.y + _alles.size.y * 0.42)
	# Dunkler, weicher Grund, damit man es vor jedem Himmel lesen kann
	var g := Vector2(minf(size.x * 0.44, 820.0) * auf, 230.0)
	draw_texture_rect(Thema.bild("tafeln/schein"), Rect2(m - g, g * 2.0), false, Color(Thema.UMRISS, 0.95 * weg))
	draw_texture_rect(Thema.bild("tafeln/schein"), Rect2(m - g * 0.8, g * 1.6), false, Color(Thema.UMRISS, 0.6 * weg))
	# Goldene Strahlen drehen sich langsam dahinter
	var hell := (0.34 if Bewegung.blitze else 0.16) * weg
	var lang := (430.0 + 18.0 * sin(zeit * 2.2)) * auf
	var strahlen := 9 if Bewegung.sparsam else 14
	for i in strahlen:
		var w := TAU * i / strahlen + zeit * 0.22
		var breit := 0.085 + 0.035 * sin(i * 2.4)
		var stauch := Vector2(1.5, 0.55)
		var f := Color(Thema.GOLD, hell)
		draw_polygon(PackedVector2Array([m, m + Vector2.from_angle(w - breit) * lang * stauch, m + Vector2.from_angle(w + breit) * lang * stauch]), PackedColorArray([f, Color(f, 0.0), Color(f, 0.0)]))
