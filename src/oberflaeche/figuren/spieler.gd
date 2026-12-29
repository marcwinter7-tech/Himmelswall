extends Node3D
## Der eigene Spieler. Liest Maus und Tasten (oder einen Bot), bewegt sich, schießt und benutzt Stand und Glocke.

signal treffer_gelandet(schwach: bool)
signal benutzen_moeglich(was: String) ## "stand", "glocke", "aufhelfen" oder ""
signal stand_oeffnen

const Werte := preload("res://src/daten/werte.gd")
const Orte := preload("res://src/daten/orte.gd")
const Waffe := preload("res://src/logik/waffe.gd")
const Laufen := preload("res://src/oberflaeche/figuren/spieler_laufen.gd")
const Kamera := preload("res://src/oberflaeche/figuren/spieler_kamera.gd")
const Schuss := preload("res://src/oberflaeche/figuren/spieler_schuss.gd")
const Waffenhand := preload("res://src/oberflaeche/figuren/waffenhand.gd")
const Feuer := preload("res://src/oberflaeche/figuren/muendungsfeuer.gd")
const MAUS_TEMPO := 0.0021 ## Radiant je Bildpunkt bei Empfindlichkeit 1

var gesperrt := false ## Menü offen: keine Eingaben
## true: jemand anderes führt die Kamera (Schlussbild). Der Spieler steht still, die Waffe ist weg.
var vorfuehrung := false:
	set(an):
		vorfuehrung = an
		if _hand:
			_hand.visible = not an
var bot := false ## true: nur "eingabe" zählt, Maus und Tasten werden nicht gelesen
## lauf: x = rechts, y = zurück (wie Input.get_vector). blick: x = Gier (0 schaut ins Feld, plus = links), y = Nick (plus = oben)
var eingabe := {"lauf": Vector2.ZERO, "blick": Vector2.ZERO, "abzug": false, "zielen": false, "springen": false, "rennen": false}
var kampfbild: Node
var kamera: Kamera
var gier := 0.0
var nick := 0.0
var zielt := 0.0 ## 0 bis 1, wie weit herangezoomt ist
var helfen := 0.0 ## Fortschritt beim Aufhelfen, 0 bis 1
var benutzbar := ""

var _sitzung: Node
var _einstellungen: RefCounted
var _klang: Node
var _laufen := Laufen.new()
var _schuss := Schuss.new()
var _hand: Waffenhand
var _blick_vorher := Vector2.ZERO
var _helfen_nr := 0
var _benutzen_vorher := false
var _zeit := 0.0

func einrichten(sitzung: Node, einstellungen: RefCounted, klang: Node) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	_klang = klang
	kamera = Kamera.new()
	add_child(kamera)
	kamera.current = true
	_hand = Waffenhand.new()
	kamera.add_child(_hand)
	_hand.bauen(einstellungen.FARBEN[int(sitzung.spieler[sitzung.ich].farbe) % einstellungen.FARBEN.size()])
	_laufen.an_stelle(Orte.startplatz(sitzung.ich - 1))
	_laufen.schritt_gemacht.connect(_klingen.bind("schritt", -4.0))
	_laufen.gesprungen.connect(_klingen.bind("sprung", 0.0))
	_laufen.gelandet.connect(_gelandet)
	_schuss.getroffen.connect(func(schwach: bool) -> void: treffer_gelandet.emit(schwach))
	_schuss.abgefeuert.connect(_abgefeuert)
	sitzung.ereignis.connect(_ereignis)
	einstellungen.geaendert.connect(_einstellung)
	_einstellung("")

func _einstellung(_name: String) -> void:
	kamera.wackeln_an = _einstellungen.werte.wackeln
	kamera.kopfnicken = 1.0 if _einstellungen.werte.wackeln else 0.0
	_hand.wackeln_an = _einstellungen.werte.wackeln
	Feuer.blitze_an = _einstellungen.werte.blitze

# --- Auskunft für die Anzeige ---

func waffe() -> Waffe:
	return _schuss.waffe(_sitzung.team)

## Aktuelle Streuung in Grad, für das Fadenkreuz
func streuung() -> float:
	var w := waffe()
	return Waffe.streuung(w.art, w.ladung if w.art == "jagdbogen" else 1.0, zielt > 0.5, _sitzung.team)

