extends VBoxContainer
## Unten rechts: welche Waffe in der Hand liegt, ihre Schüsse und die andere Waffe daneben.

const Werte := preload("res://src/daten/werte.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Funken := preload("res://src/oberflaeche/anzeige/funken.gd")

var _sitzung: Node
var _name: Label
var _schuss: Label
var _patronen: Control
var _plaetze: HBoxContainer
var _wahl := []
var _stand := []

func einrichten(sitzung: Node) -> void:
	_sitzung = sitzung
	add_theme_constant_override("separation", 8)
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = Bauteile.titel("", 28)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_name.size_flags_horizontal = Control.SIZE_SHRINK_END
	_schuss = Bauteile.titel("", 52, Thema.CREME)
	_patronen = Control.new()
	_patronen.custom_minimum_size = Vector2(190, 44)
	_patronen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_patronen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_patronen.draw.connect(_patronen_malen)
	var r := Bauteile.reihe(12, [_patronen, _schuss])
	r.alignment = BoxContainer.ALIGNMENT_END
	_plaetze = Bauteile.reihe(8)
	_plaetze.alignment = BoxContainer.ALIGNMENT_END
	add_child(r)
	add_child(_name)
	add_child(_plaetze)

func zeigen(w: RefCounted) -> void:
	if w == null:
		return
	var voll: int = _sitzung.team.magazin(w.art)
	var laedt: float = 1.0 - w.laden_rest / maxf(w.laden_dauer, 0.01) if w.laden_rest > 0.0 else -1.0
	var neu := [w.art, w.kugeln, voll, snappedf(laedt, 0.02)]
	if neu != _stand:
		if not _stand.is_empty() and _stand[0] == w.art and voll > 0:
			if w.kugeln < _stand[1]:
				Bewegung.quetschen(_schuss, 0.05)
			elif _stand[3] >= 0.0 and laedt < 0.0: # fertig nachgeladen
				Bewegung.huepfen(_schuss, 0.14)
				Bewegung.huepfen(_patronen, 0.06)
		_stand = neu
		_name.text = Werte.WAFFEN[w.art].name
		_schuss.visible = voll > 0
		_patronen.visible = voll > 0
		_schuss.text = str(w.kugeln)
		_schuss.add_theme_color_override("font_color", Thema.gefahr() if w.kugeln <= 2 else Thema.CREME)
		_patronen.queue_redraw()
	var wahl: Array = [w.art] + _sitzung.team.d.waffen
	if wahl != _wahl:
		var bisher := _wahl.slice(1)
		_wahl = wahl
		_plaetze_bauen(w.art, bisher)

## bisher: Waffen, die schon dastanden. Was neu ist, ploppt auf.
func _plaetze_bauen(art: String, bisher: Array) -> void:
	Bauteile.leeren(_plaetze)
	var da: Array = _sitzung.team.d.waffen
	_plaetze.visible = da.size() > 1
	for i in da.size():
		var an: bool = da[i] == art
		var g := {"id": da[i], "bereich": Werte.WAFFEN[da[i]].familie}
		var b := Bauteile.bild_aus(Thema.gruppen_symbol(g), 48.0)
		var k := Bauteile.kasten("Schild", b)
		k.custom_minimum_size = Vector2(92, 74)
		k.modulate = Color.WHITE if an else Color(0.8, 0.8, 0.85, 0.55)
		var nr := Bauteile.text(str(i + 1), 20, Thema.GOLD if an else Thema.MATT, true)
		Bauteile.umranden(nr, 6)
		nr.position = Vector2(8, 2)
		var halter := Control.new()
		halter.custom_minimum_size = k.custom_minimum_size
		halter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halter.add_child(k)
		halter.add_child(nr)
		_plaetze.add_child(halter)
		if an:
			Bewegung.huepfen(halter, 0.10)
		if not bisher.is_empty() and not da[i] in bisher:
			Bewegung.auftauchen(halter, 0.2)
			_neu_feiern.call_deferred(halter)

## Erst nach dem Anordnen steht fest, wo der Platz ist
func _neu_feiern(halter: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(halter) and halter.is_visible_in_tree():
		var funken := Funken.holen(self)
		funken.ring(Funken.mitte(halter), 110.0, Thema.GOLD, 0.5, 9.0)
		funken.spruehen("stern", 10, Funken.mitte(halter), 30.0, 380.0, 24.0, 0.8)

## Eine Patrone je Schuss, leere bleiben als dunkle Umrisse stehen. Beim Nachladen füllen sie sich der Reihe nach.
func _patronen_malen() -> void:
	if _stand.is_empty() or _stand[2] <= 0:
		return
	var voll: int = _stand[2]
	var laedt: float = _stand[3]
	var da: float = laedt * voll if laedt >= 0.0 else float(_stand[1])
	var breit := minf(22.0, _patronen.size.x / voll)
	for i in voll:
		var x := _patronen.size.x - (i + 1) * breit
		var r := Rect2(x + 2.0, 4.0, breit - 5.0, 36.0)
		var an := i < da
		_huelse(r.grow(2.5), Thema.UMRISS)
		_huelse(r, (Color("#8d7f8a") if laedt >= 0.0 else Thema.MESSING) if an else Color("#3b2c3a"))
		if an:
			_patronen.draw_rect(Rect2(r.position + Vector2(2.0, 12.0), Vector2(3.0, 20.0)), Color(1, 1, 1, 0.45))

func _huelse(r: Rect2, f: Color) -> void:
	var p := PackedVector2Array([Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + 10.0)])
	for i in 7:
		var w := PI + PI * i / 6.0
		p.append(Vector2(r.get_center().x + cos(w) * r.size.x * 0.5, r.position.y + 10.0 + sin(w) * 10.0))
	p.append(r.end)
	_patronen.draw_colored_polygon(p, f)
