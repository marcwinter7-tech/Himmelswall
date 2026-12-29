extends RefCounted
## Malt die Sternenkarte: Himmel, Linien, Knoten, Namen. Was wo liegt, sagt sternenlage.gd, was gilt, sagt das Team.

const Skilltree := preload("res://src/daten/skilltree.gd")
const Werte := preload("res://src/daten/werte.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Lage := preload("res://src/oberflaeche/menues/sternenlage.gd")
const GROESSE := {"dorf": 92.0, "nabe": 46.0, "anker": 42.0, "skill": 36.0}
const SCHRIFT := 25.0 ## Schriftgröße bei Zoom 1
enum {SCHLAEFT, ZU, KAUFBAR, HAT}

var lage := Lage.holen()
var stand := {} ## Kennung: [Zustand, Anteil gekaufter Stufen]
var nur_kaufbar := false
var groessen := {} ## Kennung: Vielfaches der Größe, solange ein Stern gerade springt
var _namen := {} ## Kennung: [Zeilen, Schriftgröße bei Zoom 1]
var _zufall := {}

func _init() -> void:
	for id: String in lage.knoten:
		_zufall[id] = float(hash(id) % 1000) / 1000.0
		_namen[id] = _umbrechen(_name(lage.knoten[id]), lage.knoten[id].breite)

func _name(k: Dictionary) -> String:
	match k.art:
		"skill": return Skilltree.skill(k.id).name
		"anker": return Skilltree.gruppen()[k.gruppe].name
		"nabe": return Skilltree.BEREICHE[k.bereich]
	return ""

## Höchstens zwei Zeilen. Passt ein Wort nicht, wird die Schrift kleiner.
static func _umbrechen(text: String, breit: float) -> Array:
	var f := Thema.schrift_fett
	var mass := func(t: String) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(SCHRIFT)).x
	var beste := [text]
	var weite: float = mass.call(text)
	var worte := text.split(" ")
	if weite > breit:
		for i in range(1, worte.size()):
			var a := " ".join(worte.slice(0, i))
			var b := " ".join(worte.slice(i))
			var w := maxf(mass.call(a), mass.call(b))
			if w < weite:
				weite = w
				beste = [a, b]
	return [beste, SCHRIFT * minf(1.0, breit / maxf(weite, 1.0))]

## Rechteck des Namens in Kartenmaß, für die Prüfung auf Überlappung
func namensfeld(id: String) -> Rect2:
	var k: Dictionary = lage.knoten[id]
	var n: Array = _namen[id]
	var b := 0.0
	for t: String in n[0]:
		b = maxf(b, Thema.schrift_fett.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(n[1])).x)
	return Rect2(k.ort.x - b * 0.5, k.ort.y + GROESSE[k.art] + 5.0, b, n[1] * 1.08 * n[0].size())

func auffrischen(team: RefCounted) -> void:
	for id: String in lage.knoten:
		var k: Dictionary = lage.knoten[id]
		match k.art:
			"skill":
				var s := Skilltree.skill(id)
				var st: int = team.stufe(id)
				var z := SCHLAEFT
				if s.aktiv:
					z = KAUFBAR if team.skill_sperre(id) == "" else (HAT if st > 0 else ZU)
				stand[id] = [z, float(st) / s.stufen]
			"anker": stand[id] = [_anker(team, k), 1.0 if team.besitzt_gruppe(k.gruppe) else 0.0]
			"nabe":
				var wach := Skilltree.skills().values().any(func(s: Dictionary) -> bool: return s.bereich == k.bereich and s.aktiv)
				stand[id] = [HAT if wach else SCHLAEFT, 1.0]
			_: stand[id] = [HAT, 1.0]

static func _anker(team: RefCounted, k: Dictionary) -> int:
	if team.besitzt_gruppe(k.gruppe):
		return HAT
	var turm: bool = k.bereich == "tuerme"
	var werte: Dictionary = Werte.TUERME if turm else Werte.WAFFEN
	if not werte.has(k.gruppe) or werte[k.gruppe].ab_stock > int(team.d.stock):
		return SCHLAEFT
	return KAUFBAR if team.sperre(("turm:" if turm else "waffe:") + str(k.gruppe)) == "" else ZU

