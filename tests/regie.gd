extends Node
## Spielt das echte Spiel ohne Mensch, für Tests und Bilder. Aufruf: godot --path . res://src/spiel.tscn -- --regie [Angaben]
##   --host / --join=ADRESSE   Partie öffnen oder beitreten, sonst allein        --titel  im Titelbild bleiben
##   --bot[=0.6]     automatischer Spieler mit dieser Güte                      --kaeufer=0  kauft nichts
##   --stand={..}    Teamwerte überschreiben, z. B. {"stock":2,"muenzen":500}    --platz=0  wirklich speichern und laden
##   --dauer=60      nach so vielen Spielsekunden aufhören                       --tempo=4  Zeitraffer
##   --bilder=ORDNER --bei=2,10,30  Bilder zu diesen Spielsekunden               --grafik=2 --name=Mia --farbe=1
##   --menue=stand|sterne|pause  dieses Menü öffnen      --blick=gier,nick  ohne Bot fester Blick (Grad), --ort=x,z  Standort
##   --pistole       der Bot nimmt immer die Pistole
##   --laeuten=5     so viele Sekunden nach Beginn der Ruhe die Glocke läuten, 0 = nie. Ohne Angabe läutet der Bot nach dem Einkaufen,
##                   ohne Bot läutet es nach 17 Sekunden, in einem neuen Spiel zuerst nach 6
##   --ohne3d        Welt gar nicht zeichnen, für schnelle Läufe mit Fenster
##   --ablauf        prüft Titelbild, Spielen, Menüs, Speichern, Laden und Rückkehr zum Titelbild
##   --bis_schluss   erst nach dem Abschnittsende aufhören
## Schreibt am Ende eine Zeile REGIE {...}.

const Bot := preload("res://tests/bot.gd")
const Team := preload("res://src/logik/team.gd")

var arg := {}
var spiel: Node
var bot: Bot
var zeit := 0.0
var bei: Array = []
var bericht := {"wellen": 0, "durchbrueche": 0, "besiegt": 0, "gehalten": 0, "kaeufe": 0, "schluss": 0, "mitspieler": 0, "gesehen": 0}
var _mauer: Node
var _ende := INF
var _bilder := 0
var _warten := 0
var _ruhe := 0.0

func uebernimmt(s: Node) -> bool:
	spiel = s
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	Engine.time_scale = float(arg.get("tempo", "1"))
	Engine.max_physics_steps_per_frame = 32
	bei = Array(arg.get("bei", "").split(",", false)).map(func(t: String) -> float: return float(t))
	_ende = float(arg.get("dauer", "INF")) if arg.has("dauer") else INF
	var e: RefCounted = s.einstellungen
	e.werte.name = arg.get("name", "Bot")
	e.werte.farbe = int(arg.get("farbe", "0"))
	e.werte.grafik = int(arg.get("grafik", "1"))
	if arg.has("ablauf"):
		_ablauf.call_deferred()
		return false
	if arg.has("seite"):
		_seite.call_deferred()
	if arg.has("titel"):
		return false
	_los.call_deferred()
	return true

func _seite() -> void:
	await get_tree().create_timer(0.5).timeout
	spiel._titelbild.seite(arg.seite)

