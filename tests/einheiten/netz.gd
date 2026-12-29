extends "res://tests/pruefung.gd"
## Gastgeber und Mitspieler im selben Programm über echte Netzpakete: Begrüßung, Ablehnung, Abgleich, Störer

const Sitzung := preload("res://src/netz/sitzung.gd")
const Verbindung := preload("res://src/netz/verbindung.gd")
const Botschaft := preload("res://src/netz/botschaft.gd")
const Schnappschuss := preload("res://src/netz/schnappschuss.gd")
const Portfreigabe := preload("res://src/netz/portfreigabe.gd")
const Version := preload("res://src/update/version.gd")

static var _naechster := Verbindung.gewaehlter_port() + 100
var _port := 0
var _offen: Array[Node] = []
var _grund := {} ## Sitzung: warum getrennt
var _meldungen := []

func _neu() -> Sitzung:
	var s := Sitzung.new()
	s.port = _port
	s.router_fragen = false
	baum.root.add_child(s)
	s.getrennt.connect(func(g: String) -> void: _grund[s] = g)
	s.meldung.connect(func(t: String) -> void: _meldungen.append(t))
	_offen.append(s)
	return s

func _gastgeber(aenderung := {}) -> Sitzung:
	_naechster += 1
	_port = _naechster
	var d := Team.neu()
	d.merge(aenderung, true)
	var h := _neu()
	ist(h.gastgeben(d, "Mia", 0), "Port offen")
	return h

func _gast(name := "Ben", farbe := 1) -> Sitzung:
	var g := _neu()
	g.beitreten("127.0.0.1", name, farbe)
	return g

## Wartet, bis die Bedingung stimmt, höchstens "sekunden" echte Zeit
func _bis(bedingung: Callable, sekunden := 5.0) -> bool:
	var ende := Time.get_ticks_msec() + int(sekunden * 1000.0)
	while not bedingung.call():
		if Time.get_ticks_msec() > ende:
			return false
		await baum.process_frame
	return true

func _drin(g: Sitzung) -> bool:
	return await _bis(func() -> bool: return g.spieler.has(g.ich) and g.ich > 1)

func _ende() -> void:
	for s in _offen:
		s.beenden()
		s.queue_free()
	await baum.process_frame

func test_beitreten_und_abgleich() -> void:
	var h := _gastgeber({"muenzen": 333.0, "stock": 2, "waffen": ["jagdbogen", "pistole"], "hinweise": ["alt"]})
	ist(h.allein and h.gastgeber, "Gastgeber wartet allein")
	var kommt := []
	h.spieler_kommt.connect(func(nr: int) -> void: kommt.append(nr))
	h._partie.welle_starten()
	await _bis(func() -> bool: return h.brocken.size() >= 1)
	h._partie.brocken[0].leben -= 5.0
	var g := _gast()
	ist(await _drin(g), "beigetreten mitten in der Welle")
	gleich([g.ich, g.gastgeber, g.allein, h.allein], [2, false, false, false], "Rollen")
	gleich(kommt, [2], "Gastgeber erfährt es")
	gleich([g.spieler[1].name, h.spieler[2].name, g.spieler[2].farbe], ["Mia", "Ben", 1], "Namen und Farbe")
	gleich([g.team.d.muenzen, g.team.d.waffen, g.hoehe()], [333.0, ["jagdbogen", "pistole"], 23.0], "Stand des Teams")
	gleich([g.team.d.hinweise, h.team.d.hinweise], [[], ["alt"]], "Hinweise gehören jedem Rechner selbst")
	gleich([g.phase, g.brocken.keys()], ["welle", h.brocken.keys()], "laufende Welle")
	nahe(g.brocken.values()[0].leben, h.brocken.values()[0].leben, "angeschlagener Brocken")
	ist(not g.brocken.values()[0] in h.brocken.values(), "eine eigene Kopie")
	# Kauf durch den Mitspieler
	var gehoert := []
	g.ereignis.connect(func(n: String, w: Array) -> void: gehoert.append([n, w, g.team.d.schmiede]))
	g.kaufen("schmiede")
	ist(await _bis(func() -> bool: return g.team.d.schmiede == 1), "Kauf kommt zurück")
	ist(["gekauft", [2, "schmiede"], 1] in gehoert, "Ereignis kommt mit schon neuem Stand")
	gleich([h.team.d.schmiede, h.team.d.muenzen, g.team.d.muenzen], [1, 319.0, 319.0], "überall bezahlt")
	g.kaufen("waffe:pistole")
	ist(await _bis(func() -> bool: return gehoert.any(func(e: Array) -> bool: return e[0] == "geht_nicht" and e[1] == [2, "Gehört euch schon."])), "Absage mit Grund")
	# Treffer durch den Mitspieler
	var b: RefCounted = g.brocken.values()[0]
	var vorher: float = h.brocken[b.id].leben
	g.geschossen("jagdbogen", Vector3(0, 1.7, 1), Vector3(0, 0, -90), 9.0, 1.0)
	g.treffer(b.id, "jagdbogen", 1.0, false, false, 90.0, b.mitte())
	ist(await _bis(func() -> bool: return h.spieler[2].schaden > 0.0 and g.spieler[2].schuesse == 1), "Treffer zählt")
	nahe(h.brocken[b.id].leben, vorher - 13.2, "Schaden mit Schmiede", 0.01)
	nahe(b.leben, vorher - 13.2, "auch in der Kopie", 0.01)
	await _ende()

