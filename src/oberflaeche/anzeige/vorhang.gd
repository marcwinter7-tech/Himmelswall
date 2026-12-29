extends CanvasLayer
## Dunkler Vorhang beim Wechsel zwischen Titelbild und Partie, mit einer Zeile Text.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")

var _flaeche := ColorRect.new()
var _text: Label
var _tween: Tween

func _ready() -> void:
	layer = 40
	_flaeche.color = Color("#17131f")
	_flaeche.theme = Thema.thema()
	add_child(_flaeche)
	_flaeche.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text = Bauteile.titel("", 40, Thema.CREME)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_flaeche.add_child(_text)
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flaeche.modulate.a = 0.0
	hide()

## Zuziehen und warten, bis er wirklich zu sehen ist. Danach darf es ruckeln.
func zu(text: String) -> void:
	_text.text = text
	show()
	await _blenden(1.0, 0.25).finished
	await get_tree().process_frame
	await get_tree().process_frame

func auf() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_blenden(0.0, 0.6).tween_callback(hide)

func _blenden(ziel: float, dauer: float) -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_flaeche, "modulate:a", ziel, dauer)
	return _tween