func _ablauf() -> void:
	var fehler := []
	var soll := func(gut: bool, was: String) -> void:
		if not gut:
			fehler.append(was)
	var warte := func(s: float) -> void: await get_tree().create_timer(s).timeout
	for i in 3:
		spiel.Spielstand.loeschen(i)
	await warte.call(0.3)
	soll.call(spiel._titelbild != null, "Titelbild ist da")
	spiel._titelbild.spielen.emit(1, false)
	await warte.call(1.5)
	var m: Node = spiel.mauer
	soll.call(m != null and spiel._titel == null, "Partie steht, Titelbild ist weg")
	var s: Node = spiel.sitzung
	s.team.d.muenzen = 500.0
	if DisplayServer.get_name() != "headless":
		await _haende(m, s, soll, warte)
	m._oeffnen(m.stand)
	await warte.call(0.3)
	soll.call(m.stand.offen and m.spieler.gesperrt and not s.angehalten, "Stand offen, Spiel läuft weiter")
	s.kaufen("schmiede")
	s.kaufen("schmiede")
	m._oeffnen(m.pause)
	soll.call(not m.pause.offen, "Nie zwei Menüs zugleich")
	m.stand.schliessen()
	await warte.call(0.3)
	soll.call(not m.spieler.gesperrt, "Nach dem Stand geht es weiter")
	s.glocke() # mit Fenster hat das schon die Taste G erledigt
	await warte.call(0.2)
	m._oeffnen(m.pause)
	var rest: float = s.rest
	await warte.call(0.5)
	soll.call(s.angehalten and is_equal_approx(rest, s.rest), "Pause hält allein auch den Vorlauf an")
	m.pause.schliessen()
	await warte.call(0.5)
	soll.call(not s.angehalten and (s.rest < rest or s.phase == "welle"), "Nach der Pause läuft die Zeit")
	await warte.call(3.0)
	soll.call(s.phase == "welle", "3 Sekunden nach dem Läuten kommt die Welle")
	m._oeffnen(m.pause)
	m.pause._zum_titel()
	soll.call(m.pause._frage.offen, "Mitten in der Welle wird erst nachgefragt")
	soll.call(s.team.d.statistik.durchbrueche == 0, "Die Frage allein kostet nichts")
	m.pause._frage._ja.pressed.emit()
	await warte.call(1.5)
	soll.call(spiel.mauer == null and spiel.sitzung == null and spiel._titelbild != null, "Zurück im Titelbild")
	spiel._titelbild.spielen.emit(1, true)
	await warte.call(1.5)
	soll.call(spiel.sitzung != null and spiel.sitzung.team.d.schmiede == 2 and spiel.sitzung.team.d.muenzen < 500.0, "Spielstand geladen")
	soll.call(spiel.sitzung._tisch != null, "Offen für Freunde")
	soll.call(spiel.sitzung.phase == "pause", "Nach dem Laden ist Ruhe")
	soll.call(spiel.sitzung.team.d.statistik.durchbrueche == 1 and spiel.sitzung.team.d.stimmung < 1.0, "Die verlassene Welle zählt als ein Durchbruch")
	if DisplayServer.get_name() != "headless":
		await _an_der_glocke(spiel.mauer, spiel.sitzung, soll, warte)
	spiel.zurueck()
	await warte.call(1.5)
	spiel.einstellungen.werte.adresse = ""
	spiel._titelbild.beitreten.emit("127.0.0.1:9")
	var bis := Time.get_ticks_msec() + 14000 # das Netz wartet in echten Sekunden
	while spiel.sitzung != null and Time.get_ticks_msec() < bis:
		await get_tree().process_frame
	soll.call(spiel.sitzung == null and spiel._titelbild != null and spiel._titelbild._status.text != "", "Vergeblich beigetreten: Meldung im Titelbild")
	spiel._titelbild.spielen.emit(2, false)
	await warte.call(1.5)
	soll.call(spiel.mauer != null, "Danach lässt sich wieder spielen")
	printerr("ABLAUF ", "gut" if fehler.is_empty() else "FEHLER: " + ", ".join(fehler))
	spiel.beenden()

func _druecken(was: String, an: bool) -> void:
	for e: InputEvent in InputMap.action_get_events(was):
		var n := e.duplicate()
		n.pressed = an
		Input.parse_input_event(n)
		return

