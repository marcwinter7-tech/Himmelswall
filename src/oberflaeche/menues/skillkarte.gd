extends PanelContainer
## Kärtchen auf der Sternenkarte: was ein Skill, eine Waffe, ein Ruf oder ein Turm ist und bringt.

const Skilltree := preload("res://src/daten/skilltree.gd")
const Werte := preload("res://src/daten/werte.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const Kaufkarte := preload("res://src/oberflaeche/menues/kaufkarte.gd")
const Skilltext := preload("res://src/oberflaeche/menues/skilltext.gd")
const BREITE := 456.0

func _init() -> void:
	theme_type_variation = "Karte"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = BREITE
	visible = false

func zeigen(k: Dictionary, team: RefCounted) -> void:
	Bauteile.leeren(self)
	var s := Bauteile.spalte(8)
	add_child(s)
	match k.art:
		"skill": _skill(s, Skilltree.skill(k.id), team)
		"anker": _anker(s, Skilltree.gruppen()[k.gruppe], team)
		"nabe": _nabe(s, k.bereich, team)
		_: _dorf(s, team)
	for c in s.get_children():
		if c is Control:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	reset_size()

func _kopf(s: Node, bild: Texture2D, name: String, unter: String, farbe: Color, dunkel := false) -> void:
	var b := Bauteile.bild_aus(bild, 64.0)
	if dunkel:
		b.modulate = Color("#6f6478")
	var t := Bauteile.titel(name, 30)
	var u := Bauteile.text(unter, 21, farbe, true)
	s.add_child(Bauteile.reihe(14, [b, Bauteile.spalte(0, [t, u])]))

func _absatz(s: Node, text: String, farbe := Thema.CREME, groesse := 23) -> void:
	var a := Bauteile.absatz(text, groesse, farbe)
	a.custom_minimum_size.x = BREITE - 40.0
	s.add_child(a)

func _skill(s: Node, d: Dictionary, team: RefCounted) -> void:
	var g: Dictionary = Skilltree.gruppen().get(d.gruppe, {})
	var ort: String = Skilltree.BEREICHE[d.bereich]
	if g.has("ab_stock") and d.gruppe != d.bereich:
		ort += " · " + str(g.name)
	elif d.bereich == "verbindungen" and d.verbindet.size() == 2:
		ort += " · %s und %s" % [Skilltree.BEREICHE[d.verbindet[0]], Skilltree.BEREICHE[d.verbindet[1]]]
	var eigen := Thema.symbol(d.id)
	_kopf(s, eigen if eigen else Thema.symbol(d.bereich), d.name, ort, Thema.BEREICH[d.bereich], not d.aktiv)
	_absatz(s, Skilltext.beschreibung(d))
	if d.aktiv:
		for z: Array in Skilltext.zeilen(d.id, team):
			s.add_child(Kaufkarte.wertzeile(z[0], z[1], z[2], 23))
	s.add_child(Bauteile.strich())
	var st: int = team.stufe(d.id)
	var kosten := Bauteile.text("%d %s" % [d.kosten, "Punkt" if d.kosten == 1 else "Punkte"], 24, Thema.TUERKIS, true)
	var r := Bauteile.reihe(8, [Bauteile.bild("skillpunkt", 32.0), kosten, Bauteile.dehner()])
	if d.stufen > 1:
		r.add_child(Bauteile.text("Stufe %d von %d" % [st, d.stufen], 23, Thema.CREME))
	elif st > 0:
		r.add_child(Bauteile.text("gelernt", 23, Thema.gut(), true))
	s.add_child(r)
	var grund: String = team.skill_sperre(d.id)
	if grund == "":
		_absatz(s, "Klick zum Lernen", Thema.GOLD)
	elif st < d.stufen:
		_absatz(s, grund, Thema.MATT, 22)

func _anker(s: Node, g: Dictionary, team: RefCounted) -> void:
	var turm: bool = g.bereich == "tuerme"
	var werte: Dictionary = Werte.TUERME if turm else Werte.WAFFEN
	var kennung := ("turm:" if turm else "waffe:") + str(g.id)
	var spaeter: bool = not werte.has(g.id) or g.ab_stock > int(team.d.stock)
	_kopf(s, Thema.umriss(g) if spaeter else Thema.gruppen_symbol(g), g.name, "%s · ab Stockwerk %d" % [Skilltree.BEREICHE[g.bereich], g.ab_stock], Thema.BEREICH[g.bereich], spaeter)
	if spaeter:
		_absatz(s, "Schläft noch. Baut die Mauer bis Stockwerk %d, dann erwacht dieser Ast." % g.ab_stock)
		return
	_absatz(s, werte[g.id].kurz)
	if team.besitzt_gruppe(g.id):
		_absatz(s, "Steht auf eurer Mauer." if turm else "Gehört euch.", Thema.gut())
		return
	s.add_child(Bauteile.strich())
	s.add_child(Bauteile.reihe(8, [Bauteile.bild("muenze", 32.0), Bauteile.text(Zahlen.kurz(team.preis(kennung)), 24, Thema.GOLD, true)]))
	var grund: String = team.sperre(kennung)
	_absatz(s, "Klick zum Kaufen" if grund == "" else grund, Thema.GOLD if grund == "" else Thema.MATT)

func _nabe(s: Node, b: String, team: RefCounted) -> void:
	var alle := 0
	var hat := 0
	for d: Dictionary in Skilltree.skills().values():
		if d.bereich == b:
			alle += 1
			hat += int(team.hat(d.id))
	_kopf(s, Thema.symbol(b), Skilltree.BEREICHE[b], "%d von %d Skills" % [hat, alle], Thema.BEREICH[b])
	if b in Skilltree.HAUPTAESTE:
		_absatz(s, "Gilt immer, egal welche Waffe ihr tragt. Je mehr Punkte hier stecken, desto mehr Reihen öffnen sich: ab %d, %d und %d Punkten." % [Skilltree.REIHE_AB[2], Skilltree.REIHE_AB[3], Skilltree.REIHE_AB[4]])
		_absatz(s, "Bisher ausgegeben: %d" % team.punkte_ausgegeben(b), Thema.MATT)
	else:
		_absatz(s, "Jeder Zweig erwacht, sobald euch gehört, was an seinem Anfang steht.")

func _dorf(s: Node, team: RefCounted) -> void:
	_kopf(s, Thema.symbol("dorf"), "Euer Dorf", "Hier fängt alles an", Thema.GOLD)
	_absatz(s, "Bisher %d Punkte ausgegeben. Es gibt %d Skills, und mit jeder Höhe erwachen mehr." % [team.punkte_ausgegeben(), Skilltree.skills().size()])
