extends Control
## Grundlage aller Menüs: abgedunkelter Hintergrund, Holztafel in der Mitte, auf- und zugehen, Esc.

signal geschlossen

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")

var offen := false
var dunkel := 0.55 ## wie stark der Hintergrund abgedunkelt wird
var esc_schliesst := true
var tafel: PanelContainer
var inhalt: VBoxContainer
var _klang: Node
var _schatten: ColorRect
var _mitte: CenterContainer
var _tween: Tween

func _bauen(klang: Node, titel := "", breite := 0.0) -> void:
	_klang = klang
	theme = Thema.thema()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_schatten = ColorRect.new()
	_schatten.color = Color(0.06, 0.035, 0.09, dunkel)
	_schatten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_schatten)
	_schatten.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mitte = CenterContainer.new()
	_mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mitte)
	_mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inhalt = Bauteile.spalte(18)
	tafel = Bauteile.kasten("Tafel", inhalt)
	tafel.custom_minimum_size.x = breite
	_mitte.add_child(tafel)
	if titel != "":
		var t := Bauteile.titel(titel, 48)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inhalt.add_child(t)
	visible = false

func oeffnen() -> void:
	if offen:
		return
	offen = true
	visible = true
	Bauteile.ton(_klang, "menue_auf")
	_blenden(1.0, 0.16)
	_auffrischen()
	var erster := _erster_fokus()
	if erster:
		erster.grab_focus(true) # der Rahmen erscheint erst, wenn jemand die Tastatur benutzt

func schliessen() -> void:
	if not offen:
		return
	offen = false
	Bauteile.ton(_klang, "menue_zu")
	_blenden(0.0, 0.12)
	# Erst Bescheid geben, wenn die Taste losgelassen ist. Sonst öffnet derselbe Druck gleich wieder etwas.
	var bis := Time.get_ticks_msec() + 600
	while is_inside_tree() and Time.get_ticks_msec() < bis and (Input.is_action_pressed("benutzen") or Input.is_action_pressed("menue")):
		await get_tree().process_frame
	if not offen:
		geschlossen.emit()

func _blenden(ziel: float, dauer: float) -> void:
	if _tween:
		_tween.kill()
	if ziel > 0.0:
		modulate.a = 0.0
		_mitte.scale = Vector2(0.93, 0.93)
	_mitte.pivot_offset = get_viewport_rect().size * 0.5
	_tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(self, "modulate:a", ziel, dauer)
	if ziel > 0.0: # schnappt auf und federt kurz nach
		_tween.tween_property(_mitte, "scale", Vector2.ONE, dauer * 2.0).set_trans(Tween.TRANS_BACK)
	else:
		_tween.tween_property(_mitte, "scale", Vector2(0.96, 0.96), dauer).set_ease(Tween.EASE_IN)
	if ziel <= 0.0:
		_tween.chain().tween_callback(hide)

## Für abgeleitete Menüs: Werte neu einlesen
func _auffrischen() -> void:
	pass

func _erster_fokus() -> Control:
	return null

func _unhandled_input(e: InputEvent) -> void:
	if offen and esc_schliesst and (e.is_action_pressed("menue") or e.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		schliessen()