func test_brocken_laufen_gleich() -> void:
	var h := _gastgeber()
	var g := _gast()
	await _drin(g)
	h._partie.welle_starten()
	await _bis(func() -> bool: return g.brocken.size() >= 1)
	var weiteste := 0.0
	var ruck := 0.0
	var alt := {}
	var bis_dann := Time.get_ticks_msec() + 3500
	while Time.get_ticks_msec() < bis_dann:
		await baum.process_frame
		for id: int in g.brocken:
			if h.brocken.has(id):
				weiteste = maxf(weiteste, g.brocken[id].ort.distance_to(h.brocken[id].ort))
				if alt.has(id):
					ruck = maxf(ruck, alt[id] - g.brocken[id].z)
				alt[id] = g.brocken[id].z
	ist(weiteste < 0.8, "Abstand zum Gastgeber höchstens %.2f m" % weiteste)
	ist(ruck < 0.05, "läuft nie rückwärts, höchstens %.3f m" % ruck)
	# Stehende bleiben stehen
	var b: RefCounted = h._partie.brocken[0]
	b.z = b.stand_z()
	await _bis(func() -> bool: return g.brocken[b.id].steht and absf(g.brocken[b.id].z - b.z) < 0.05)
	var z: float = g.brocken[b.id].z
	for i in 20:
		await baum.process_frame
	nahe(g.brocken[b.id].z, z, "steht still", 0.03)
	# Durchbruch: die Kopie rennt mit
	h._partie.mauer = 0.0
	ist(await _bis(func() -> bool: return g.phase == "durchbruch" and g.brocken[b.id].z > 1.0), "Kopie rennt durchs Loch")
	await _ende()

func test_lage_und_schuesse_der_anderen() -> void:
	var h := _gastgeber()
	var g := _gast()
	var c := _gast("Cem", 2)
	await _drin(g)
	await _drin(c)
	var schuesse := []
	c.schuss.connect(func(nr: int, w: String, _o: Vector3, _t: Vector3, _f: float, l: float) -> void: schuesse.append([nr, w, l]))
	g.schuss.connect(func(nr: int, _w: String, _o: Vector3, _t: Vector3, _f: float, _l: float) -> void: schuesse.append(["eigener", nr]))
	g.geschossen("jagdbogen", Vector3(0, 1.7, 1), Vector3(0, 0, -90), 9.0, 1.0)
	var fertig := func() -> bool:
		g.lage(Vector3(5, 0, 3), 3.1, -0.4, "jagdbogen", 0.5, 7.0)
		var s: Dictionary = c.spieler[g.ich]
		return s.ort.distance_to(Vector3(5, 0, 3)) < 0.01 and absf(angle_difference(s.gier, 3.1)) < 0.01 and absf(s.nick + 0.4) < 0.01 and absf(s.ladung - 0.5) < 0.01 and absf(s.gang - 7.0) < 0.01
	ist(await _bis(fertig), "Lage kommt beim Dritten an")
	nahe(h.spieler[g.ich].ort.x, 5.0, "und beim Gastgeber", 0.05)
	nahe(h._partie.spieler[g.ich].ort.x, 5.0, "und in den Regeln", 0.05)
	gleich(schuesse, [[g.ich, "jagdbogen", 1.0]], "Schuss sehen nur die anderen")
	await _ende()

