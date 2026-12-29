extends Control
## Der Skilltree als große Sternenkarte: ziehen, zoomen, anschauen, kaufen. Alles kommt aus src/daten/skilltree.gd.
## Mit der Tastatur: Pfeile springen zum nächsten Stern, Enter kauft.

signal will_kaufen(id: String)
signal will_neu_verteilen

const Skilltree := preload("res://src/daten/skilltree.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Feder := preload("res://src/oberflaeche/anzeige/feder.gd")
const Funken := preload("res://src/oberflaeche/anzeige/funken.gd")
const Maler := preload("res://src/oberflaeche/menues/sternenmaler.gd")
const Skillkarte := preload("res://src/oberflaeche/menues/skillkarte.gd")
const ZOOM_MAX := 1.5
const LAUF := 0.2 ## so lange läuft das Licht vom Nachbarn herüber, dann springt der Stern auf
const LEUCHTEN := 0.8 ## so lange dauert ein Kauf im Ganzen
const LEISTE := 92.0 ## Höhe der Knopfreihe unten

var _sitzung: Node
var _klang: Node
var _maler: Maler
var _karte: Skillkarte
var _flaeche: Control
var _zoom := 0.6
var _ort := Vector2.ZERO ## Kartenpunkt in der Bildmitte
var _ziel_zoom := 0.6
var _ziel_ort := Vector2.ZERO
var _zeit := 0.0
var _ueber := "" ## unter der Maus oder mit der Tastatur gewählt
var _zieht := false
var _gezogen := 0.0
var _punkte: Label
var _gelernt: Label
var _neu: Button
var _nur: CheckButton
var _blitze := {} ## Kennung: [Sekunden seit dem Kauf, Helligkeit]
var _federn := {} ## Kennung: [Feder für die Größe, Wartezeit, Stoß]
var _frisch := false

func einrichten(sitzung: Node, klang: Node) -> void:
	_sitzung = sitzung
	_klang = klang
	_maler = Maler.new()
	clip_contents = true
	_flaeche = Control.new()
	_flaeche.focus_mode = Control.FOCUS_ALL
	_flaeche.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_flaeche.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_flaeche.mouse_default_cursor_shape = Control.CURSOR_ARROW
	add_child(_flaeche)
	_flaeche.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flaeche.draw.connect(_malen)
	_flaeche.gui_input.connect(_eingabe)
	_flaeche.mouse_exited.connect(func() -> void: _waehlen(""))
	_flaeche.focus_exited.connect(func() -> void: _waehlen(""))
	_punkte = Bauteile.titel("", 34, Thema.TUERKIS)
	_gelernt = Bauteile.text("", 22, Thema.MATT)
	_ecke(Bauteile.kasten("Feld", Bauteile.reihe(12, [Bauteile.bild("skillpunkt", 50.0), Bauteile.spalte(-4, [_punkte, _gelernt])])), 0.0, 0.0, Vector2(34, 30))
	_nur = CheckButton.new()
	_nur.text = "Nur Kaufbares"
	Bauteile.vertonen(_nur, klang)
	_nur.toggled.connect(func(an: bool) -> void:
		_maler.nur_kaufbar = an
		if an:
			passend(true))
	_neu = Bauteile.knopf("Neu verteilen", klang)
	_neu.pressed.connect(func() -> void: will_neu_verteilen.emit())
	var alles := Bauteile.knopf("Alles zeigen", klang)
	alles.pressed.connect(vergroessern.bind(0.0))
	var nah := Bauteile.knopf("Zu euren Skills", klang)
	nah.pressed.connect(passend.bind(false))
	var hilfe := Bauteile.text("Ziehen zum Bewegen, Mausrad zum Zoomen", 22, Thema.MATT)
	hilfe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var leiste := Bauteile.kasten("Feld", Bauteile.reihe(16, [Bauteile.luecke(28), hilfe, Bauteile.dehner(), _nur, _neu, alles, nah, Bauteile.luecke(28)]))
	add_child(leiste)
	leiste.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var rahmen := Panel.new()
	rahmen.add_theme_stylebox_override("panel", Thema.rahmen("tafel_rahmen"))
	rahmen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rahmen)
	rahmen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -13)
	_karte = Skillkarte.new()
	add_child(_karte)
	auffrischen()