## Echte Maus- und Tastenereignisse, geht nur mit Fenster
func _haende(m: Node, s: Node, soll: Callable, warte: Callable) -> void:
	soll.call(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Maus ist gefangen")
	var vorher: float = m.spieler.gier
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(120, 0)
	Input.parse_input_event(e)
	await warte.call(0.3)
	soll.call(m.spieler.gier < vorher - 0.05, "Maus nach rechts dreht nach rechts")
	var ort: Vector3 = s.spieler[s.ich].ort
	_druecken("zurueck", true)
	await warte.call(0.6)
	_druecken("zurueck", false)
	soll.call(s.spieler[s.ich].ort.z > ort.z + 0.8, "S läuft rückwärts")
	_druecken("schiessen", true)
	await warte.call(1.4)
	_druecken("schiessen", false)
	await warte.call(0.5)
	soll.call(s.spieler[s.ich].schuesse == 1, "Halten und Loslassen schießt einen Pfeil")
	m.spieler._laufen.an_stelle(Vector3(0, 0, 5.4))
	await warte.call(0.4)
	_druecken("benutzen", true)
	await warte.call(0.2)
	_druecken("benutzen", false)
	await warte.call(0.6)
	soll.call(m.stand.offen and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "E öffnet den Stand, Maus ist frei")
	for i in 3: # Stand zu, Pause auf, Pause zu
		_druecken("menue", true)
		await warte.call(0.15)
		_druecken("menue", false)
		await warte.call(0.8)
		soll.call(not m.stand.offen and m.pause.offen == (i == 1), "Esc, Schritt %d" % (i + 1))
	soll.call(s.phase == "pause", "Ohne Läuten kommt nichts")
	_druecken("glocke", true)
	await warte.call(0.2)
	_druecken("glocke", false)
	await warte.call(0.1)
	soll.call(s.phase == "vorlauf" and s.laeuter == s.ich, "G läutet die Glocke")

## E an der Glocke, nur mit Fenster
func _an_der_glocke(m: Node, s: Node, soll: Callable, warte: Callable) -> void:
	m.spieler._laufen.an_stelle(Vector3(7.2, 0, 7.6))
	await warte.call(0.4)
	soll.call(m.spieler.benutzbar == "glocke", "An der Glocke steht, dass man läuten kann")
	_druecken("benutzen", true)
	await warte.call(0.2)
	_druecken("benutzen", false)
	await warte.call(0.2)
	soll.call(s.phase == "vorlauf" and m.spieler.benutzbar == "", "E an der Glocke läutet, danach geht es kein zweites Mal")

func _los() -> void:
	spiel.platz = int(arg.get("platz", "-1"))
	spiel._neue_sitzung()
	var s: Node = spiel.sitzung
	s.meldung.connect(func(t: String) -> void: printerr("MELDUNG ", t))
	s.ereignis.connect(_ereignis)
	if arg.has("join"):
		s.verbunden.connect(func() -> void: spiel._aufstellen())
		s.getrennt.connect(func(g: String) -> void:
			printerr("GETRENNT ", g)
			if zeit < _ende:
				_schluss_machen())
		s.beitreten(arg.join, arg.get("name", "Bot"), int(arg.get("farbe", "0")))
		return
	var d: Dictionary = spiel.Spielstand.laden(spiel.platz) if spiel.platz >= 0 else {}
	if arg.has("stand"):
		var dazu: Dictionary = JSON.parse_string(arg.stand)
		d = Team.neu() if d.is_empty() else d
		d.merge(dazu, true)
		d = spiel.Spielstand.bereinigen(d)
	if arg.has("host"):
		printerr("GASTGEBER ", s.gastgeben(d, arg.get("name", "Bot"), int(arg.get("farbe", "0"))))
	else:
		s.starten(d, arg.get("name", "Bot"), int(arg.get("farbe", "0")))
	spiel._aufstellen()

func _ereignis(name: String, w: Array) -> void:
	match name:
		"welle": bericht.wellen += 1
		"durchbruch": bericht.durchbrueche += 1
		"besiegt": bericht.besiegt += 1
		"gehalten": bericht.gehalten += 1
		"abschnitt_fertig":
			bericht.schluss += 1
			if arg.has("bis_schluss"):
				_ende = zeit + 20.0
		"gekauft": bericht.kaeufe += 1
		"hochbau": bericht["stock%d" % w[0]] = snappedf(zeit / 60.0, 0.1)

func _process(delta: float) -> void:
	zeit += delta
	if arg.has("takt") and int(zeit) != int(zeit - delta):
		printerr("TAKT ", int(zeit), " ", Time.get_ticks_msec(), " ", RenderingServer.render_loop_enabled)
	if spiel.mauer and _mauer == null:
		_mauer = spiel.mauer
		if arg.has("menue"):
			_menue()
		if arg.has("bot"):
			bot = Bot.new()
			bot.guete = float(arg.bot) if arg.bot != "1" else 0.6
			bot.kauft = arg.get("kaeufer", "1") != "0"
			bot.nur_pistole = arg.has("pistole")
			bot.laeutet = not arg.has("laeuten")
			add_child(bot)
			bot.einrichten(spiel.sitzung, _mauer.spieler)
		if arg.has("ort"):
			var o: PackedStringArray = arg.ort.split(",")
			_mauer.spieler._laufen.an_stelle(Vector3(float(o[0]), 0.0, float(o[1])))
		if arg.has("blick") and bot == null:
			var b: PackedStringArray = arg.blick.split(",")
			_mauer.spieler.bot = true
			_mauer.spieler.eingabe.blick = Vector2(deg_to_rad(float(b[0])), deg_to_rad(float(b[1])))
	if spiel.sitzung:
		_glocke(delta, spiel.sitzung)
		bericht.mitspieler = maxi(bericht.mitspieler, spiel.sitzung.spieler.size())
		bericht.gesehen = maxi(bericht.gesehen, spiel.sitzung.brocken.size())
	# Nur kurz vor einem Bild die Welt zeichnen, das spart ohne Grafikkarte fast die ganze Rechenzeit. Braucht --fixed-fps.
	get_viewport().disable_3d = arg.has("ohne3d") or arg.has("bilder") and (bei.is_empty() or zeit < bei[0] - 0.35) and _warten == 0
	if not bei.is_empty() and zeit >= bei[0]:
		_bild(bei.pop_front())
	if zeit >= _ende:
		_ende = INF
		_schluss_machen()

func _glocke(delta: float, s: Node) -> void:
	_ruhe = _ruhe + delta if _mauer and s.phase == "pause" and not s.angehalten else 0.0
	if _ruhe == 0.0 or arg.has("ablauf") or arg.has("join") or (bot and not arg.has("laeuten")):
		return
	var nach := float(arg.get("laeuten", "17" if s.team.d.statistik.wellen + s.team.d.statistik.durchbrueche > 0 or arg.has("stand") else "6"))
	if nach > 0.0 and _ruhe >= nach:
		s.glocke()

func _menue() -> void:
	await get_tree().create_timer(0.6).timeout
	_mauer._oeffnen(_mauer.pause if arg.menue == "pause" else _mauer.stand)
	if arg.menue == "sterne":
		await get_tree().create_timer(0.3).timeout
		_mauer.stand.reiter(2)

func _bild(wann: float) -> void:
	_warten += 1
	await RenderingServer.frame_post_draw
	_warten -= 1
	DirAccess.make_dir_recursive_absolute(arg.bilder)
	get_viewport().get_texture().get_image().save_png("%s/%s_%06.1f.png" % [arg.bilder, arg.get("name", "bild"), wann])
	_bilder += 1

func _schluss_machen() -> void:
	bericht.zeit = snappedf(zeit, 0.1)
	bericht.bilder = _bilder
	if spiel.sitzung and spiel.sitzung.team:
		var t: RefCounted = spiel.sitzung.team
		bericht.stock = t.d.stock
		bericht.welle = t.d.welle
		bericht.muenzen = int(t.d.muenzen)
		bericht.figuren = _mauer.kampfbild._figuren.size() if _mauer else -1
		bericht.zaehler = spiel.sitzung.spieler.values().map(func(s: Dictionary) -> Array: return [s.name, s.besiegt, s.schuesse, s.trifft, s.schwach])
	printerr("REGIE ", JSON.stringify(bericht))
	spiel.speichern()
	await get_tree().create_timer(0.5, true, false, true).timeout
	spiel.beenden()