func test_namen_farben_voll() -> void:
	var h := _gastgeber()
	var a := _gast("mia", 0)
	await _drin(a)
	var b := _gast("[b]Mia\n", 0)
	await _drin(b)
	var c := _gast("   ", 99)
	await _drin(c)
	gleich([h.spieler[2].name, h.spieler[3].name, h.spieler[4].name], ["mia 2", "bMia", "Gast"], "Namen eindeutig und sauber")
	var farben := h.spieler.values().map(func(s: Dictionary) -> int: return s.farbe)
	farben.sort()
	gleich(farben, [0, 1, 2, 3], "jede Farbe einmal")
	var d := _gast("Dora", 1)
	ist(await _bis(func() -> bool: return _grund.has(d)), "Fünfter wird abgewiesen")
	ist(_grund.get(d, "").contains("voll"), "mit Grund: %s" % _grund.get(d))
	ist(_meldungen.size() == 1 and _meldungen[0].contains("Dora"), "Gastgeber erfährt es: %s" % [_meldungen])
	gleich(h.spieler.size(), 4, "die vier bleiben")
	# Einer geht mitten in der Welle: Brocken werden überall leichter. Dann ist Platz
	h._partie.welle_starten()
	await _bis(func() -> bool: return c.brocken.size() >= 1)
	var voll: float = c.brocken.values()[0].leben_max
	var geht := []
	h.spieler_geht.connect(func(nr: int) -> void: geht.append([nr, h.spieler.has(nr)]))
	a.beenden()
	ist(await _bis(func() -> bool: return h.spieler.size() == 3 and not c.spieler.has(2)), "alle merken, dass er ging")
	nahe(c.brocken.values()[0].leben_max, voll * 2.6 / 3.4, "leichter für drei", 0.01)
	gleich(geht, [[2, true]], "beim Signal ist er noch nachzulesen")
	var e := _gast("Eda", 0)
	ist(await _drin(e), "der Platz ist wieder frei")
	gleich(e.ich, 2, "dieselbe Nummer")
	await _ende()

func test_version_passt_nicht() -> void:
	var h := _gastgeber()
	for x: Array in [[-1, "Starte dein Spiel neu", "alte Version"], [1, "Bitte ihn", "neue Version"]]:
		var g := _neu()
		g.beitreten("127.0.0.1", "Tom", 0)
		g._gast._hallo.nr = Version.lesen().nr + x[0]
		ist(await _bis(func() -> bool: return _grund.has(g)), "abgewiesen")
		ist(_grund.get(g, "").contains(x[1]), "beim Gast: %s" % _grund.get(g))
		ist(_meldungen.back().contains(x[2]) and _meldungen.back().contains("Tom"), "beim Gastgeber: %s" % _meldungen.back())
	gleich(h.spieler.size(), 1, "niemand kam dazu")
	await _ende()

