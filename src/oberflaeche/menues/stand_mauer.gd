extends HBoxContainer
## Das Fach "Mauer": links die ganze Mauer mit allen 48 Stockwerken, rechts der nächste Ausbau und was er bringt.

signal will_kaufen(id: String)

const Werte := preload("res://src/daten/werte.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Kaufkarte := preload("res://src/oberflaeche/menues/kaufkarte.gd")
## Die acht Umgebungen aus dem Spielplan: [Name, letztes Stockwerk, Farbe]
const UMGEBUNGEN := [["Dorfrand", 6, "#7fb648"], ["Wipfelmeer", 12, "#d9a441"], ["Felsgrat", 18, "#a39a8d"], ["Wolkenmeer", 24, "#e79ab4"], ["Gewitterdach", 30, "#9a78d8"],
	["Polarlicht", 36, "#4fc9bd"], ["Trümmerring", 42, "#5a86e0"], ["Sternenriss", 48, "#b06af0"]]
const STOCKWERKE := 48

var _sitzung: Node
var karte: Kaufkarte
var _bild: Control
var _zeit := 0.0
var _werte: VBoxContainer

func einrichten(sitzung: Node, klang: Node) -> void:
	_sitzung = sitzung
	add_theme_constant_override("separation", 22)
	_bild = Control.new()
	_bild.custom_minimum_size = Vector2(790, 700)
	_bild.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bild.draw.connect(_mauer_malen)
	add_child(Bauteile.kasten("Feld", _bild))
	karte = Kaufkarte.new()
	karte.einrichten(klang)
	karte.zeilengroesse = 28
	karte.will_kaufen.connect(func(id: String) -> void: will_kaufen.emit(id))
	karte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_werte = Bauteile.spalte(4)
	var rechts := Bauteile.spalte(14, [karte, Bauteile.kasten("Feld", _werte)])
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(rechts)

func kaufbar() -> bool:
	return _sitzung.team.sperre("stockwerk") == ""

func auffrischen() -> void:
	var t: RefCounted = _sitzung.team
	var s: int = t.d.stock
	Bauteile.leeren(_werte)
	_werte.add_child(Kaufkarte.wertzeile("Mauerkraft jetzt", "%s / %s" % [Zahlen.kurz(ceilf(maxf(0.0, _sitzung.mauer))), Zahlen.kurz(t.mauer_max())], ""))
	_werte.add_child(Kaufkarte.wertzeile("Dorfstimmung (so viel Münzen gibt es)", Zahlen.prozent(t.d.stimmung), ""))
	_werte.add_child(Kaufkarte.wertzeile("Zwischen den Wellen", "wird alles repariert", ""))
	_werte.add_child(Kaufkarte.wertzeile("Nächste Welle", "erst, wenn jemand läutet", ""))
	_bild.queue_redraw()
	if t.d.abschnitt_fertig:
		karte.zeigen({"bild": Thema.symbol("mauer"), "name": "Fortsetzung folgt", "unter": "Stockwerk %d ist bezahlt" % (s + 1),
			"text": "Bis hierhin ist die Mauer fertig gebaut. Wie es weiter oben aussieht, kommt mit dem nächsten Update. Bis dahin könnt ihr hier weiterkämpfen und alles ausbauen."})
		return
	var letztes := s >= Werte.LETZTES_STOCKWERK
	var grund: String = t.sperre("stockwerk")
	var dazu := "" if _sitzung.spieler.size() < 2 else " Die Mehrheit muss zustimmen."
	if grund == "" and _sitzung.phase != "pause":
		grund = "Die Glocke hat geläutet. Gebaut wird nach dieser Welle." if _sitzung.phase == "vorlauf" else "Gebaut wird erst nach dieser Welle."
	karte.zeigen({"id": "stockwerk", "bild": Thema.symbol("mauer"), "name": "Stockwerk %d bauen" % (s + 1), "unter": "Ihr steht auf Stockwerk %d" % s,
		"text": ("Der höchste Punkt dieses Abschnitts. Von dort seht ihr, was als Nächstes kommt." if letztes else "Die Mauer schiebt sich mit euch obendrauf nach oben. Stärkere Brocken, aber auch mehr Münzen.") + dazu,
		"zeilen": [] if letztes else zugewinn(t, s + 1), "preis": t.preis("stockwerk"), "grund": grund})

## Was das Stockwerk n bringt, aus den Werten gelesen: [[Name, vorher, nachher], ...]
static func zugewinn(t: RefCounted, n: int) -> Array:
	var l: Dictionary = Werte.BROCKEN.laeufer
	var z := [["Mauerkraft", Zahlen.kurz(t.mauer_max(n - 1)), Zahlen.kurz(t.mauer_max(n))],
		["Münzen je Moosläufer", Zahlen.fein(l.muenzen * pow(Werte.WACHSTUM_MUENZEN, n - 2)), Zahlen.fein(l.muenzen * pow(Werte.WACHSTUM_MUENZEN, n - 1))],
		["Leben je Moosläufer", Zahlen.fein(l.leben * pow(Werte.WACHSTUM_LEBEN, n - 2)), Zahlen.fein(l.leben * pow(Werte.WACHSTUM_LEBEN, n - 1)), true]]
	for a: String in Werte.WAFFEN:
		if Werte.WAFFEN[a].ab_stock == n:
			z.append(["Neue Waffe", "", Werte.WAFFEN[a].name])
	for a: String in Werte.TUERME:
		if Werte.TUERME[a].ab_stock == n:
			z.append(["Neuer Turm", "", Werte.TUERME[a].name])
	if t.turm_plaetze(n) > t.turm_plaetze(n - 1):
		z.append(["Turmplätze", str(t.turm_plaetze(n - 1)), str(t.turm_plaetze(n))])
	for paar: Array in [["P", "panzerling"], ["W", "werfer"]]:
		if "".join(Werte.WELLEN[n]).contains(paar[0]) and not "".join(Werte.WELLEN[n - 1]).contains(paar[0]):
			z.append(["Neuer Brocken", "", Werte.BROCKEN[paar[1]].name, true])
	z.append(["Neuer Anführer", "", Werte.BROCKEN[Werte.ANFUEHRER[n]].name, true])
	return z

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_zeit += delta
		_bild.queue_redraw()

func _mauer_malen() -> void:
	var s: int = _sitzung.team.d.stock
	var g := _bild.size
	var h := (g.y - 44.0) / STOCKWERKE
	var x := maxf(150.0, (g.x - 560.0) * 0.5 + 150.0) # Pfeil, Mauer und Namen zusammen mittig
	var breit := 190.0
	var unten := g.y - 14.0
	# Der Riss ganz oben
	for i in 3:
		_bild.draw_texture_rect(Thema.bild("tafeln/schein"), Rect2(x - 40.0 + i * 20, -60.0, breit + 80.0 - i * 40, 150.0), false, Color(0.62, 0.4, 1.0, 0.28 + 0.06 * sin(_zeit * 2.0 + i)))
	_bild.draw_rect(Rect2(0, unten, g.x, 6.0), Color("#5f8f3c"))
	for n in range(1, STOCKWERKE + 1):
		var u: Array = UMGEBUNGEN[(n - 1) / 6]
		var farbe := Color(u[2])
		var r := Rect2(x, unten - h * n, breit, h)
		var da := n <= s
		if n == s + 1:
			var p := 0.5 + 0.5 * sin(_zeit * 4.0)
			_bild.draw_rect(r.grow_individual(-1, -1, -1, -1), Color(Thema.GOLD, 0.25 + 0.45 * p))
			_bild.draw_rect(r.grow(-1.0), Thema.GOLD, false, 2.0)
			continue
		_bild.draw_rect(r.grow_individual(0, -0.5, 0, -0.5), Color("#b9b0a2") if da else farbe.darkened(0.62))
		# Quader, jede zweite Reihe versetzt
		var fuge := Color("#6d6872") if da else farbe.darkened(0.78)
		var xx := x + (19.0 if n % 2 == 0 else 38.0)
		while xx < x + breit - 4.0:
			_bild.draw_line(Vector2(xx, r.position.y + 1.0), Vector2(xx, r.end.y - 1.0), fuge, 2.0)
			xx += 38.0
	for i in UMGEBUNGEN.size():
		var u: Array = UMGEBUNGEN[i]
		var von: int = u[1] - 5
		var y: float = unten - h * (u[1] - 3)
		var hier: bool = s >= von and s <= u[1]
		var f := Color(u[2])
		_bild.draw_line(Vector2(x + breit + 8.0, unten - h * (von - 1) - 3.0), Vector2(x + breit + 8.0, unten - h * u[1] + 3.0), f if hier else f.darkened(0.35), 4.0)
		_bild.draw_string(Thema.schrift_titel, Vector2(x + breit + 26.0, y + 4.0), u[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, f.lightened(0.3) if hier else Color(f.lightened(0.1), 0.75))
		_bild.draw_string(Thema.schrift, Vector2(x + breit + 26.0, y + 30.0), "Stockwerk %d bis %d" % [von, u[1]], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Thema.CREME if hier else Color(Thema.MATT, 0.75))
	# Pfeil links: hier steht ihr
	var hy := unten - h * s + h * 0.5
	_bild.draw_colored_polygon(PackedVector2Array([Vector2(x - 4.0, hy), Vector2(x - 24.0, hy - 13.0), Vector2(x - 24.0, hy + 13.0)]), Thema.GOLD)
	for i in 2:
		var t: String = ["Stockwerk %d" % s, "Ihr seid hier"][i]
		var f: Font = [Thema.schrift_fett, Thema.schrift][i]
		_bild.draw_string(f, Vector2(x - 150.0, hy - 6.0 + 24.0 * i), t, HORIZONTAL_ALIGNMENT_RIGHT, 118.0, 22 - i, Thema.GOLD if i == 0 else Thema.CREME)
