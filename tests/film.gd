extends Node
## Dreht kurze Vergleichsfilme aus dem echten Spiel, immer mit denselben Zufallszahlen. Aufruf: tests/film.sh SZENE [ARTEN]
## Szenen: hochbau, brocken (--art=laeufer|panzerling|werfer|anfuehrer1..3), bogen, pistole, kauf
## Die Regie (--regie) stellt die Partie auf, hier wird nur inszeniert. Gezeichnet wird erst ab "Klappe", das spart Zeit.

const Bot := preload("res://tests/bot.gd")
const Hinweise := preload("res://src/daten/hinweise.gd")
const SCHAERFE := 0.667 ## Welt in 1280 x 720, das genügt für den Film
const Werte := preload("res://src/daten/werte.gd")

var spiel: Node
var sitzung: Node
var partie: RefCounted
var mauer: Node
var kamera := Camera3D.new()
var folgen := Callable() ## stellt die Kamera in jedem Bild
var dreht := false
var _bild := 0
var _t := 0.0

func _ready() -> void:
	process_priority = 100
	seed(7)
	spiel = load("res://src/spiel.tscn").instantiate()
	add_child(spiel)
	add_child(kamera)
	kamera.fov = 50.0
	kamera.far = 4000.0
	_spielen()

func _process(delta: float) -> void:
	_bild += 1
	_t += delta
	get_viewport().disable_3d = not dreht
	get_viewport().scaling_3d_scale = SCHAERFE
	if partie and partie.phase == "pause":
		partie.rest = 20.0 # keine Welle von allein
	if folgen.is_valid():
		folgen.call()