func test_gastgeber_weg_und_niemand_da() -> void:
	var h := _gastgeber()
	var g := _gast()
	await _drin(g)
	h.beenden()
	ist(await _bis(func() -> bool: return _grund.has(g)), "Mitspieler merkt es sofort")
	ist(_grund.get(g, "").contains("beendet"), "Grund: %s" % _grund.get(g))
	var leer := _neu()
	leer.port = _port + 50
	leer.beitreten("127.0.0.1", "Ben", 0)
	leer._gast._seit -= 9500 # die Wartezeit abkürzen
	ist(await _bis(func() -> bool: return _grund.has(leer)), "niemand da")
	ist(_grund.get(leer, "").contains("antwortet niemand"), "Grund: %s" % _grund.get(leer))
	var quatsch := _neu()
	quatsch.beitreten("das ist keine adresse", "Ben", 0)
	ist(await _bis(func() -> bool: return _grund.has(quatsch)), "Unsinn als Adresse")
	var doppelt := _neu()
	var zweiter := _gastgeber()
	doppelt.port = zweiter.port
	ist(not doppelt.gastgeben({}, "X", 0), "belegter Port wird gemeldet")
	gleich(doppelt.spieler, {}, "und nichts gestartet")
	await _ende()

func test_anhalten() -> void:
	var h := _gastgeber()
	h.glocke()
	h.angehalten = true
	var rest := h._partie.rest
	for i in 10:
		await baum.process_frame
	gleich(h._partie.rest, rest, "allein steht die Zeit")
	var g := _gast()
	ist(await _drin(g), "beitreten geht auch, während das Menü offen ist")
	ist(await _bis(func() -> bool: return h._partie.rest < rest - 0.1), "zu zweit läuft es weiter")
	g.beenden()
	await _bis(func() -> bool: return h.allein)
	rest = h._partie.rest
	for i in 10:
		await baum.process_frame
	gleich(h._partie.rest, rest, "wieder allein, wieder angehalten")
	await _ende()

func test_abstimmung_im_netz() -> void:
	var h := _gastgeber({"muenzen": 500.0, "anfuehrer": [1]})
	var g := _gast()
	await _drin(g)
	g.kaufen("stockwerk")
	ist(await _bis(func() -> bool: return not g.abstimmung.is_empty() and not h.abstimmung.is_empty()), "Frage steht überall")
	g.glocke()
	ist(await _bis(func() -> bool: return g.phase == "vorlauf"), "läuten geht trotz offener Frage")
	h._partie._pause()
	ist(await _bis(func() -> bool: return g.phase == "pause"), "Ruhe")
	gleich([g.abstimmung.von, g.abstimmung.ja], [2, [2]], "wer gefragt hat")
	var spaet := _gast("Cem")
	await _drin(spaet)
	gleich(spaet.abstimmung.get("von"), 2, "wer dazukommt, sieht sie auch")
	h.stimme(true)
	ist(await _bis(func() -> bool: return g.team.d.stock == 2 and spaet.phase == "bau"), "gebaut")
	gleich([g.hoehe(), g.abstimmung], [23.0, {}], "Mauer höher, Frage weg")
	await _ende()

## Zwei gehen im selben Augenblick, während der Gastgeber kurz hängt. Fehlerzeilen von Godot fallen in alle.sh auf.
## Abschiedsgruß und Auflegen können dabei zusammen abgeholt werden: Der Gruß wird erst gelesen, wenn die Gegenstelle schon weg ist.
func test_zwei_gehen_zugleich() -> void:
	var h := _gastgeber()
	var a := _gast()
	await _drin(a)
	var b := _gast("Cem", 2)
	await _drin(b)
	var c := _gast("Dora", 3)
	await _drin(c)
	h.set_process(false)
	a.beenden()
	b.beenden()
	OS.delay_msec(60)
	var weg: Array = h._tisch._leitung.abholen().filter(func(e: Array) -> bool: return e[0] == ENetConnection.EVENT_DISCONNECT)
	gleich(weg.size(), 2, "beide haben aufgelegt")
	for e: Array in weg:
		ist(not e[1].is_active(), "Gegenstelle ist schon weg")
		h._tisch._paket(e[1], Verbindung.SICHER, Botschaft.packen([Botschaft.ENDE]))
	h.set_process(true)
	ist(await _bis(func() -> bool: return h.spieler.size() == 2 and c.spieler.size() == 2), "beide sind weg, die anderen bleiben")
	h.glocke()
	ist(await _bis(func() -> bool: return c.phase == "vorlauf"), "das Spiel geht weiter")
	await _ende()