func benommen() -> bool:
	return _sitzung.spieler[_sitzung.ich].benommen > 0.0

func wackeln(staerke: float, dauer: float) -> void:
	kamera.wackeln(staerke, dauer)

# --- Eingaben ---

func _unhandled_input(e: InputEvent) -> void:
	if bot or gesperrt or vorfuehrung or _sitzung == null:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Herangezoomt dreht man entsprechend langsamer
		var f: float = MAUS_TEMPO * _einstellungen.werte.maus * kamera.grund_fov / 66.0
		gier = wrapf(gier - e.relative.x * f, -PI, PI)
		nick = clampf(nick - e.relative.y * f * (-1.0 if _einstellungen.werte.maus_umkehren else 1.0), -1.553, 1.553)
	elif e.is_action_pressed("waffe1"):
		waffe_nehmen(0)
	elif e.is_action_pressed("waffe2"):
		waffe_nehmen(1)
	elif e.is_action_pressed("waffe_vor") or e.is_action_pressed("waffe_zurueck"):
		var n: int = _sitzung.team.d.waffen.size()
		waffe_nehmen(posmod(_sitzung.team.d.waffen.find(_schuss.art) + (1 if e.is_action_pressed("waffe_vor") else -1), n))
	elif e.is_action_pressed("nachladen") and not benommen():
		waffe().nachladen(_sitzung.team)
	elif e.is_action_pressed("glocke") and not benommen():
		_sitzung.glocke()

func waffe_nehmen(platz: int) -> void:
	var da: Array = _sitzung.team.d.waffen
	if platz < 0 or platz >= da.size() or da[platz] == _schuss.art or benommen():
		return
	waffe().loslassen()
	_schuss.art = da[platz]
	_hand.wechseln(da[platz])

func _lesen() -> void:
	eingabe.lauf = Input.get_vector("links", "rechts", "vor", "zurueck")
	eingabe.rennen = Input.is_action_pressed("rennen")
	eingabe.springen = Input.is_action_pressed("springen")
	var gefangen := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	eingabe.abzug = gefangen and Input.is_action_pressed("schiessen")
	eingabe.zielen = gefangen and Input.is_action_pressed("zielen")

# --- Ein Bild ---

func _process(delta: float) -> void:
	if _sitzung == null or _sitzung.angehalten or vorfuehrung:
		return
	delta = minf(delta, 0.1)
	_zeit += delta
	if bot:
		gier = eingabe.blick.x
		nick = clampf(eingabe.blick.y, -1.553, 1.553)
	else:
		_lesen()
	var wach := not benommen()
	var frei := wach and not gesperrt
	_laufen.tuerme = _sitzung.team.d.tuerme.size()
	_laufen.schritt(delta, eingabe.lauf if frei else Vector2.ZERO, gier, eingabe.rennen and eingabe.zielen == false, eingabe.springen and frei)
	zielt = move_toward(zielt, 1.0 if frei and eingabe.zielen else 0.0, delta * 5.5)
	var w := waffe()
	# Unter Spannung schwankt der Bogen leicht, die ruhige Hand hilft dagegen
	var schwank: float = deg_to_rad(Werte.WAFFEN[w.art].wackeln) * w.ladung * _sitzung.team.ruhe() * (0.5 if zielt > 0.5 else 1.0)
	var g := gier + sin(_zeit * 1.3) * schwank
	var n := nick + sin(_zeit * 1.9 + 1.0) * schwank
	kamera.stellen(delta, _laufen.ort, g, n, zielt, _hand.art, _einstellungen.werte.fov, _laufen.gang, _laufen.phase, not wach, _sitzung.phase == "bau", w.ladung)
	var blick := Vector2(wrapf(gier - _blick_vorher.x, -PI, PI), nick - _blick_vorher.y)
	_blick_vorher = Vector2(gier, nick)
	for k in _schuss.bedienen(delta, eingabe.abzug, frei and _hand.bereit(), zielt > 0.5, kamera, _sitzung, func(links: bool) -> Vector3: return _hand.muendung(kamera, links), kampfbild):
		_klingen(k, 0.0)
	_schuss.fliegen(delta, _sitzung, kampfbild)
	_hand.stellen(delta, w, _sitzung.team, smoothstep(0.0, 1.0, zielt), _laufen.gang, _laufen.phase, blick, _laufen.tempo.rotated(Vector3.UP, -gier), not wach)
	if not bot:
		_benutzen(delta, frei)
	_sitzung.lage(_laufen.ort, gier, nick, w.art, w.ladung, _laufen.gang)