func _ecke(c: Control, ax: float, ay: float, ab: Vector2) -> void:
	add_child(c)
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if ax > 0.5 else Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay > 0.5 else Control.GROW_DIRECTION_END
	c.offset_left = ab.x
	c.offset_right = ab.x
	c.offset_top = ab.y
	c.offset_bottom = ab.y

# --- Stand ---

func auffrischen() -> void:
	var t: RefCounted = _sitzung.team
	var vorher := {}
	for id: String in _maler.stand:
		vorher[id] = _maler.stand[id][0]
	_maler.auffrischen(t)
	if is_visible_in_tree():
		_erwachen(vorher)
	var frei: int = t.punkte_frei()
	_punkte.text = "1 Punkt frei" if frei == 1 else "%d Punkte frei" % frei
	var hat := 0
	for id: String in t.d.skills:
		hat += int(t.hat(id))
	_gelernt.text = "%d von %d Skills gelernt" % [hat, Skilltree.skills().size()]
	_neu.disabled = not t.darf_neu_verteilen()
	_neu.tooltip_text = "" if not _neu.disabled else ("Noch nichts gelernt." if t.punkte_ausgegeben() == 0 else "Geht einmal pro Stockwerk.")
	if _ueber != "":
		_karte_zeigen()

func kaufbar() -> bool:
	for id: String in _maler.stand:
		if _maler.stand[id][0] == Maler.KAUFBAR and _maler.lage.knoten[id].art == "skill":
			return true
	return false

## Gelernt oder gekauft: Licht läuft herüber, der Stern springt auf und wirft Funken
func blitzen(id: String) -> void:
	_blitze[id] = [0.0, Bewegung.blitz()]
	_stossen(id, 0.42, LAUF)

func _stossen(id: String, staerke: float, verzug: float) -> void:
	if not _federn.has(id):
		_federn[id] = [Feder.new(1.0, 380.0, 0.30), 0.0, 0.0]
	_federn[id][1] = verzug
	_federn[id][2] = staerke

## Was durch einen Kauf neu zu haben ist, nickt kurz, eins nach dem anderen
func _erwachen(vorher: Dictionary) -> void:
	var i := 0
	for id: String in vorher:
		if vorher[id] in [Maler.ZU, Maler.SCHLAEFT] and _maler.stand[id][0] == Maler.KAUFBAR and i < 12:
			_stossen(id, 0.2, LAUF + 0.16 + 0.05 * i)
			i += 1

func _federn_rechnen(delta: float) -> void:
	for id: String in _federn.keys():
		var f: Array = _federn[id]
		if f[2] > 0.0:
			f[1] -= delta
			if f[1] <= 0.0:
				f[0].stoss(f[2] * 26.0, f[2] * 26.0)
				f[2] = 0.0
		f[0].schritt(delta)
		if f[2] <= 0.0 and f[0].ruht():
			_federn.erase(id)
			_maler.groessen.erase(id)
		else:
			_maler.groessen[id] = maxf(0.3, f[0].wert)
	for id: String in _blitze.keys():
		var b: Array = _blitze[id]
		var vorher: float = b[0]
		b[0] += delta
		if vorher < LAUF and b[0] >= LAUF:
			var p: Vector2 = _flaeche.global_position + _verschiebung() + _maler.lage.knoten[id].ort * _zoom
			Funken.holen(self).spruehen("stern", 9, p, 14.0 * _zoom, 520.0 * clampf(_zoom, 0.45, 1.0), 26.0 * clampf(_zoom, 0.5, 1.0), 0.7, [Color.WHITE, Thema.GOLD, _maler._farbe(_maler.lage.knoten[id]).lightened(0.3)], 700.0)
		if b[0] >= LAUF + LEUCHTEN:
			_blitze.erase(id)

func fokus() -> void:
	_flaeche.grab_focus(true)

# --- Blick ---