## Ruhe, Läuten und Vorlauf auf allen Rechnern, dazu wer mittendrin kommt oder geht
func test_glocke_im_netz() -> void:
	var h := _gastgeber({"welle": 1})
	var g := _gast()
	await _drin(g)
	var gehoert := []
	h.ereignis.connect(func(n: String, w: Array) -> void: if n in ["glocke", "welle"]: gehoert.append(["h", n, w[0]]))
	g.ereignis.connect(func(n: String, w: Array) -> void: if n in ["glocke", "welle"]: gehoert.append(["g", n, w[0], g.laeuter]))
	h._partie.schritt(600.0)
	for i in 10:
		await baum.process_frame
	gleich([h.phase, g.phase, g.rest], ["pause", "pause", 0.0], "Ruhe, solange niemand läutet")
	var ruhig := _gast("Cem", 2)
	await _drin(ruhig)
	gleich([ruhig.phase, ruhig.laeuter, ruhig.team.d.welle], ["pause", 0, 1], "beitreten in der Ruhe")
	# Mitspieler läutet, mehrfach
	for i in 5:
		g.glocke()
	h.glocke()
	ist(await _bis(func() -> bool: return g.phase == "vorlauf" and ruhig.phase == "vorlauf"), "Vorlauf überall")
	var wer: int = h.laeuter
	gleich([g.laeuter, ruhig.laeuter, h.spieler.has(wer)], [wer, wer, true], "alle wissen, wer es war")
	ist(absf(h.rest - g.rest) < 0.3 and absf(h.rest - ruhig.rest) < 0.3 and h.rest > 2.0, "gleicher Countdown: %.2f %.2f %.2f" % [h.rest, g.rest, ruhig.rest])
	# Mitten im Vorlauf kommt jemand dazu
	var spaet := _gast("Dora", 3)
	await _drin(spaet)
	gleich([spaet.phase, spaet.laeuter], ["vorlauf", wer], "wer dazukommt, sieht Vorlauf und Läutenden")
	ist(absf(h.rest - spaet.rest) < 0.3, "und dieselbe Restzeit")
	ist(await _bis(func() -> bool: return [h, g, ruhig, spaet].all(func(s: Sitzung) -> bool: return s.phase == "welle")), "Welle überall")
	gleich(h._partie.staerke, 4, "für vier gebaut")
	gleich(gehoert.filter(func(e: Array) -> bool: return e[1] == "glocke").size(), 2, "einmal geläutet, einmal je Rechner gemeldet: %s" % [gehoert])
	# Zurück in die Ruhe, diesmal geht der Läutende mitten im Vorlauf
	h._partie._pause()
	ist(await _bis(func() -> bool: return g.phase == "pause" and g.laeuter == 0 and spaet.laeuter == 0), "wieder Ruhe, niemand hat geläutet")
	spaet.glocke()
	ist(await _bis(func() -> bool: return g.laeuter == 4), "Dora läutet")
	spaet.beenden()
	ist(await _bis(func() -> bool: return g.laeuter == 0 and h.laeuter == 0 and not g.spieler.has(4)), "und geht")
	gleich([h.phase, g.phase], ["vorlauf", "vorlauf"], "der Vorlauf läuft weiter")
	ist(await _bis(func() -> bool: return h.phase == "welle" and g.phase == "welle"), "die Welle kommt")
	await _ende()