# --- Stand, Glocke, Aufhelfen ---

func _benutzen(delta: float, frei: bool) -> void:
	var was := ""
	var nr := 0
	if frei:
		nr = _benommener_nachbar()
		if nr > 0:
			was = "aufhelfen"
		elif _nah(Orte.STAND, Orte.STAND_WEITE):
			was = "stand"
		elif _sitzung.phase == "pause" and _nah(Orte.GLOCKE, Orte.GLOCKE_WEITE):
			was = "glocke"
	if was != benutzbar:
		benutzbar = was
		benutzen_moeglich.emit(was)
	var druck := frei and Input.is_action_pressed("benutzen")
	if was == "aufhelfen" and druck:
		helfen = helfen + delta / Werte.AUFHELFEN if nr == _helfen_nr else 0.0
		_helfen_nr = nr
		if helfen >= 1.0:
			helfen = 0.0
			_sitzung.aufhelfen(nr)
	else:
		helfen = 0.0
		if druck and not _benutzen_vorher:
			if was == "stand":
				stand_oeffnen.emit()
			elif was == "glocke":
				_sitzung.glocke()
	_benutzen_vorher = druck

func _nah(ziel: Vector3, weite: float) -> bool:
	return Vector2(_laufen.ort.x - ziel.x, _laufen.ort.z - ziel.z).length() < weite

func _benommener_nachbar() -> int:
	for nr: int in _sitzung.spieler:
		if nr != _sitzung.ich and _sitzung.spieler[nr].benommen > 0.0 and _nah(_sitzung.spieler[nr].ort, Werte.AUFHELFEN_WEITE):
			return nr
	return 0

# --- Was mit einem passiert ---

func _ereignis(name: String, werte: Array) -> void:
	match name:
		"getroffen":
			if werte[0] == _sitzung.ich:
				kamera.schubs(Vector3(0.10, randf_range(-0.05, 0.05), randf_range(-0.12, 0.12)))
				_laufen.tempo += Vector3(randf_range(-1.5, 1.5), 0.0, 3.5)
				kamera.wackeln(0.8, 0.35)
				_klingen("getroffen", 0.0)
		"benommen":
			if werte[0] == _sitzung.ich:
				kamera.schubs(Vector3(0.18, 0.0, 0.2))
				kamera.wackeln(1.2, 0.5)
				_klingen("benommen", 0.0)
		"aufgeholfen":
			if _sitzung.ich in werte:
				_klingen("aufhelfen", 0.0)
		"gekauft":
			# Die neue Waffe will man sofort in der Hand haben
			if werte[0] == _sitzung.ich and str(werte[1]).begins_with("waffe:") and not bot:
				waffe_nehmen(_sitzung.team.d.waffen.find(str(werte[1]).get_slice(":", 1)))
		"hochbau", "durchbruch":
			_schuss.abraeumen(kampfbild)
			kamera.wackeln(1.0 if name == "durchbruch" else 0.6, 1.2)

func _abgefeuert(w: Waffe, ladung: float) -> void:
	_hand.geschossen(w, ladung, w.warten)
	if w.art == "pistole":
		kamera.schubs(Vector3(0.012, randf_range(-0.004, 0.004), randf_range(-0.006, 0.006)))
		kamera.rueckstoss(1.3, 0.007 * (-1.0 if w.linke_hand else 1.0))
	else:
		kamera.schubs(Vector3(0.006 * ladung, 0.0, 0.0))
		kamera.rueckstoss(1.9 * ladung, -0.006 * ladung)

func _gelandet(wucht: float) -> void:
	kamera.landung(wucht)
	_hand.gelandet(wucht)
	_klingen("landen", 0.0)

func _klingen(name: String, laut: float) -> void:
	if _klang:
		_klang.spiele(name, null, laut)
