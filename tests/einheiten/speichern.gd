extends "res://tests/pruefung.gd"

const Spielstand := preload("res://src/speichern/spielstand.gd")

func _frisch() -> bool:
	# Nie in den echten Spielständen dieses Rechners herumwühlen
	ist(OS.get_environment("XDG_DATA_HOME") != "" or OS.get_name() != "Linux", "XDG_DATA_HOME muss gesetzt sein, am besten über tests/alle.sh")
	if not fehler.is_empty():
		return false
	for i in 3:
		Spielstand.loeschen(i)
	return true

func _voll() -> Dictionary:
	var d := Team.neu()
	d.merge({"stock": 3, "kampf_stock": 2, "welle": 3, "muenzen": 1234.56789012345, "schmiede": 7, "werkstatt": 2, "waffen": ["jagdbogen", "pistole"],
		"tuerme": [{"art": "schuetzenturm", "platz": 0}], "punkte": 6, "skills": {"zwei_finger": 1, "schnelle_finger": 2}, "neu_verteilt": 1, "anfuehrer": [1, 2],
		"stimmung": 0.85, "hinweise": ["spannen"], "spielzeit": 432.1}, true)
	d.statistik.besiegt = 88
	return d

func _schreiben(platz: int, text: String, ende := "") -> void:
	DirAccess.make_dir_recursive_absolute(Spielstand.ORDNER)
	var f := FileAccess.open(Spielstand.pfad(platz) + ende, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func test_rundreise() -> void:
	if not _frisch():
		return
	gleich(Spielstand.laden(0), {}, "leerer Platz")
	ist(Spielstand.speichern(0, _voll()), "speichern")
	var d := Spielstand.laden(0)
	gleich(d, _voll(), "genau dasselbe zurück")
	gleich([typeof(d.stock), typeof(d.muenzen), typeof(d.anfuehrer[0]), typeof(d.skills.zwei_finger), typeof(d.tuerme[0].platz), typeof(d.statistik.besiegt)],
		[TYPE_INT, TYPE_FLOAT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT], "ganze Zahlen sind wieder ganz")
	gleich(Spielstand.laden(1), {}, "andere Plätze bleiben leer")
	var p := Partie.new(d)
	p.beitreten(1, "Mia")
	laufen(p, 40.0)
	gleich([p.phase, p.team.d.kampf_stock, p.team.d.welle], ["pause", 2, 3], "nach dem Laden ist Ruhe, die Welle ist dieselbe")
	ist(naechste_welle(p), "damit lässt sich weiterspielen")
	ist(not Spielstand.speichern(3, _voll()) and not Spielstand.speichern(-1, _voll()), "nur drei Plätze")

func test_uebersicht_und_loeschen() -> void:
	if not _frisch():
		return
	Spielstand.speichern(1, _voll())
	var u := Spielstand.uebersicht()
	gleich(u.map(func(e: Dictionary) -> bool: return e.leer), [true, false, true], "welche leer sind")
	gleich(u[1].stock, 3, "Stockwerk")
	nahe(u[1].spielzeit, 432.1, "Spielzeit")
	ist(RegEx.create_from_string("^\\d\\d\\.\\d\\d\\.\\d{4}, \\d\\d:\\d\\d Uhr$").search(u[1].datum) != null, "Datum „%s“" % u[1].datum)
	Spielstand.speichern(1, _voll())
	Spielstand.loeschen(1)
	ist(Spielstand.uebersicht()[1].leer, "gelöscht, auch die Sicherheitskopie")

func test_kaputte_datei() -> void:
	if not _frisch():
		return
	var alt := _voll()
	alt.muenzen = 1.0
	Spielstand.speichern(0, alt)
	Spielstand.speichern(0, _voll())
	for muell: String in ["", "{\"version\":1,\"team\":{\"stock\":", "[1,2]", "null", "{\"version\":1}", "\u0000\u0001"]:
		_schreiben(0, muell)
		gleich(Spielstand.laden(0).get("muenzen"), 1.0, "Kopie statt „%s“" % muell.left(12))
		ist(Spielstand.hinweis != "", "und ein Hinweis dazu")
		ist(not Spielstand.uebersicht()[0].leer, "Platz gilt nicht als leer")
	# Speichern über eine kaputte Datei darf die gute Kopie nicht verdrängen
	ist(Spielstand.speichern(0, _voll()), "speichern über Kaputtes")
	_schreiben(0, "kaputt")
	gleich(Spielstand.laden(0).get("muenzen"), 1.0, "Kopie ist noch die gute")
	_schreiben(0, "kaputt", ".alt")
	gleich(Spielstand.laden(0), {}, "beides kaputt: leer statt Absturz")

func test_abgebrochen_beim_speichern() -> void:
	if not _frisch():
		return
	Spielstand.speichern(0, _voll())
	_schreiben(0, "{\"version\":1,\"te", ".neu")
	gleich(Spielstand.laden(0), _voll(), "halbe neue Datei stört nicht")
	Spielstand.speichern(0, _voll())
	DirAccess.rename_absolute(Spielstand.pfad(0), Spielstand.pfad(0) + ".neu")
	gleich(Spielstand.laden(0), _voll(), "zwischen den Umbenennungen abgebrochen")
	gleich(Spielstand.hinweis, "", "das ist kein Schaden")

func test_neuere_version() -> void:
	if not _frisch():
		return
	var text := JSON.stringify({"version": 99, "gespeichert": 1.8e9, "team": {"stock": 12, "spielzeit": 99.0, "zauberstein": 5}})
	_schreiben(2, text)
	gleich(Spielstand.laden(2), {}, "wird nicht geladen")
	ist(Spielstand.hinweis.contains("neueren Version"), "mit freundlichem Hinweis")
	ist(not Spielstand.speichern(2, _voll()), "wird nicht überschrieben")
	gleich(FileAccess.get_file_as_string(Spielstand.pfad(2)), text, "bleibt unberührt")
	var u: Dictionary = Spielstand.uebersicht()[2]
	gleich([u.leer, u.stock, u.gesperrt], [false, 12, true], "in der Übersicht als gesperrt zu sehen")

func test_alte_version() -> void:
	if not _frisch():
		return
	_schreiben(0, JSON.stringify({"version": 1, "team": {"stock": 2, "muenzen": 50}}))
	var d := Spielstand.laden(0)
	var soll := Team.neu()
	soll.stock = 2
	soll.muenzen = 50.0
	gleich(d, soll, "fehlende Felder kommen aus Team.neu()")
	var kette := {1: func(x: Dictionary) -> Dictionary: x.a = x.a * 10; return x, 2: func(x: Dictionary) -> Dictionary: x.b = x.a + 1; return x}
	gleich(Spielstand.umwandeln({"a": 1}, 1, 3, kette), {"a": 10, "b": 11}, "alle Schritte der Reihe nach")
	gleich(Spielstand.umwandeln({"a": 1}, 2, 3, kette), {"a": 1, "b": 2}, "nur die nötigen")
	gleich(Spielstand.umwandeln({"a": 1}, 3, 3, kette), {"a": 1}, "nichts zu tun")

## Ein Stand, wie ihn Version 0.1 mitten in ihrer 20-Sekunden-Pause geschrieben hat. Damals gab es den Hinweis "glocke".
func test_stand_aus_version_01() -> void:
	if not _frisch():
		return
	_schreiben(0, """{"version": 1, "gespeichert": 1798570000, "team": {"stock": 2, "kampf_stock": 2, "welle": 1, "folge": 0, "muenzen": 61.5, "schmiede": 5, "werkstatt": 0,
		"waffen": ["jagdbogen", "pistole"], "tuerme": [], "punkte": 3, "skills": {"zwei_finger": 1}, "neu_verteilt": 0, "anfuehrer": [1], "stimmung": 1.0, "abschnitt_fertig": false,
		"hinweise": ["spannen", "schwachstelle", "stand", "glocke"], "spielzeit": 311.4,
		"statistik": {"besiegt": 23, "verdient": 301.5, "wellen": 4, "durchbrueche": 0, "schuesse": 80, "treffer": 61, "schwach": 12, "kaeufe": 9}}}""")
	var d := Spielstand.laden(0)
	gleich([Spielstand.hinweis, d.stock, d.welle, d.muenzen, d.schmiede, d.statistik.wellen], ["", 2, 1, 61.5, 5, 4], "lädt ohne Verlust")
	ist(not "laeuten" in d.hinweise, "der neue Hinweis zur Glocke kommt noch einmal")
	var p := Partie.new(d)
	p.beitreten(1, "Mia")
	laufen(p, 60.0)
	gleich([p.phase, p.team.d.welle], ["pause", 1], "die alte Pause läuft nicht weiter")
	ist(naechste_welle(p), "erst die Glocke ruft die Welle")

func test_unsinn_wird_begrenzt() -> void:
	var d := Spielstand.bereinigen({"stock": 900.0, "kampf_stock": 5, "welle": -4, "muenzen": INF, "schmiede": -3, "stimmung": 9.0, "waffen": ["quatsch", "pistole", 7, "pistole"],
		"tuerme": [{"art": "schuetzenturm", "platz": 9}, {"art": "schuetzenturm"}, "x", {}], "punkte": 3, "skills": {"zwei_finger": 5, "gibts_nicht": 1, "splitterpfeil": -1},
		"anfuehrer": [1.0, 1, "zwei", 77], "hinweise": [1, "ok"], "statistik": "weg", "spielzeit": "lang", "abschnitt_fertig": 1})
	gleich([d.stock, d.kampf_stock, d.welle, d.muenzen, d.schmiede, d.stimmung], [3, 3, 0, 0.0, 0, 1.0], "Zahlen")
	gleich([d.waffen, d.tuerme, d.skills], [["jagdbogen", "pistole"], [{"art": "schuetzenturm", "platz": 0}], {"zwei_finger": 1}], "Besitz")
	gleich([d.anfuehrer, d.hinweise, d.statistik, d.spielzeit, d.abschnitt_fertig], [[1], ["ok"], Team.neu().statistik, 0.0, false], "Rest")
	gleich(Spielstand.bereinigen({"punkte": 1, "skills": {"zwei_finger": 1, "schnelle_finger": 3}}).skills, {}, "zu viele Skills: Punkte zurück statt geschenkt")
	gleich(Spielstand.bereinigen(Team.neu()), Team.neu(), "ein neuer Stand bleibt, wie er ist")