## Beim Öffnen: alles, was man nutzen kann, passend ins Bild. Mit kaufbares = true nur das.
func passend(kaufbares := false) -> void:
	var feld := Rect2()
	var erstes := true
	for id: String in _maler.lage.knoten:
		var k: Dictionary = _maler.lage.knoten[id]
		var z: int = _maler.stand[id][0]
		var dabei: bool = z == Maler.KAUFBAR if kaufbares else (k.art == "skill" and z != Maler.SCHLAEFT)
		if dabei:
			feld = Rect2(k.ort, Vector2.ZERO) if erstes else feld.expand(k.ort)
			erstes = false
	if erstes:
		return
	feld = feld.grow_individual(90.0, 60.0, 90.0, 100.0)
	_ziel_zoom = clampf(minf(size.x / feld.size.x, (size.y - LEISTE) / feld.size.y), 0.3, 1.0)
	_ziel_ort = feld.get_center() + Vector2(0.0, LEISTE * 0.5 / _ziel_zoom)

## 0 zeigt die ganze Karte
func vergroessern(z: float) -> void:
	_ziel_zoom = z if z > 0.0 else _zoom_min()
	_ziel_ort = Vector2(0.0, LEISTE * 0.5 / _ziel_zoom)
	_waehlen("")

func _zoom_min() -> float:
	return minf(size.x, size.y - LEISTE) / ((_maler.lage.hoch + 110.0) * 2.0)

func oeffnen() -> void:
	passend(false)
	# Der Blick fährt aus der ganzen Karte heran, so sieht man jedes Mal, wie groß sie ist
	if not _frisch:
		_frisch = true
		_zoom = _ziel_zoom * 0.55
		_ort = _ziel_ort * 0.4
	else:
		_zoom = _ziel_zoom
		_ort = _ziel_ort

func _verschiebung() -> Vector2:
	return size * 0.5 - _ort * _zoom

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_zeit += delta
	var f := 1.0 - exp(-delta * 9.0)
	_zoom = lerpf(_zoom, _ziel_zoom, f)
	_ort = _ort.lerp(_ziel_ort, f)
	_federn_rechnen(delta)
	if _karte.visible:
		_karte_legen()
	_flaeche.queue_redraw()

func _malen() -> void:
	var ab := _verschiebung()
	_flaeche.set_meta("ab", ab)
	_maler.malen(_flaeche, ab, _zoom, _zeit, _ueber)
	for id: String in _blitze:
		_blitz_malen(ab, id, _blitze[id][0], _blitze[id][1])
	if _flaeche.has_focus(true) and _ueber == "":
		_flaeche.draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color(Thema.GOLD, 0.8), false, 3.0)

