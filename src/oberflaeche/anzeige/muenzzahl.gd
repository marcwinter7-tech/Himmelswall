extends HBoxContainer
## Der Geldbeutel: Münze und Betrag. Zählt weich hoch, hüpft bei jeder Münze, die hineinfällt, und zeigt kurz, was dazukam oder wegging.
## Das Geld gehört dem Team schon vorher. Die Zahl wartet nur kurz, bis die erste Münze da ist.

const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")
const GRUPPE := "geldbeutel"
const GEDULD := 1.1 ## so lange wartet die Zahl höchstens auf fliegende Münzen
const ZETTEL := 1.3 ## so lange steht "+15" da

var bild: TextureRect
var dazu: Label ## "+15" oder "−24". Steht über der Zahl, oder der Besitzer hängt es selbst irgendwohin
var _zahl: Label
var _gezeigt := -1.0
var _zuletzt := 0.0
var _warten := 0.0
var _summe := 0.0
var _zettel := 0.0
var _farbe := 0.0 ## 1 direkt nach dem Bezahlen

## darueber: "+15" steht über der Zahl
func _init(groesse := 56, darueber := false) -> void:
	add_theme_constant_override("separation", 10 if groesse > 40 else 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bild = Bauteile.bild("muenze", groesse * 1.12)
	_zahl = Bauteile.titel("0", groesse, Thema.GOLD)
	add_child(bild)
	add_child(_zahl)
	dazu = Bauteile.titel("", int(groesse * 0.62), Thema.GOLD)
	dazu.modulate.a = 0.0
	if darueber:
		_zahl.add_child(dazu)
		dazu.position = Vector2(0.0, groesse * -0.55)
	add_to_group(GRUPPE)

## Eine Münze ist hineingefallen
func muenze_da() -> void:
	_warten = 0.0
	if is_visible_in_tree():
		Bewegung.huepfen(bild, 0.16)
		Bewegung.huepfen(_zahl, 0.05)

## Ohne Feier auf den echten Betrag springen, zum Beispiel wenn der Stand aufgeht
func gleich(betrag: float) -> void:
	_gezeigt = betrag
	_zuletzt = betrag
	_warten = 0.0
	_zettel = 0.0
	dazu.modulate.a = 0.0

## Jedes Bild: betrag ist das, was das Team wirklich hat
func zeigen(betrag: float, delta: float) -> void:
	if _gezeigt < 0.0:
		_gezeigt = betrag
		_zuletzt = betrag
	var mehr := betrag - _zuletzt
	_zuletzt = betrag
	if absf(mehr) >= 0.5:
		if mehr > 0.0:
			if _gezeigt >= betrag - mehr - 0.5 and _warten <= 0.0:
				_warten = GEDULD
		else:
			_warten = 0.0
			_farbe = 1.0
			Bewegung.quetschen(_zahl, 0.10)
			Bewegung.quetschen(bild, 0.07)
		_dazuschreiben(mehr)
	_warten -= delta
	if _warten <= 0.0 and absf(_gezeigt - betrag) < 0.05: # abgeschnitten wird nach unten, darum am Ende genau treffen
		_gezeigt = betrag
	elif _warten <= 0.0:
		_gezeigt = move_toward(lerpf(_gezeigt, betrag, 1.0 - exp(-delta * 9.0)), betrag, delta * 4.0)
	_gezeigt = minf(_gezeigt, betrag) if mehr < 0.0 and _gezeigt < betrag else _gezeigt
	_zahl.text = Zahlen.kurz(_gezeigt)
	_farbe = maxf(0.0, _farbe - delta * 2.6)
	_zahl.self_modulate = Color.WHITE.lerp(Color(1.0, 0.62, 0.5), _farbe * _farbe)
	if _zettel > 0.0:
		_zettel -= delta
		dazu.modulate.a = clampf(_zettel / 0.35, 0.0, 1.0)

## Viele kleine Beträge hintereinander werden zu einem
func _dazuschreiben(mehr: float) -> void:
	_summe = mehr if _zettel <= 0.0 or signf(_summe) != signf(mehr) else _summe + mehr
	_zettel = ZETTEL
	dazu.text = ("+" if _summe > 0.0 else "−") + Zahlen.kurz(maxf(1.0, absf(_summe) + 0.001))
	dazu.add_theme_color_override("font_color", Color("#ffe9a6") if _summe > 0.0 else Color("#ffb09a"))
	dazu.reset_size()
	Bewegung.auftauchen(dazu, 0.55)
