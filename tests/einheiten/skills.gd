extends "res://tests/pruefung.gd"
## Der Skilltree als Datenbestand und jeder der 17 wachen Skills mit seiner Wirkung in den echten Regeln

const Skilltree := preload("res://src/daten/skilltree.gd")
const Waffe := preload("res://src/logik/waffe.gd")
const ALLES := ["jagdbogen", "pistole"]

func test_daten() -> void:
	var roh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Skilltree.DATEI))
	gleich(roh.skills.size(), 200, "Zahl der Skills")
	gleich(Skilltree.skills().size(), 200, "keine doppelten Kennungen")
	gleich(roh.gruppen.size(), Skilltree.gruppen().size(), "keine doppelten Gruppen")
	var kosten := 0
	var wach := []
	for s: Dictionary in Skilltree.skills().values():
		kosten += s.kosten * s.stufen
		if s.aktiv:
			wach.append(s.id)
		ist(Skilltree.BEREICHE.has(s.bereich), "%s hat einen bekannten Bereich" % s.id)
		if s.bereich == "verbindungen" or s.bereich in Skilltree.HAUPTAESTE:
			continue
		ist(Skilltree.gruppen().has(s.gruppe), "%s hängt an einer bekannten Gruppe" % s.id)
	gleich(kosten, 526, "Punkte insgesamt")
	gleich(wach.size(), 17, "wache Skills")
	for id: String in wach:
		ist(Werte.SKILL.has(id) or id == "adleraugen", "%s hat Werte" % id)
		ist(has_method("test_" + id), "%s hat einen eigenen Test" % id)

func _mit(skills: Dictionary, mehr := {}) -> Partie:
	var d := {"skills": skills, "waffen": ALLES.duplicate(), "stock": 2, "kampf_stock": 2, "punkte": 50}
	d.merge(mehr, true)
	var p := partie(1, d)
	leere_welle(p)
	return p

## Schüsse in "sekunden" bei gehaltenem Abzug, der Bogen wird bei voller Spannung losgelassen
func _schuesse(waffe: String, team: Team, sekunden: float) -> Array:
	var w := Waffe.new(waffe, team)
	var alle := []
	for i in int(sekunden * 100.0):
		alle.append_array(w.schritt(0.01, not (waffe == "jagdbogen" and w.ladung >= 1.0), team))
	return alle

func test_schnelle_finger() -> void:
	var ohne := _mit({}).team
	var mit := _mit({"schnelle_finger": 3}).team
	nahe(mit.takt("pistole"), ohne.takt("pistole") / 1.15, "Pistole 15 % schneller")
	ist(_schuesse("jagdbogen", mit, 60.0).size() >= _schuesse("jagdbogen", ohne, 60.0).size() * 1.12, "Bogen schneller")

func test_ruhige_hand() -> void:
	var ohne := _mit({}).team
	var mit := _mit({"ruhige_hand": 3}).team
	for w: String in ALLES:
		nahe(Waffe.streuung(w, 1.0, false, mit), Waffe.streuung(w, 1.0, false, ohne) * 0.64, "%s streut 36 %% weniger" % w)

func test_volles_magazin() -> void:
	gleich([0, 1, 2, 3].map(func(n: int) -> int: return _mit({"volles_magazin": n}).team.magazin("pistole")), [8, 9, 10, 11], "Schuss je Stufe")
	gleich(_mit({"volles_magazin": 3, "groessere_trommel": 1}).team.magazin("pistole"), 16, "mit größerer Trommel")

func test_groessere_trommel() -> void:
	var p := _mit({"groessere_trommel": 1})
	gleich(p.team.magazin("pistole"), 12, "Magazin")
	var w := Waffe.new("pistole", p.team)
	var n := 0
	while w.laden_rest <= 0.0:
		n += w.schritt(0.01, true, p.team).size()
	gleich(n, 12, "Schuss bis zum Nachladen")

func test_beidhaendig() -> void:
	var p := _mit({"beidhaendig": 1})
	nahe(p.team.takt("pistole"), 1.0 / 3.0 * 0.82, "Takt")
	var w := Waffe.new("pistole", p.team)
	w.schritt(0.01, true, p.team)
	var erste := w.linke_hand
	w.warten = 0.0
	w.schritt(0.01, true, p.team)
	ist(erste != w.linke_hand, "die Hände wechseln sich ab")

func test_zwei_finger() -> void:
	var p := _mit({"zwei_finger": 1})
	var s := _schuesse("jagdbogen", p.team, 2.0)
	gleich(s.size() % 2, 0, "Pfeile kommen paarweise")
	ist(s.size() >= 2 and s[0].seite == -s[1].seite and s[0].seite != 0.0, "nebeneinander")
	var b := brocken(p, "laeufer")
	nahe(p.treffer_schaden(b, "jagdbogen", 1.0, false, false, 40.0), 12.0 * 0.56, "Schaden je Pfeil")

func test_zittern_verboten() -> void:
	var p := _mit({"zittern_verboten": 1})
	gleich(Waffe.flug("jagdbogen", 1.0, p.team)[1], 0.0, "voll gespannt fällt der Pfeil nicht")
	gleich(Waffe.streuung("jagdbogen", 1.0, false, p.team), 0.0, "und streut nicht")
	ist(Waffe.flug("jagdbogen", 0.6, p.team)[1] > 0.0, "halb gespannt fällt er")

