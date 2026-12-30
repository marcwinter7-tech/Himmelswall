extends Control
## Große kurze Ansagen: Welle, Anführer, gehalten, Durchbruch, neues Stockwerk, neue Waffe. Eine nach der anderen.
## Den Sieg über einen Anführer zeigt siegesfeier.gd, solange wartet alles andere.

const Werte := preload("res://src/daten/werte.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Funken := preload("res://src/oberflaeche/anzeige/funken.gd")
const Siegesfeier := preload("res://src/oberflaeche/anzeige/siegesfeier.gd")
const HOEHE := 150.0
const NAH := 0.13 ## so lange stürzt der Titel heran, dann schlägt er auf

var _sitzung: Node
var _reihe := [] ## [Titel, Unterzeile, Farbe, Symbol, Sekunden, Wucht]
var _jetzt := []
var _zeit := 0.0
var _titel: Label
var _unten: Label
var _bild: TextureRect
var _kopf: HBoxContainer
var _gelandet := false
var _tiefer := 0.0
var _feier := Siegesfeier.new()
var _anfuehrer := {} ## Kennung: Name aller Anführer, die gerade da sind

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titel = Bauteile.titel("", 72)
	_bild = Bauteile.bild("anfuehrer", 88.0)
	_unten = Bauteile.text("", 30, Thema.CREME, true)
	Bauteile.umranden(_unten, 9)
	_unten.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kopf = Bauteile.reihe(18, [_bild, _titel])
	_kopf.alignment = BoxContainer.ALIGNMENT_CENTER
	var s := Bauteile.spalte(-6, [_kopf, _unten])
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(s)
	visible = false
	get_parent().add_child(_feier)
	get_parent().move_child(_feier, get_index())
	_feier.einrichten()
	for b: RefCounted in sitzung.brocken.values(): # wer mitten im Kampf dazukommt
		_merken(b.id, b.art)
	sitzung.ereignis.connect(_ereignis)

## wucht: 0 leise, 1 normal, 2 schwer. Schweres kommt größer heran und lässt Steine splittern.
func ansagen(titel: String, unten := "", farbe := Thema.CREME, symbol := "", dauer := 2.4, wucht := 1.0) -> void:
	_reihe.append([titel, unten, farbe, symbol, dauer, wucht])

## Eine Feier läuft gerade: Dann macht der große Countdown ihr Platz
func feiert() -> bool:
	return _feier.laeuft

## Rückt Ansagen und Feier weich unter die Abstimmung (Punkte, 0 = kein Platz nötig)
func ausweichen(tiefer: float, delta: float) -> void:
	_tiefer = lerpf(_tiefer, tiefer, 1.0 - exp(-delta * 12.0))
	offset_top = _tiefer
	offset_bottom = _tiefer + HOEHE
	_feier.position.y = _tiefer
	_feier.pivot_offset = _feier.size * Vector2(0.5, Siegesfeier.HOEHE)
	_feier.scale = Vector2.ONE * (1.0 - _tiefer / 1000.0) # etwas kleiner, damit das Fadenkreuz frei bleibt

func _merken(id: int, art: String) -> void:
	if Werte.BROCKEN[art].has("anfuehrer"):
		_anfuehrer[id] = str(Werte.BROCKEN[art].name)

func _alles_weg() -> void:
	_reihe.clear()
	_jetzt = []
	visible = false
	_feier.abbrechen()

func _ereignis(name: String, werte: Array) -> void:
	var t: RefCounted = _sitzung.team
	match name:
		"welle":
			if werte[1] < t.wellen_zahl(werte[0]) - 1:
				ansagen("Welle %d" % (werte[1] + 1), "%d Brocken im Anmarsch" % werte[2], Thema.CREME, "", 1.8, 0.5)
			else:
				ansagen("Letzte Welle", "Der Anführer führt sie an", Thema.gefahr(), "", 2.2, 1.5)
		"erscheint":
			var art: String = werte[0][1]
			_merken(werte[0][0], art)
			if Werte.BROCKEN[art].has("anfuehrer"):
				ansagen(Werte.BROCKEN[art].name, "Der Anführer ist da. Zielt auf das Glühen!", Thema.gefahr(), "anfuehrer", 3.0, 2.0)
		"besiegt":
			if _anfuehrer.has(werte[0]):
				_jetzt = []
				visible = false
				_feier.feiern(_anfuehrer[werte[0]], werte[1])
				_anfuehrer.erase(werte[0])
		"gehalten":
			if not _feier.gehalten(werte[0]):
				ansagen("Gehalten!", "Ohne einen Kratzer!" if werte[0] else "Die Mauer wird geflickt", Thema.gut(), "", 2.0)
		"durchbruch":
			_alles_weg()
			_anfuehrer.clear()
			ansagen("Durchbruch!", "Alle in den Keller! Ihr fallt eine Welle zurück", Thema.gefahr(), "", 4.0, 2.0)
		"hochbau": # die große Zahl zeigt die Bauszene selbst (stockwerktitel.gd)
			_alles_weg()
		"gekauft":
			# Neue Waffen und Türme sind für alle da. Wer selbst kauft, sieht es schon im Stand.
			var was: String = werte[1]
			if werte[0] != _sitzung.ich and was.get_slice(":", 0) in ["waffe", "turm"]:
				var art := was.get_slice(":", 1)
				ansagen(Bauteile.kaufname(was, t), "Neuer Turm auf eurer Mauer" if was.begins_with("turm") else "Neue Waffe für alle",
					Thema.GOLD, {"jagdbogen": "bogen", "pistole": "pistole", "schuetzenturm": "turm"}.get(art, "stern"), 2.4)
		"skillpunkte":
			if not _feier.punkte(werte[0]):
				ansagen("%d Skillpunkte" % werte[0], "Der Skilltree wartet am Stand", Thema.TUERKIS, "skillpunkt", 3.0)

func zeigen(delta: float) -> void:
	_feier.zeigen(delta)
	if _feier.laeuft:
		return
	if _jetzt.is_empty():
		if _reihe.is_empty():
			return
		_jetzt = _reihe.pop_front()
		_zeit = 0.0
		_gelandet = false
		_titel.text = _jetzt[0]
		_titel.add_theme_color_override("font_color", _jetzt[2])
		_unten.text = _jetzt[1]
		_unten.modulate.a = 0.0
		_bild.visible = _jetzt[3] != ""
		if _bild.visible:
			_bild.texture = Thema.symbol(_jetzt[3])
		visible = true
	_zeit += delta
	var dauer: float = _jetzt[4] * (0.7 if _reihe.size() > 1 else 1.0)
	if _zeit >= dauer:
		_jetzt = []
		visible = not _reihe.is_empty()
		return
	var wucht: float = _jetzt[5]
	var rein := clampf(_zeit / NAH, 0.0, 1.0)
	var raus := clampf((dauer - _zeit) / 0.3, 0.0, 1.0)
	_kopf.modulate.a = minf(1.0, rein * 1.6)
	_kopf.pivot_offset = _kopf.size * 0.5
	_kopf.scale = Vector2.ONE * lerpf(1.35 + 0.45 * wucht, 1.0, rein * rein)
	modulate.a = raus
	if rein >= 1.0 and not _gelandet:
		_gelandet = true
		_landen(wucht)
	_unten.modulate.a = clampf((_zeit - NAH - 0.07) / 0.12, 0.0, 1.0)
	pivot_offset = size * 0.5
	scale = Vector2(1.0, 1.0) * (0.94 + 0.06 * raus)
	queue_redraw()

## Der Titel schlägt auf: Schweres mit Steinsplittern und Ruck, Leises nickt nur
func _landen(wucht: float) -> void:
	Bewegung.quetschen(_kopf, 0.05 + 0.05 * wucht)
	Bewegung.rutschen(_unten, Vector2(0.0, -14.0))
	if _bild.visible:
		Bewegung.kippen(_bild, 7.0)
	var funken := Funken.holen(self)
	var m := Funken.mitte(_kopf)
	var b := _titel.get_minimum_size().x * 0.5
	if wucht >= 1.5:
		if Bewegung.wackeln:
			Bewegung.rutschen(self, Vector2(0.0, 9.0 * wucht))
		for s: float in [-1.0, 1.0]:
			funken.spruehen("stein", int(4 * wucht), m + Vector2(s * b, 14.0), 24.0, 260.0 + 130.0 * wucht, 9.0, 0.8, Funken.STEIN)
	elif wucht >= 1.0:
		for s: float in [-1.0, 1.0]:
			funken.spruehen("stern", 5, m + Vector2(s * b, 0.0), 20.0, 360.0, 22.0, 0.7, [_jetzt[2], Color(_jetzt[2]).lightened(0.4)])

func _draw() -> void:
	if _jetzt.is_empty() or _zeit < 0.005: # ganz am Anfang hat der Streifen noch keine Breite
		return
	var auf := 1.0 - pow(1.0 - clampf(_zeit / 0.4, 0.0, 1.0), 3.0)
	var b := size.x * 0.5 * auf
	var m := size.x * 0.5
	var dunkel := Color(Thema.UMRISS, 0.72)
	var weg := Color(Thema.UMRISS, 0.0)
	var f: Color = _jetzt[2]
	for s: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([Vector2(m, 0), Vector2(m + s * b, 0), Vector2(m + s * b, size.y), Vector2(m, size.y)]), PackedColorArray([dunkel, weg, weg, dunkel]))
		for y: float in [0.0, size.y - 3.0]:
			draw_polygon(PackedVector2Array([Vector2(m, y), Vector2(m + s * b, y), Vector2(m + s * b, y + 3.0), Vector2(m, y + 3.0)]), PackedColorArray([f, Color(f, 0.0), Color(f, 0.0), f]))