## Ein böswilliger Mitspieler schickt alles Mögliche. Der Gastgeber darf weder abstürzen noch falsche Werte annehmen.
func test_stoerer() -> void:
	var h := _gastgeber({"muenzen": 100.0})
	var g := _gast()
	await _drin(g)
	h._partie.welle_starten()
	await _bis(func() -> bool: return g.brocken.size() >= 1)
	var id: int = g.brocken.keys()[0]
	var leitung: Verbindung = g._gast._leitung
	var peer: ENetPacketPeer = g._gast._peer
	var ja := func(m: Array) -> void: leitung.senden(peer, Verbindung.SICHER, var_to_bytes(m))
	for m: Array in [[Botschaft.BITTE], [Botschaft.BITTE, "kaufen"], [Botschaft.BITTE, "kaufen", [5]], [Botschaft.BITTE, "kaufen", ["skill:"]], [Botschaft.BITTE, "kaufen", ["x".repeat(500)]],
			[Botschaft.BITTE, "kaufen", ["waffe:" + "ö".repeat(20)]], [Botschaft.BITTE, "queue_free", []], [Botschaft.BITTE, 7, 7], [Botschaft.BITTE, "aufhelfen", ["a"]], [Botschaft.BITTE, "aufhelfen", [-1]],
			[Botschaft.BITTE, "stimme", [1]], [Botschaft.BITTE, "treffer", [id, "atombombe", 1.0, true, false, 1.0, Vector3.ZERO]], [Botschaft.BITTE, "treffer", [id, "jagdbogen", NAN, true, false, 1.0, Vector3.ZERO]],
			[Botschaft.BITTE, "treffer", [id, "jagdbogen", 1.0, true, false, INF, Vector3.ZERO]], [Botschaft.BITTE, "treffer", [id, "jagdbogen", 1.0, true, false, 1.0, Vector3(NAN, 0, 0)]],
			[Botschaft.BITTE, "geschossen", ["jagdbogen", Vector3.INF, Vector3.ZERO, 1.0, 1.0]], [Botschaft.BITTE, "geschossen", [null, null, null, null, null]],
			[Botschaft.HALLO, {"nr": 1}], [Botschaft.WILLKOMMEN, {}], [Botschaft.BUENDEL, {"muenzen": 1e9}, "welle", 0.0, 0.0, {}, []], [Botschaft.GEHT, 1], [Botschaft.KOMMT, 1, {}], [99], ["x"], [null]]:
		ja.call(m)
	var alt: float = h.brocken[id].leben
	for i in 10:
		await baum.process_frame
	gleich([h.team.d.muenzen, h.team.d.statistik.treffer, h.team.d.statistik.schuesse, h.spieler.size()], [100.0, 0, 0, 2], "nichts davon wirkt")
	nahe(h.brocken[id].leben, alt, "kein falscher Schaden")
	# Übertriebenes wird begrenzt
	ja.call([Botschaft.BITTE, "treffer", [id, "jagdbogen", 1000.0, false, false, -5.0, Vector3(1e9, 0, 0)]])
	var treffer := []
	h.ereignis.connect(func(n: String, w: Array) -> void: if n == "schaden": treffer.append(w))
	await _bis(func() -> bool: return not treffer.is_empty())
	ist(treffer.size() == 1 and absf(treffer[0][1] - 12.0) < 0.01 and treffer[0][3].length() < 200.0, "Ladung und Ort begrenzt: %s" % [treffer])
	# Lage: Unsinn und fremde Nummern
	var fremd := Schnappschuss.lage_packen({1: {"waffe": "jagdbogen", "ladung": 1.0, "benommen": 0.0, "ort": Vector3(9, 0, 9), "gier": 0.0, "nick": 0.0, "gang": 0.0}})
	leitung.senden(peer, Verbindung.LAGE, fremd)
	fremd.encode_float(4, NAN)
	leitung.senden(peer, Verbindung.LAGE, fremd)
	leitung.senden(peer, Verbindung.LAGE, PackedByteArray([1, 2, 3]))
	leitung.senden(peer, Verbindung.BROCKEN, PackedByteArray([1, 2, 3]))
	await _bis(func() -> bool: return h.spieler[2].ort.x > 8.9)
	nahe(h.spieler[1].ort.x, 0.0, "für andere sprechen geht nicht")
	nahe(h.spieler[2].ort.x, 9.0, "die Nummer im Paket ist egal", 0.05)
	# Zufallsbytes auf allen Kanälen, dabei bleibt das Spiel am Leben
	var z := RandomNumberGenerator.new()
	z.seed = 3
	for i in 150:
		var p := PackedByteArray()
		for k in z.randi_range(1, 60):
			p.append(z.randi() % 256)
		leitung.senden(peer, z.randi() % 3, p)
	for i in 10:
		await baum.process_frame
	ist(h._partie != null and h.phase == "welle", "Gastgeber lebt")
	# Dauerfeuer führt zum Rauswurf
	for i in 1500:
		ja.call([99])
	ist(await _bis(func() -> bool: return h.spieler.size() == 1), "wer überflutet, fliegt")
	ist(await _bis(func() -> bool: return _grund.has(g)), "und merkt es")
	# Wer anruft und schweigt, belegt keinen Platz
	var still := Verbindung.new()
	still.anrufen("127.0.0.1", h.port)
	await _bis(func() -> bool: still.abholen(); return h._tisch._gaeste.size() == 1)
	h._tisch._gaeste.values()[0].seit -= 7000
	ist(await _bis(func() -> bool: still.abholen(); return h._tisch._gaeste.is_empty()), "Schweiger werden aufgelegt")
	still.schliessen()
	await _ende()