func test_splitterpfeil() -> void:
	var p := _mit({"splitterpfeil": 1})
	var b := brocken(p, "laeufer", -40.0, 0.0)
	var neben := brocken(p, "laeufer", -40.0, 3.0)
	var fern := brocken(p, "laeufer", -40.0, 20.0)
	p.treffer(1, b.id, "jagdbogen", 1.0, false, false, 40.0, b.mitte())
	nahe(100000.0 - neben.leben, 12.0 * 0.2, "Splitter trifft den Nachbarn", 0.01)
	gleich(fern.leben, 100000.0, "aber nicht weit weg")

func test_querschlaeger() -> void:
	var p := _mit({"querschlaeger": 1})
	var b := brocken(p, "laeufer", -40.0, 0.0)
	var neben := brocken(p, "laeufer", -40.0, 6.0)
	p.treffer(1, b.id, "pistole", 1.0, false, false, 40.0, b.mitte())
	nahe(100000.0 - neben.leben, 7.0 * 0.35, "zweites Ziel", 0.01)
	gleich(ereignisse("querschlaeger").size(), 1, "wird gemeldet")
	p.treffer(1, b.id, "jagdbogen", 1.0, false, false, 40.0, b.mitte())
	gleich(ereignisse("querschlaeger").size(), 1, "nicht mit dem Bogen")

func test_adleraugen() -> void:
	var p := _mit({"adleraugen": 1}, {"tuerme": [{"art": "schuetzenturm", "platz": 0}]})
	brocken(p, "panzerling", -90.0)
	var nah := brocken(p, "laeufer", -50.0)
	laufen(p, 8.0)
	var s := ereignisse("turmschuss")
	ist(s.size() >= 6, "Turm schießt")
	ist(s.all(func(w: Array) -> bool: return w[2]), "nie daneben")
	ist(s.all(func(w: Array) -> bool: return w[1] == nah.id), "immer auf den nächsten")

func test_pfeilhagel() -> void:
	var p := _mit({"pfeilhagel": 1}, {"tuerme": [{"art": "schuetzenturm", "platz": 0}]})
	brocken(p, "panzerling", -120.0)
	laufen(p, 22.0)
	var s := ereignisse("turmschuss")
	var salven := s.filter(func(w: Array) -> bool: return w[4]).size()
	ist(salven >= 5 and salven % 5 == 0, "Salven aus fünf Pfeilen, waren %d" % salven)
	ist(absf(float(s.size() - salven) / (salven / 5.0) - 9.5) < 1.6, "jeder zehnte Schuss")

func test_dicke_luft() -> void:
	nahe(_mit({"dicke_luft": 3}).team.explosion_radius(4.0), 4.0 * 1.24, "Radius")
	var p := _mit({"dicke_luft": 3})
	p._explosion(Vector3(0, -20, -40), 4.0, 1.0, 1)
	nahe(ereignisse("explosion")[0][1], 4.96, "gemeldeter Radius")

func test_brandsatz() -> void:
	var p := _mit({"brandsatz": 1})
	var b := brocken(p, "panzerling")
	p._explosion(b.mitte(), 4.0, 0.0, 1)
	gleich(ereignisse("brennt").size(), 1, "brennt")
	var vorher: float = b.leben
	laufen(p, 6.0)
	nahe(vorher - b.leben, 4.0 * 1.6, "Feuerschaden", 0.2)

func test_wucht() -> void:
	var p := _mit({"wucht": 1})
	var b := brocken(p, "laeufer", -40.0)
	p._explosion(b.mitte(), 4.0, 0.0, 1)
	laufen(p, 0.4)
	nahe(b.z, -45.0, "5 Meter zurück", 0.3)
	var a := brocken(p, "anfuehrer1", -40.0)
	p._explosion(a.mitte(), 4.0, 0.0, 1)
	laufen(p, 0.4)
	ist(a.z > -40.0, "Anführer lassen sich nicht schieben")

func test_gute_schule() -> void:
	var p := _mit({"gute_schule": 3}, {"tuerme": [{"art": "schuetzenturm", "platz": 0}]})
	nahe(p.team.turm_schaden("schuetzenturm"), 3.7 * 1.15, "Turmschaden")
	brocken(p, "laeufer", -60.0)
	laufen(p, 8.0)
	var s := ereignisse("schaden").filter(func(w: Array) -> bool: return w[2] == "turm")
	ist(not s.is_empty(), "Turm trifft")
	for w: Array in s:
		nahe(w[1], 3.7 * 1.15, "echter Turmtreffer")

func test_flinke_maurer() -> void:
	var p := _mit({"flinke_maurer": 1})
	brocken(p, "laeufer", -100.0)
	p.mauer = 50.0
	laufen(p, 5.0)
	nahe(p.mauer, 50.0 + p.team.mauer_max() * 0.008 * 5.0, "Mauer heilt", 0.1)
	p.mauer = p.team.mauer_max()
	laufen(p, 1.0)
	nahe(p.mauer, p.team.mauer_max(), "nie über voll")

func test_sparfuchs() -> void:
	var t := _mit({"sparfuchs": 3}).team
	nahe(t.preis("turm:schuetzenturm"), roundf(55.0 * 0.85), "Turm")
	nahe(t.preis("werkstatt"), roundf(12.0 * 0.85), "Werkstatt")
	nahe(t.preis("schmiede"), 14.0, "Schmiede bleibt")
