extends Node
## Lässt ein Bedienteil weich nachfedern: hüpfen, eindrücken, schütteln, hereinrutschen.
## Nur fürs Auge: Klickfläche, Anordnung und der Zeitpunkt des Klicks bleiben, wie sie sind.
## Aufruf immer über die Kurzbefehle, zum Beispiel Bewegung.huepfen(knopf, 0.2).

const Feder := preload("res://src/oberflaeche/anzeige/feder.gd")
const KENNUNG := "_bewegung"
const DRUEBER := 1.035

static var wackeln := true ## Einstellung "Kamera wackelt bei Treffern"
static var blitze := true ## Einstellung "Helle Blitze"
static var sparsam := false ## niedrige Grafik: weniger Teilchen
static var _einstellungen: RefCounted
static var _letzter_blitz := -10000

var _teil: Control
var _groesse := Feder.new(1.0, 420.0, 0.38)
var _quetsch := Feder.new(0.0, 520.0, 0.34) ## über 0 breit und flach, unter 0 schmal und hoch
var _dreh := Feder.new(0.0, 460.0, 0.22)
var _x := Feder.new(0.0, 520.0, 0.30)
var _y := Feder.new(0.0, 380.0, 0.55)
var _warten := 0.0
var _danach: Callable

# --- Einstellungen ---

## Merkt sich "wackeln", "blitze" und die Grafikstufe und folgt ihnen von da an
static func folgen(einstellungen: RefCounted) -> void:
	if einstellungen == null or einstellungen == _einstellungen:
		return
	_einstellungen = einstellungen
	einstellungen.geaendert.connect(func(_name: String) -> void: _lesen())
	_lesen()

static func _lesen() -> void:
	wackeln = _einstellungen.werte.wackeln
	blitze = _einstellungen.werte.blitze
	sparsam = int(_einstellungen.werte.grafik) == 0

## Wie hell es jetzt aufblitzen darf, 0 bis 1. Nie mehr als drei helle Blitze je Sekunde, auch wenn jemand sehr schnell kauft.
static func blitz() -> float:
	if not blitze:
		return 0.0
	var jetzt := Time.get_ticks_msec()
	if jetzt - _letzter_blitz < 340:
		return 0.18
	_letzter_blitz = jetzt
	return 1.0

# --- Kurzbefehle ---

static func an(c: Control) -> Node:
	if c.has_meta(KENNUNG):
		return c.get_meta(KENNUNG)
	var b := new()
	b._teil = c
	c.set_meta(KENNUNG, b)
	c.add_child(b, false, Node.INTERNAL_MODE_BACK)
	c.offset_transform_visual_only = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	c.offset_transform_enabled = true
	return b

## Kurz größer werden und ausfedern. 0,1 ist ein Nicken, 0,5 ein Sprung.
static func huepfen(c: Control, staerke := 0.2, verzug := 0.0) -> void:
	var b := an(c)
	b._dann(verzug, func() -> void:
		b._groesse.stoss(staerke * 30.0, staerke * 30.0)
		b._quetsch.stoss(-staerke * 9.0, staerke * 9.0))

## Platt gedrückt werden wie ein Kissen und zurückspringen
static func quetschen(c: Control, staerke := 0.1) -> void:
	var b := an(c)
	b._quetsch.stoss(staerke * 34.0, staerke * 34.0)
	b._wach()

## Kopfschütteln: Das geht nicht.
static func schuetteln(c: Control, weit := 10.0) -> void:
	if not wackeln:
		return
	var b := an(c)
	b._x.stoss(weit * 34.0, weit * 34.0)
	b._wach()

## Kurz schief hängen und auspendeln, Winkel in Grad
static func kippen(c: Control, grad := 4.0) -> void:
	if not wackeln:
		return
	var b := an(c)
	b._dreh.stoss(deg_to_rad(grad) * 30.0, deg_to_rad(grad) * 30.0)
	b._wach()

## Von da herüberrutschen, wo das Teil gerade noch war
static func rutschen(c: Control, von: Vector2) -> void:
	var b := an(c)
	b._x.wert = clampf(b._x.wert + von.x, -absf(von.x) - 60.0, absf(von.x) + 60.0)
	b._y.wert = clampf(b._y.wert + von.y, -absf(von.y) - 160.0, absf(von.y) + 160.0)
	b._wach()

## Aus klein aufploppen
static func auftauchen(c: Control, von := 0.6) -> void:
	var b := an(c)
	b._groesse.wert = von
	b._groesse.tempo = 0.0
	b._wach()

## Knopf: Maus darüber hebt ihn an, Drücken quetscht ihn, Loslassen lässt ihn zurückspringen
static func knopf(k: BaseButton) -> void:
	k.mouse_entered.connect(func() -> void:
		if not k.disabled:
			var b := an(k)
			b._groesse.ziel = DRUEBER
			b._wach())
	k.mouse_exited.connect(func() -> void:
		if k.has_meta(KENNUNG):
			var b := an(k)
			b._groesse.ziel = 1.0
			b._wach())
	k.button_down.connect(func() -> void: quetschen(k, 0.085))
	k.button_up.connect(func() -> void: huepfen(k, 0.05))

# --- Rechnen ---

func _dann(verzug: float, was: Callable) -> void:
	if verzug <= 0.0:
		was.call()
	else:
		if _danach.is_valid():
			_danach.call() # der vorige Sprung wartet noch: jetzt gleich, nichts geht verloren
		_danach = was
		_warten = verzug
	_wach()

func _wach() -> void:
	set_process(true)

func _process(delta: float) -> void:
	if _danach.is_valid():
		_warten -= delta
		if _warten <= 0.0:
			var was := _danach
			_danach = Callable()
			was.call()
	var g := _groesse.schritt(delta)
	var q := clampf(_quetsch.schritt(delta), -0.3, 0.3)
	_teil.offset_transform_scale = Vector2(g + q, g - q).max(Vector2(0.05, 0.05))
	_teil.offset_transform_rotation = _dreh.schritt(delta)
	_teil.offset_transform_position = Vector2(_x.schritt(delta), _y.schritt(delta))
	if _danach.is_valid() or not (_groesse.ruht() and _quetsch.ruht() and _dreh.ruht() and _x.ruht(0.05) and _y.ruht(0.05)):
		return
	for f: Feder in [_groesse, _quetsch, _dreh, _x, _y]:
		f.beruhigen()
	_teil.offset_transform_scale = Vector2.ONE * _groesse.wert
	_teil.offset_transform_rotation = 0.0
	_teil.offset_transform_position = Vector2.ZERO
	set_process(false)
