extends VBoxContainer
## Rechts am Rand: wer was gekauft hat, wer wem geholfen hat, wer kommt und geht.

const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const HOECHSTENS := 5
const DAUER := 5.0

var _sitzung: Node
var _einstellungen: RefCounted
var _zettel := [] ## [Kasten, Restzeit]

func einrichten(sitzung: Node, einstellungen: RefCounted) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	Bewegung.folgen(einstellungen)
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sitzung.ereignis.connect(_ereignis)
	for s: Array in [["spieler_kommt", " ist auf die Mauer gestiegen"], ["spieler_geht", " ist gegangen"]]:
		if sitzung.has_signal(s[0]):
			sitzung.connect(s[0], func(nr: int) -> void: melden(nr, str(s[1])))
	if sitzung.has_signal("meldung"):
		sitzung.connect("meldung", func(text: String) -> void: melden(0, text))

func _ereignis(name: String, w: Array) -> void:
	match name:
		"gekauft": melden(w[0], (" hast %s " if _ich(w[0]) else " hat %s ") % Bauteile.kaufname(w[1], _sitzung.team) + ("gelernt" if str(w[1]).begins_with("skill:") else "gekauft"))
		"glocke":
			if not _ich(w[0]):
				melden(w[0], " hat die Glocke geläutet")
		"neu_verteilt": melden(w[0], " hast den Skilltree geleert" if _ich(w[0]) else " hat den Skilltree geleert")
		"aufgeholfen": melden(w[0], (" hast %s aufgeholfen" if _ich(w[0]) else " hat %s aufgeholfen") % ("dir" if w[1] == _sitzung.ich else str(_sitzung.spieler.get(w[1], {}).get("name", "jemandem"))))
		"benommen":
			if w[0] != _sitzung.ich:
				melden(w[0], " ist benommen!")

func _ich(nr: int) -> bool:
	return nr == _sitzung.ich and _sitzung.spieler.size() < 2

## nr = 0: Meldung ohne Namen davor
func melden(nr: int, text: String) -> void:
	var r := Bauteile.reihe(0)
	if nr > 0:
		r.add_child(Bauteile.text(Bauteile.spielername(nr, _sitzung), 24, Bauteile.spielerfarbe(_einstellungen, nr, _sitzung), true))
	r.add_child(Bauteile.text(text, 24))
	var k := Bauteile.kasten("Schild", r)
	k.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(k)
	k.modulate.a = 0.0
	_zettel.append([k, DAUER])
	Bewegung.rutschen(k, Vector2(150.0, 0.0))
	if _zettel.size() > HOECHSTENS:
		_abnehmen(_zettel[0])

## Zettel weg, die anderen rutschen weich nach oben
func _abnehmen(z: Array) -> void:
	var weg: Control = z[0]
	var hoch := weg.size.y + get_theme_constant("separation")
	for andere: Array in _zettel.slice(_zettel.find(z) + 1):
		if andere[1] < DAUER: # der neueste kommt gerade erst herein
			Bewegung.rutschen(andere[0], Vector2(0.0, hoch))
	_zettel.erase(z)
	remove_child(weg)
	weg.queue_free()

func zeigen(delta: float) -> void:
	for z: Array in _zettel.duplicate():
		z[1] -= delta
		var k: Control = z[0]
		if z[1] <= 0.0:
			_abnehmen(z)
			continue
		k.modulate.a = minf(minf(1.0, z[1] / 0.6), (DAUER - z[1]) / 0.15)