func _farbe(k: Dictionary) -> Color:
	return Thema.BEREICH.get(k.bereich, Thema.GOLD)

## c: worauf gemalt wird, ab: Verschiebung, zoom, zeit, gewaehlt: Kennung oder ""
func malen(c: Control, ab: Vector2, zoom: float, zeit: float, gewaehlt: String) -> void:
	_himmel(c, ab, zoom)
	var sicht := Rect2(Vector2.ZERO, c.size).grow(90.0 * zoom + 30.0)
	for b: Array in lage.bogen:
		_bogen(c, b, ab, zoom, gewaehlt)
	var kreis := PackedVector2Array()
	for i in 121:
		kreis.append(ab + Lage.dehnen(Vector2.from_angle(TAU * i / 120.0) * lage.ring) * zoom)
	c.draw_polyline(kreis, Color(Thema.BEREICH.verbindungen, 0.16), 2.0, true)
	for l: Array in lage.linien:
		_linie(c, l, ab, zoom, zeit)
	for id: String in lage.knoten:
		var p: Vector2 = ab + lage.knoten[id].ort * zoom
		if sicht.has_point(p):
			_knoten(c, lage.knoten[id], p, zoom, zeit, id == gewaehlt)
	for id: String in lage.knoten:
		var p: Vector2 = ab + lage.knoten[id].ort * zoom
		if sicht.has_point(p):
			_beschriften(c, id, p, zoom, id == gewaehlt)

func _himmel(c: Control, ab: Vector2, zoom: float) -> void:
	var t := Thema.bild("sternenhimmel")
	var m := lerpf(0.75, 1.15, clampf(zoom, 0.0, 1.2))
	var lauf := (ab - c.size * 0.5) * 0.28
	c.draw_texture_rect_region(t, Rect2(Vector2.ZERO, c.size), Rect2((-lauf - c.size * 0.5) / m, c.size / m))
	var schein := Thema.bild("tafeln/schein")
	for b: String in lage.mitte:
		var wach: bool = stand["nabe:" + b][0] == HAT
		for r: float in [560.0, 1500.0]:
			var g := r * 1.15 * zoom
			var p := ab + Lage._ort(r, lage.mitte[b]) * zoom
			var f := Color(Thema.BEREICH[b], (0.20 if r < 1000.0 else 0.10) if wach else 0.055)
			c.draw_texture_rect(schein, Rect2(p - Vector2(g, g), Vector2(g, g) * 2.0), false, f)
	var d := 380.0 * zoom
	c.draw_texture_rect(schein, Rect2(ab - Vector2(d, d), Vector2(d, d) * 2.0), false, Color(1.0, 0.78, 0.36, 0.6))

func _bogen(c: Control, b: Array, ab: Vector2, zoom: float, gewaehlt: String) -> void:
	var an: bool = gewaehlt == b[0] or gewaehlt == "nabe:" + str(b[1])
	var p: PackedVector2Array = b[2] * Transform2D(0.0, Vector2.ONE)
	for i in p.size():
		p[i] = ab + p[i] * zoom
	c.draw_polyline(p, Color(Thema.BEREICH[b[1]], 0.85 if an else 0.13), 3.0 if an else 1.6, true)

func _linie(c: Control, l: Array, ab: Vector2, zoom: float, zeit: float) -> void:
	var a: Dictionary = lage.knoten[l[0]]
	var b: Dictionary = lage.knoten[l[1]]
	var p: Vector2 = ab + a.ort * zoom
	var q: Vector2 = ab + b.ort * zoom
	if not Rect2(Vector2.ZERO, c.size).grow(20.0).intersects(Rect2(p, Vector2.ZERO).expand(q).grow(2.0)):
		return
	var za: int = stand[l[0]][0]
	var zb: int = stand[l[1]][0]
	var f := _farbe(b)
	var dick := maxf(1.4, 7.0 * zoom)
	var leise := 0.35 if nur_kaufbar else 1.0
	if zb == SCHLAEFT:
		c.draw_line(p, q, Color(f.lerp(Color("#6d6390"), 0.5), 0.38 * leise), maxf(1.2, dick * 0.5), true)
		return
	c.draw_line(p, q, Color(Thema.UMRISS, 0.8 * leise), dick + 3.0 * zoom, true)
	c.draw_line(p, q, Color(f.darkened(0.45), 0.9 * leise), dick, true)
	var voll: float = stand[l[1]][1]
	if b.art == "nabe" or voll > 0.0:
		c.draw_line(p, p.lerp(q, 1.0 if b.art == "nabe" else maxf(voll, 0.35)), Color(f.lightened(0.25), leise), dick * 0.8, true)
	elif zb == KAUFBAR and (za == HAT or stand[l[0]][1] > 0.0):
		# Ein Funke läuft zum Kaufbaren hin
		var t := fmod(zeit * 0.55 + _zufall[l[1]], 1.0)
		var r := 26.0 * zoom + 3.0
		c.draw_texture_rect(Thema.bild("tafeln/schein"), Rect2(p.lerp(q, t) - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, sin(t * PI)))