func test_adressen() -> void:
	for x: Array in [["1.2.3.4", "1.2.3.4", 24680], [" 1.2.3.4:5000 ", "1.2.3.4", 5000], ["[::1]:77", "::1", 77], ["::1", "::1", 24680], ["mia.example.org", "mia.example.org", 24680]]:
		gleich(Verbindung.adresse_lesen(x[0], 24680), {"wo": x[1], "port": x[2]}, x[0])
	for s: String in ["", "  ", "a b", "1.2.3.4:0", "1.2.3.4:99999"]:
		gleich(Verbindung.adresse_lesen(s, 24680), {}, "„%s“ ist keine" % s)
	for x: Array in [["84.10.2.3", true], ["192.168.0.1", false], ["10.1.1.1", false], ["172.20.1.1", false], ["172.40.1.1", true], ["100.70.1.1", false], ["", false], ["::1", false]]:
		gleich(Portfreigabe.oeffentlich(x[0]), x[1], "öffentlich? %s" % x[0])
	var h := _gastgeber()
	var a := h.adressen()
	ist(a.has_all(["lokal", "internet", "port", "status", "text"]), "alle Angaben da")
	gleich([a.port, a.status], [h.port, "aus"], "Port und Status")
	ist(a.lokal.all(func(s: String) -> bool: return s.ends_with(":%d" % h.port)), "ungewöhnlicher Port steht dabei")
	await _ende()

func test_router_antwortet_nicht() -> void:
	var f := Portfreigabe.new()
	f.oeffnen(_naechster)
	gleich(f.status, "sucht", "fragt den Router")
	ist(await _bis(func() -> bool: f.schritt(); return f.status != "sucht", 8.0), "gibt irgendwann auf")
	gleich([f.status, f.internet], ["zu", ""], "kein Router da")
	f.schliessen()

func test_schnappschuss_rundreise() -> void:
	var p := partie()
	leere_welle(p)
	var b := brocken(p, "laeufer", -87.65)
	b.leben = 33.25
	b.brennt = 1.0
	var roh := Schnappschuss.brocken_packen("welle", 3.5, 88.0, p.brocken)
	gleich(roh.size(), 18, "ein Brocken braucht 9 Bytes")
	var d := Schnappschuss.brocken_lesen(roh)
	nahe(d.brocken[b.id][0], -87.65, "z", 0.005)
	gleich([d.phase, d.rest, d.mauer, d.brocken[b.id].slice(1)], ["welle", 3.5, 88.0, [33.25, true, false, false, false]], "Rest")
	gleich(Schnappschuss.brocken_lesen(PackedByteArray([9, 0, 0, 0, 0, 0, 0, 0, 0])), {}, "unbekannte Phase")