func arg(name: String, sonst: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.get_slice("=", 1)
	return sonst

func warte(s: float) -> void:
	await get_tree().create_timer(s).timeout

func klappe() -> void:
	dreht = true
	printerr("KLAPPE ", _bild)

func _spielen() -> void:
	while spiel.mauer == null or not spiel.mauer.is_inside_tree():
		await get_tree().process_frame
	mauer = spiel.mauer
	sitzung = spiel.sitzung
	partie = sitzung._partie
	partie.zufall.seed = 11
	partie.team.d.hinweise = Hinweise.LISTE.map(func(h: Dictionary) -> String: return h.id)
	await warte(1.5)
	await call("_" + arg("film", "hochbau"))
	printerr("SCHLUSS ", _bild)
	get_tree().quit()

# --- Hilfen ---

## Setzt einen Brocken aufs Feld, ohne dass die Welle endet
func brocken(art: String, z: float, leben := 1e6) -> RefCounted:
	partie.phase = "welle"
	partie.kommen = [{"art": "laeufer", "leben": 1.0, "muenzen": 0.0, "schaden": 0.0, "wurf": 0.0}]
	partie.naechster = 9999.0
	var w: Dictionary = Werte.BROCKEN[art]
	partie._erscheinen({"art": art, "leben": leben, "muenzen": w.muenzen, "schaden": 0.001 if w.schaden > 0.0 else 0.0, "wurf": w.get("wurf", 0.0)})
	var b: RefCounted = partie.brocken[-1]
	b.z = z
	b.einordnen(partie.hoehe())
	return b

func leeren() -> void:
	for b: RefCounted in partie.brocken.duplicate():
		partie.brocken.erase(b)

## Kamera neben, vor oder hinter einem Brocken: wo in Brockengrößen (x seitlich, y hoch, z zur Mauer)
func an(b: RefCounted, wo: Vector3, gross: float) -> void:
	folgen = func() -> void:
		var mitte: Vector3 = b.ort + Vector3(0.0, gross * 0.5, 0.0)
		kamera.global_position = b.ort + wo * gross
		kamera.look_at(mitte)
	kamera.make_current()
	folgen.call()

func treffen(b: RefCounted, schwach: bool) -> void:
	partie.treffer(1, b.id, "jagdbogen", 1.0, schwach, false, 60.0, b.schwachpunkt() if schwach else b.mitte())

func spielerblick() -> void:
	folgen = Callable()
	mauer.spieler.kamera.make_current()
	mauer.anzeige.visible = true

func spieler_bot(nur_pistole: bool) -> void:
	var b := Bot.new()
	b.guete = 0.95
	b.kauft = false
	b.nur_pistole = nur_pistole
	add_child(b)
	b.einrichten(sitzung, mauer.spieler)

# --- Szenen ---

func _hochbau() -> void:
	mauer.spieler.bot = true
	mauer.spieler.eingabe.blick = Vector2(0.0, -0.05)
	partie.phase = "pause"
	klappe()
	await warte(1.0)
	sitzung.kaufen("stockwerk")
	await warte(0.3)
	while partie.phase == "bau":
		await get_tree().process_frame
	await warte(2.0)

func _brocken() -> void:
	var art := arg("art", "laeufer")
	var w: Dictionary = Werte.BROCKEN[art]
	var s: Array = w.schwach
	var gross: float = maxf(s[1] + s[3], w.koerper[-1][1] + w.koerper[-1][3])
	mauer.anzeige.visible = false
	mauer.spieler.visible = false
	var b := brocken(art, -Werte.LAUFWEG)
	an(b, Vector3(0.9, 0.7, 2.6), gross) # 1 taucht auf und läuft los
	klappe()
	await warte(3.5)
	leeren()
	b = brocken(art, -95.0)
	an(b, Vector3(2.9, 0.55, 0.0), gross) # 2 Gang von der Seite
	await warte(4.0)
	leeren()
	b = brocken(art, -80.0)
	an(b, Vector3(-0.5, 0.5, 2.8), gross) # 3 Gang von vorn
	await warte(3.5)
	leeren()
	b = brocken(art, b.stand_z() - 2.0)
	an(b, Vector3(2.3, 0.8, -1.7), gross) # 4 an der Mauer, Werfer: am Standplatz
	await warte(5.5 if w.has("wurf") else 4.0)
	leeren()
	b = brocken(art, -70.0)
	an(b, Vector3(1.7, 0.7, 2.3), gross) # 5 Treffer, Schwachstelle, Tod
	await warte(1.0)
	treffen(b, false)
	await warte(0.8)
	treffen(b, false)
	await warte(1.0)
	treffen(b, true)
	await warte(1.4)
	b.leben = 0.1
	treffen(b, true)
	await warte(1.8)
	leeren()
	for i in 1 if w.has("anfuehrer") else 5: # 6 so sieht man sie von der Mauer
		brocken(art, -34.0 - i * 5.0)
	mauer.spieler.visible = true
	mauer.spieler.bot = true
	mauer.spieler.eingabe.blick = Vector2(0.0, -0.32)
	spielerblick()
	await warte(4.0)

func _bogen() -> void:
	for i in 6:
		brocken("laeufer", -62.0 - i * 13.0, 40.0)
	spieler_bot(false)
	await warte(0.4)
	klappe()
	await warte(13.0)

func _pistole() -> void:
	for i in 8:
		brocken("laeufer", -40.0 - i * 9.0, 45.0)
	spieler_bot(true)
	await warte(0.8)
	klappe()
	await warte(12.0)

func _kauf() -> void:
	mauer.spieler.bot = true
	mauer.spieler._laufen.an_stelle(Vector3(0.0, 0.0, 5.0))
	mauer.spieler.eingabe.blick = Vector2(PI, 0.0)
	await warte(0.5)
	partie.phase = "pause"
	klappe()
	await warte(0.8)
	mauer._oeffnen(mauer.stand)
	await warte(1.0)
	for k: Array in [[0, "schmiede"], [0, "schmiede"], [0, "waffe:pistole"], [1, "turm:schuetzenturm"], [2, "werkstatt"], [3, "skill:schnelle_finger"]]:
		mauer.stand.reiter(k[0])
		await warte(0.7)
		mauer.stand._kaufen(k[1])
		await warte(1.3)
	mauer.stand.schliessen()
	mauer.spieler.eingabe.blick = Vector2(0.95, 0.05) # Blick auf den neuen Turm
	await warte(2.0)