func _knoten(c: Control, k: Dictionary, p: Vector2, zoom: float, zeit: float, gewaehlt: bool) -> void:
	var z: int = stand[k.id][0]
	var voll: float = stand[k.id][1]
	var r: float = GROESSE[k.art] * zoom * float(groessen.get(k.id, 1.0))
	var f := _farbe(k)
	var schein := Thema.bild("tafeln/schein")
	var still: bool = nur_kaufbar and z != KAUFBAR and k.art != "dorf"
	var a := 0.22 if still else 1.0
	if r < 13.0 and k.art != "dorf":
		_fern(c, p, z, f, zeit, a, k)
		return
	if k.art == "dorf":
		_scheibe(c, Thema.symbol("dorf"), p + Vector2(0, -4.0 * zoom), r * 0.92, Color.WHITE)
		return
	if z == SCHLAEFT:
		var funkel := pow(0.5 + 0.5 * sin(zeit * (0.6 + _zufall[k.id]) + _zufall[k.id] * TAU), 6.0)
		_scheibe(c, Thema.bild("tafeln/fassung_dunkel"), p, r * 0.94, Color(1, 1, 1, 0.8 * a))
		if r > 7.0:
			_scheibe(c, _symbol(k, true), p, r * 0.52, Color(f.lerp(Color("#574e78"), 0.62), 0.85 * a))
		var g := (0.45 + 0.4 * funkel) * maxf(r, 7.0)
		c.draw_texture_rect(schein, Rect2(p - Vector2(g, g) + Vector2(r, -r) * 0.5, Vector2(g, g) * 2.0), false, Color(f.lightened(0.4), (0.25 + 0.55 * funkel) * a))
		return
	var puls := 0.5 + 0.5 * sin(zeit * 3.6 + _zufall[k.id])
	if z == KAUFBAR:
		var g := r * (2.1 + 0.35 * puls)
		c.draw_texture_rect(schein, Rect2(p - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(Thema.GOLD, 0.65 + 0.35 * puls))
		r *= 1.0 + 0.06 * puls
	elif z == HAT:
		var g := r * 2.3
		c.draw_texture_rect(schein, Rect2(p - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(f.lightened(0.2), 0.75 * a))
	_scheibe(c, Thema.bild("tafeln/fassung"), p, r, Color(1, 1, 1, a))
	var kern := f.darkened(0.12) if z == HAT or voll > 0.0 else f.darkened(0.62)
	_scheibe(c, Thema.bild("tafeln/kern"), p, r, Color(kern, a))
	_scheibe(c, _symbol(k, false), p, r * 0.56, Color(1, 1, 1, a) if z != ZU or voll > 0.0 or k.art == "nabe" else Color(0.72, 0.66, 0.72, a))
	if k.art == "skill":
		_stufen(c, Skilltree.skill(k.id).stufen, roundi(voll * Skilltree.skill(k.id).stufen), p, r, a)
	if gewaehlt:
		c.draw_arc(p, r + 6.0, 0.0, TAU, 48, Color.WHITE, 3.0, true)

## Ganz herausgezoomt ist jeder Knoten ein Stern in der Farbe seines Astes
func _fern(c: Control, p: Vector2, z: int, f: Color, zeit: float, a: float, k: Dictionary) -> void:
	var schein := Thema.bild("tafeln/schein")
	var funkel := 0.5 + 0.5 * sin(zeit * (0.8 + _zufall[k.id]) + _zufall[k.id] * TAU)
	var wach := z != SCHLAEFT
	var g := (17.0 + 4.0 * funkel) if wach else (8.0 + 6.0 * pow(funkel, 5.0))
	c.draw_texture_rect(schein, Rect2(p - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(Thema.GOLD if z == KAUFBAR else f, (0.95 if wach else 0.6) * a))
	var kern := 5.0 if k.art != "skill" else 3.8
	c.draw_circle(p, kern + 1.6, Color(Thema.UMRISS, a), true, -1.0, true)
	c.draw_circle(p, kern, Color(f.lightened(0.35) if wach else f.lerp(Color("#5b5480"), 0.45), a), true, -1.0, true)

func _symbol(k: Dictionary, dunkel: bool) -> Texture2D:
	match k.art:
		"skill":
			var eigen := Thema.symbol(k.id)
			return eigen if eigen else Thema.symbol(k.bereich)
		"anker":
			var g: Dictionary = Skilltree.gruppen()[k.gruppe]
			return Thema.umriss(g) if dunkel else Thema.gruppen_symbol(g)
	return Thema.symbol(k.bereich)

static func _scheibe(c: Control, t: Texture2D, p: Vector2, r: float, f: Color) -> void:
	c.draw_texture_rect(t, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, f)

## Kleine Perlen am unteren Rand: eine je Stufe
func _stufen(c: Control, alle: int, hat: int, p: Vector2, r: float, a: float) -> void:
	if alle < 2 or r < 14.0:
		return
	for i in alle:
		var w := PI * 0.5 - (i - (alle - 1) * 0.5) * 0.42
		var q := p + Vector2.from_angle(w) * r * 0.86
		c.draw_circle(q, r * 0.17, Color(Thema.UMRISS, a), true, -1.0, true)
		c.draw_circle(q, r * 0.115, Color(Thema.TUERKIS if i < hat else Color("#4d3f4c"), a), true, -1.0, true)

func _beschriften(c: Control, id: String, p: Vector2, zoom: float, gewaehlt: bool) -> void:
	var k: Dictionary = lage.knoten[id]
	var z: int = stand[id][0]
	var n: Array = _namen[id]
	var g: float = n[1] * zoom
	# Weit weg bleiben nur die Namen der Äste, in fester Größe, damit man sich zurechtfindet
	if k.art == "nabe" and zoom < 0.5:
		if zoom < 0.34:
			_astname(c, k, zoom)
			return
		g = maxf(g, 15.0)
	if g < 11.0 or (z == SCHLAEFT and k.art != "nabe" and zoom < 0.62) or (nur_kaufbar and z != KAUFBAR):
		return
	var f := Thema.schrift_fett
	var farbe := Thema.CREME
	if z == SCHLAEFT:
		farbe = Color("#9d92bb")
	elif k.art == "nabe":
		farbe = _farbe(k).lightened(0.35)
	elif z == KAUFBAR:
		farbe = Thema.GOLD.lightened(0.25)
	elif z == ZU:
		farbe = Color("#cfc0c0")
	if gewaehlt:
		farbe = Color.WHITE
	var y: float = p.y + (GROESSE[k.art] + 5.0) * zoom + g * 0.86
	for t: String in n[0]:
		var b := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(g)).x
		var o := Vector2(p.x - b * 0.5, y)
		c.draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(g), maxi(4, roundi(g * 0.32)), Color(Thema.UMRISS, 0.95))
		c.draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(g), farbe)
		y += g * 1.08

## Ganz herausgezoomt steht der Name groß am Ende des Astes auf einem dunklen Schild
func _astname(c: Control, k: Dictionary, zoom: float) -> void:
	var f := Thema.schrift_titel
	var t: String = Skilltree.BEREICHE[k.bereich]
	var p: Vector2 = c.get_meta("ab") + Lage._ort(lage.tief[k.bereich] + 260.0, lage.mitte[k.bereich]) * zoom
	var b := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var feld := Rect2(p - Vector2(b * 0.5 + 14.0, 21.0), Vector2(b + 28.0, 42.0))
	c.draw_style_box(Thema.rahmen("schild"), feld.grow(4.0))
	c.draw_string(f, Vector2(p.x - b * 0.5, p.y + 10.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, _farbe(k).lightened(0.3))
