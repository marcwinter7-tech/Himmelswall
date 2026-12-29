extends Node
## Spielt das echte Spiel ohne Mensch, für Tests und Bilder. Aufruf: godot --path . res://src/spiel.tscn -- --regie [Angaben]
##   --host / --join=ADRESSE   Partie öffnen oder beitreten, sonst allein        --titel  im Titelbild bleiben
##   --bot[=0.6]     automatischer Spieler mit dieser Güte                      --kaeufer=0  kauft nichts
##   --stand={..}    Teamwerte überschreiben, z. B. {"stock":2,"muenzen":500}    --platz=0  wirklich speichern und laden
##   --dauer=60      nach so vielen Spielsekunden aufhören                       --tempo=4  Zeitraffer
##   --bilder=ORDNER --bei=2,10,30  Bilder zu diesen Spielsekunden               --grafik=2 --name=Mia --farbe=1
##   --menue=stand|sterne|pause  dieses Menü öffnen      --blick=gier,nick  ohne Bot fester Blick (Grad)
##   --pistole       der Bot nimmt immer die Pistole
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
	if arg.has("seite"):
		_seite.call_deferred()
	if arg.has("titel"):
		return false
	_los.call_deferred()
	return true

func _seite() -> void:
	await get_tree().create_timer(0.5).timeout
	spiel._titelbild.seite(arg.seite)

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
			add_child(bot)
			bot.einrichten(spiel.sitzung, _mauer.spieler)
		elif arg.has("blick"):
			var b: PackedStringArray = arg.blick.split(",")
			_mauer.spieler.bot = true
			_mauer.spieler.eingabe.blick = Vector2(deg_to_rad(float(b[0])), deg_to_rad(float(b[1])))
	if spiel.sitzung:
		bericht.mitspieler = maxi(bericht.mitspieler, spiel.sitzung.spieler.size())
		bericht.gesehen = maxi(bericht.gesehen, spiel.sitzung.brocken.size())
	# Nur kurz vor einem Bild die Welt zeichnen, das spart ohne Grafikkarte fast die ganze Rechenzeit. Braucht --fixed-fps.
	get_viewport().disable_3d = arg.has("bilder") and (bei.is_empty() or zeit < bei[0] - 0.35) and _warten == 0
	if not bei.is_empty() and zeit >= bei[0]:
		_bild(bei.pop_front())
	if zeit >= _ende:
		_ende = INF
		_schluss_machen()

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
