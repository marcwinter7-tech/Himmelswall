extends VBoxContainer
## Leben des Anführers oben unter der Wellentafel. Ist er besiegt, bebt der Balken kurz und zerspringt.

const Werte := preload("res://src/daten/werte.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Balken := preload("res://src/oberflaeche/anzeige/balken.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Funken := preload("res://src/oberflaeche/anzeige/funken.gd")
const Brocken := preload("res://src/logik/brocken.gd")
const BEBEN := 0.26 ## so lange hält der leere Balken noch, danach zerspringt er

var _sitzung: Node
var _name: Label
var _balken: Balken
var _kopf: Control
var _id := -1
var _leben := 1.0
var _bricht := -1.0 ## Sekunden seit dem letzten Treffer, unter 0: nichts bricht

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	add_theme_constant_override("separation", -8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = Bauteile.titel("", 36, Color("#ffcf9a"))
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kopf = Bauteile.reihe(8, [Bauteile.bild("anfuehrer", 60.0), _name])
	_kopf.alignment = BoxContainer.ALIGNMENT_CENTER
	_balken = Balken.new(660.0, 36.0)
	_balken.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_kopf)
	add_child(_balken)
	visible = false
	sitzung.ereignis.connect(func(name: String, w: Array) -> void:
		if name == "besiegt" and w[0] == _id:
			_id = -1
			_bricht = 0.0 if is_visible_in_tree() else -1.0
		elif name in ["durchbruch", "hochbau"]:
			_ruhe()
	)
	visibility_changed.connect(func() -> void: # ein Menü ging auf: nicht später nachholen
		if _bricht >= 0.0 and not is_visible_in_tree():
			_bricht = -1.0
	)

func _ruhe() -> void:
	_bricht = -1.0
	modulate = Color.WHITE
	visible = false

func zeigen() -> void:
	var b: Brocken = null
	if _sitzung.phase == "welle":
		for k: Brocken in _sitzung.brocken.values():
			if k.ist_anfuehrer():
				b = k
				break
	if b == null:
		if _bricht >= 0.0:
			_brechen()
		else:
			_ruhe()
		return
	var anteil := b.leben / b.leben_max
	if b.id != _id:
		_id = b.id
		_bricht = -1.0
		modulate = Color.WHITE
		visible = true
		Bewegung.auftauchen(self, 0.5)
	elif anteil < _leben - 0.002: # jeder Treffer rüttelt am Balken, ein starker mehr
		Bewegung.schuetteln(_balken, clampf((_leben - anteil) * 90.0, 2.0, 12.0))
	_leben = anteil
	_name.text = Werte.BROCKEN[b.art].name
	_balken.anteil = anteil
	_balken.farbe = Thema.gefahr()

func _brechen() -> void:
	var vorher := _bricht
	_bricht += get_process_delta_time()
	_balken.anteil = 0.0
	if vorher < BEBEN and _bricht >= BEBEN:
		var funken := Funken.holen(self)
		var feld := _balken.get_global_rect()
		funken.zerbrechen(feld, 11, Color("#7a2a26"))
		funken.spruehen("licht", 10, feld.get_center(), feld.size.x * 0.4, 260.0, 16.0, 0.5, Funken.GOLD, 300.0)
		modulate.a = 0.0
	elif _bricht < BEBEN:
		Bewegung.schuetteln(_balken, 5.0 + 9.0 * _bricht / BEBEN)
		modulate = Color.WHITE.lerp(Color(1.9, 1.7, 1.3) if Bewegung.blitze else Color.WHITE, _bricht / BEBEN)
	if _bricht > 1.4:
		_ruhe()