func _blitz_malen(ab: Vector2, id: String, zeit: float, hell: float) -> void:
	var p: Vector2 = ab + _maler.lage.knoten[id].ort * _zoom
	var schein := Thema.bild("tafeln/schein")
	if zeit < LAUF: # Licht läuft auf den Linien zum Stern
		var a := zeit / LAUF
		for l: Array in _maler.lage.linien:
			if l[1] == id:
				var q: Vector2 = ab + _maler.lage.knoten[l[0]].ort * _zoom
				var o := q.lerp(p, a * a)
				var g := 50.0 * _zoom + 8.0
				_flaeche.draw_line(q, o, Color(1.0, 0.95, 0.75, 0.9), 9.0 * _zoom + 1.0, true)
				_flaeche.draw_texture_rect(schein, Rect2(o - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(1.0, 0.95, 0.75, 0.95))
		return
	var t := 1.0 - (zeit - LAUF) / LEUCHTEN
	var auf := 1.0 - pow(t, 3.0)
	for r: Array in [[190.0, 10.0], [120.0, 5.0]]:
		_flaeche.draw_arc(p, (36.0 + r[0] * auf) * _zoom, 0.0, TAU, 60, Color(1.0, 0.95, 0.7, t * t), r[1] * t * _zoom + 1.0, true)
	var g := (70.0 + 120.0 * auf) * _zoom
	_flaeche.draw_texture_rect(schein, Rect2(p - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(1, 0.95, 0.75, t * t * 0.85 * hell))

# --- Anschauen ---

func _bei(p: Vector2) -> String:
	var ab := _verschiebung()
	var beste := ""
	var nah := 1e9
	for id: String in _maler.lage.knoten:
		var k: Dictionary = _maler.lage.knoten[id]
		var d: float = (ab + k.ort * _zoom).distance_to(p) - Maler.GROESSE[k.art] * _zoom
		if d < 6.0 and d < nah:
			nah = d
			beste = id
	return beste

func _waehlen(id: String) -> void:
	if id == _ueber:
		return
	_ueber = id
	_karte.visible = false
	if id != "":
		Bauteile.ton(_klang, "knopf_drueber")
		_karte_zeigen()

## Einen Knoten in die Mitte holen und sein Kärtchen zeigen
func anschauen(id: String) -> void:
	_ziel_ort = _maler.lage.knoten[id].ort
	_waehlen(id)

func _karte_zeigen() -> void:
	_karte.zeigen(_maler.lage.knoten[_ueber], _sitzung.team)
	_karte_legen()

func _karte_legen() -> void:
	var k: Dictionary = _maler.lage.knoten[_ueber]
	var p: Vector2 = _verschiebung() + k.ort * _zoom
	var r: float = Maler.GROESSE[k.art] * _zoom + 22.0
	var g := _karte.size
	var x := p.x + r if p.x + r + g.x < size.x - 12.0 else p.x - r - g.x
	_karte.position = Vector2(clampf(x, 12.0, maxf(12.0, size.x - g.x - 12.0)), clampf(p.y - g.y * 0.4, 12.0, maxf(12.0, size.y - LEISTE - g.y - 8.0)))

func _druecken() -> void:
	if _ueber == "":
		return
	var k: Dictionary = _maler.lage.knoten[_ueber]
	if k.art == "skill":
		if _maler.stand[_ueber][1] < 1.0:
			will_kaufen.emit("skill:" + _ueber)
	elif k.art == "anker" and _maler.stand[_ueber][0] != Maler.HAT:
		will_kaufen.emit(("turm:" if k.bereich == "tuerme" else "waffe:") + str(k.gruppe))

# --- Eingaben ---

func _eingabe(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var rad: int = {MOUSE_BUTTON_WHEEL_UP: 1, MOUSE_BUTTON_WHEEL_DOWN: -1}.get(e.button_index, 0)
		if rad != 0 and e.pressed:
			_radeln(e.position, 1.18 if rad > 0 else 1.0 / 1.18)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if e.pressed:
				_zieht = true
				_gezogen = 0.0
				_flaeche.grab_focus(true)
			elif _zieht:
				_zieht = false
				if _gezogen < 9.0 and e.button_index == MOUSE_BUTTON_LEFT:
					_waehlen(_bei(e.position))
					_druecken()
	elif e is InputEventMouseMotion:
		if _zieht:
			_gezogen += e.relative.length()
			if _gezogen >= 9.0:
				_ziel_ort = (_ziel_ort - e.relative / _zoom).limit_length(_maler.lage.hoch * 1.7)
				_ort = _ziel_ort
				_waehlen("")
		else:
			_waehlen(_bei(e.position))
	else:
		_tasten(e)
	if e is InputEventMouseButton or e.is_action("ui_left") or e.is_action("ui_right") or e.is_action("ui_up") or e.is_action("ui_down") or e.is_action("ui_accept"):
		_flaeche.accept_event()

func _radeln(p: Vector2, f: float) -> void:
	var neu := clampf(_ziel_zoom * f, _zoom_min(), ZOOM_MAX)
	# Der Punkt unter der Maus bleibt unter der Maus
	var punkt := _ziel_ort + (p - size * 0.5) / _ziel_zoom
	_ziel_ort = (punkt - (p - size * 0.5) / neu).limit_length(_maler.lage.hoch * 1.7)
	_ziel_zoom = neu

func _tasten(e: InputEvent) -> void:
	for r: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if e.is_action_pressed(r[0], true):
			_springen(r[1])
	if e.is_action_pressed("ui_accept"):
		_druecken()

## Zum nächsten Knoten in dieser Richtung
func _springen(richtung: Vector2) -> void:
	if _ueber == "":
		anschauen("nabe:schuetze" if _maler.lage.knoten.has("nabe:schuetze") else "dorf")
		return
	var von: Vector2 = _maler.lage.knoten[_ueber].ort
	var beste := ""
	var nah := 1e9
	for id: String in _maler.lage.knoten:
		var weg: Vector2 = _maler.lage.knoten[id].ort - von
		var vor := weg.dot(richtung)
		if vor > 12.0:
			var kosten := vor + absf(weg.dot(richtung.orthogonal())) * 2.2
			if kosten < nah:
				nah = kosten
				beste = id
	if beste != "":
		anschauen(beste)
