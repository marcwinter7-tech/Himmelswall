extends Control
## Läuft vor dem Spiel: holt neue Pakete, prüft sie und startet dann.
## Klappt etwas nicht, startet einfach die Fassung, die schon da ist.
## Diese Datei steckt fest in der EXE und wird durch Updates nicht ersetzt. Sie darf nichts vom Spiel laden.
##
## Im Repository liegt der Ordner update/ mit version.json, version.sig und den Paketen.
## version.json: {nr, name, motor, pakete: [{name, datei, sha256, groesse}], dazu freiwillig: exe, start}
##   exe: so neu muss die EXE mindestens sein (nr), start: welche Szene das Spiel ist.
## Auf dem PC: user://update/stand.json (Angaben samt Unterschrift, in einer Datei) und NAME-PRÜFSUMME.pck je Paket.
## Welche und wie viele Pakete es gibt, entscheidet allein version.json.

const QUELLE := "https://raw.githubusercontent.com/marcwinter7-tech/Himmelswall/"
const STAND := "https://github.com/marcwinter7-tech/Himmelswall.git/info/refs?service=git-upload-pack"
const UNTERORDNER := "update/"
const ORDNER := "user://update/"
const SPIEL := "res://src/spiel.tscn"
const FRIST_NACHSEHEN := 6.0 ## Sekunden, länger hält ein fehlendes Netz niemanden auf
const FRIST_STILLE := 15.0 ## so lange darf beim Laden eines Pakets nichts ankommen
const FEHLSTARTS := 2
const GESUND_NACH := 4.0 ## Sekunden, danach gilt ein Start als geglückt

const CREME := Color("#f3e6cf")

var arg := {}
var hier := 0 ## Nummer der Fassung in der EXE
var eingebaut := {} ## Paket: Prüfsumme, was unverändert in der EXE steckt
var schluessel := CryptoKey.new()
var motor := ""
var basis := ""
var frist := FRIST_NACHSEHEN
var meldung: Label
var mauer: Mauer
var _geprueft := {}
var _unterwegs := []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	_oberflaeche()
	var v := Engine.get_version_info()
	motor = "%d.%d" % [v.major, v.minor]
	hier = int(JSON.parse_string(FileAccess.get_file_as_string("res://version.txt")).nr)
	if FileAccess.file_exists("res://exe_pakete.json"):
		eingebaut = JSON.parse_string(FileAccess.get_file_as_string("res://exe_pakete.json"))
	schluessel.load_from_string(FileAccess.get_file_as_string("res://update.pub"), true)
	# Für src/update/nachschub.gd, das im laufenden Spiel nachsieht
	get_tree().root.set_meta("starter", {"exe": hier, "eingebaut": eingebaut, "motor": motor})
	DirAccess.make_dir_recursive_absolute(ORDNER)
	if arg.has("quelle") or not (arg.has("test") or arg.has("ohne-update") or OS.has_feature("editor")):
		await _erneuern()
	_starten()

# --- Angaben prüfen ---

## Liest die Angaben zu einer Fassung. Leer, wenn sie nicht von uns stammen oder Unsinn enthalten.
func _pruefen(roh: PackedByteArray, unterschrift: PackedByteArray) -> Dictionary:
	if roh.is_empty() or roh.size() > 65536 or unterschrift.is_empty() or unterschrift.size() > 4096:
		return {}
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(roh)
	if not Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), unterschrift, schluessel):
		return {}
	var d: Variant = JSON.parse_string(roh.get_string_from_utf8())
	if not d is Dictionary or not d.has_all(["nr", "name", "motor", "pakete"]) or not d.pakete is Array:
		return {}
	var namen := RegEx.create_from_string("^[A-Za-z0-9_-]{1,40}$")
	var dateien := RegEx.create_from_string("^[A-Za-z0-9_-][A-Za-z0-9_.-]{0,120}$")
	var summen := RegEx.create_from_string("^[0-9a-f]{64}$")
	for p: Variant in d.pakete:
		if not p is Dictionary or not p.has_all(["name", "datei", "sha256", "groesse"]):
			return {}
		if not namen.search(str(p.name)) or not dateien.search(str(p.datei)) or not summen.search(str(p.sha256)):
			return {}
	return d

func _pfad(p: Dictionary) -> String:
	return ORDNER + "%s-%s.pck" % [p.name, str(p.sha256).left(16)]

func _in_exe(p: Dictionary) -> bool:
	return eingebaut.get(p.name, "") == p.sha256

func _liegt_bereit(p: Dictionary) -> bool:
	if _in_exe(p) or _geprueft.has(p.sha256):
		return true
	if FileAccess.file_exists(_pfad(p)) and FileAccess.get_sha256(_pfad(p)) == p.sha256:
		_geprueft[p.sha256] = true
		return true
	return false

func _passt(d: Dictionary) -> bool:
	return not d.is_empty() and int(d.nr) > hier and d.motor == motor and int(d.get("exe", 0)) <= hier

## Die zuletzt geholte Fassung auf diesem PC, falls sie neuer als die EXE und unversehrt ist
func _vorhanden() -> Dictionary:
	if not FileAccess.file_exists(ORDNER + "stand.json"):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_bytes(ORDNER + "stand.json").get_string_from_utf8()) != OK or not j.data is Dictionary:
		return {}
	var d := _pruefen(str(j.data.get("angaben", "")).to_utf8_buffer(), Marshalls.base64_to_raw(str(j.data.get("unterschrift", ""))))
	if not _passt(d):
		return {}
	for p: Dictionary in d.pakete:
		if not _liegt_bereit(p):
			return {}
	return d

# --- Holen ---

## Kleine Dateien kommen als Bytes zurück, mit ziel landen sie in einer Datei. Leer heißt: hat nicht geklappt.
func _holen(url: String, ziel := "", groesse := 0, schon := 0, gesamt := 0) -> PackedByteArray:
	var r := HTTPRequest.new()
	r.download_chunk_size = 1 << 20 # bewusst ohne use_threads: cancel_request() würde sonst hängen bleiben
	r.download_file = ziel
	r.body_size_limit = groesse if ziel != "" else 1 << 20
	add_child(r)
	var erg := []
	r.request_completed.connect(func(a: int, code: int, _k: PackedStringArray, b: PackedByteArray) -> void: erg.append_array([a, code, b]))
	if r.request(url) != OK:
		r.queue_free()
		return PackedByteArray()
	var still := 0.0
	var alt := 0
	while erg.is_empty() and (frist > 0.0 if ziel == "" else still < FRIST_STILLE):
		await get_tree().process_frame
		still += get_process_delta_time()
		frist -= get_process_delta_time()
		var n := r.get_downloaded_bytes()
		if n != alt:
			alt = n
			still = 0.0
		if gesamt > 0:
			mauer.anteil = float(schon + n) / gesamt
	if erg.is_empty():
		r.cancel_request()
	r.queue_free()
	if erg.is_empty() or erg[0] != HTTPRequest.RESULT_SUCCESS or erg[1] != 200:
		return PackedByteArray()
	return erg[2] if ziel == "" else PackedByteArray([1])

func _erneuern() -> void:
	meldung.text = "Schaue nach einer neuen Version …"
	basis = str(arg.get("quelle", QUELLE + "main/" + UNTERORDNER))
	if not arg.has("quelle"):
		# "main" liefert GitHub bis zu fünf Minuten lang alt aus, die Nummer des Stands dagegen immer frisch
		var stand := (await _holen(STAND)).get_string_from_ascii()
		var finden := RegEx.create_from_string("([0-9a-f]{40}) HEAD").search(stand) # erste Zeile; danach folgt ein Nullzeichen, dort endet der Text
		if finden:
			basis = QUELLE + finden.get_string(1) + "/" + UNTERORDNER
	var roh := await _holen(basis + "version.json")
	if roh.is_empty():
		return
	var sig := await _holen(basis + "version.sig")
	var neu := _pruefen(roh, sig)
	if neu.is_empty() or int(neu.nr) <= maxi(hier, int(_vorhanden().get("nr", 0))):
		return
	if not _passt(neu):
		meldung.text = "Version %s ist da, braucht aber eine neue Himmelswall.exe." % neu.name
		await get_tree().create_timer(3.0).timeout
		return
	if await _pakete_holen(neu):
		_eintragen(roh, sig)

func _pakete_holen(neu: Dictionary) -> bool:
	var fehlt: Array = neu.pakete.filter(func(p: Dictionary) -> bool: return not _liegt_bereit(p))
	_unterwegs = neu.pakete
	var gesamt := 0
	for p: Dictionary in fehlt:
		gesamt += int(p.groesse)
	meldung.text = "Neue Version %s wird geladen …" % neu.name
	var schon := 0
	for p: Dictionary in fehlt:
		var teil := _pfad(p) + ".teil"
		var da := await _holen(basis + str(p.datei), teil, int(p.groesse), schon, gesamt)
		if da.is_empty() or FileAccess.get_sha256(teil) != p.sha256 or DirAccess.rename_absolute(teil, _pfad(p)) != OK:
			if FileAccess.file_exists(teil):
				DirAccess.remove_absolute(teil)
			return false # was schon da ist, bleibt liegen und muss beim nächsten Mal nicht noch einmal kommen
		_geprueft[p.sha256] = true
		schon += int(p.groesse)
	return true

## Ab hier gilt die neue Fassung. Eine einzige Umbenennung, also entweder ganz oder gar nicht.
func _eintragen(roh: PackedByteArray, sig: PackedByteArray) -> void:
	_schreiben("stand.json", JSON.stringify({"angaben": roh.get_string_from_utf8(), "unterschrift": Marshalls.raw_to_base64(sig)}))

func _schreiben(datei: String, text: String) -> void:
	var f := FileAccess.open(ORDNER + datei + ".neu", FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
		DirAccess.rename_absolute(ORDNER + datei + ".neu", ORDNER + datei)

## Pakete, die zu keiner aktuellen Fassung mehr gehören. Brach das Holen einer neuen ab, bleibt liegen, was schon da ist.
func _aufraeumen(d: Dictionary) -> void:
	var behalten: Array = (d.pakete + _unterwegs).map(func(p: Dictionary) -> String: return _pfad(p).get_file())
	for datei in DirAccess.get_files_at(ORDNER):
		if datei.get_extension() in ["pck", "teil"] and not datei in behalten:
			DirAccess.remove_absolute(ORDNER + datei)

# --- Starten ---

func _fehlstarts(nr: int) -> int:
	if not FileAccess.file_exists(ORDNER + "versuch.json"):
		return 0
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ORDNER + "versuch.json"))
	return int(d.get("zahl", 0)) if d is Dictionary and int(d.get("nr", 0)) == nr else 0

func _starten() -> void:
	meldung.text = "Die Mauer wird aufgebaut …"
	mauer.fertig()
	await get_tree().process_frame
	await get_tree().process_frame # damit die Meldung zu sehen ist, solange das Laden alles anhält
	var d := _vorhanden()
	var szene := SPIEL
	var aus_paket := false
	if not d.is_empty() and _fehlstarts(int(d.nr)) < FEHLSTARTS:
		_aufraeumen(d)
		_schreiben("versuch.json", JSON.stringify({"nr": int(d.nr), "zahl": _fehlstarts(int(d.nr)) + 1}))
		aus_paket = true
		for p: Dictionary in d.pakete:
			if not _in_exe(p) and not ProjectSettings.load_resource_pack(_pfad(p), true):
				_zurueckfallen(int(d.nr))
				return
		szene = str(d.get("start", SPIEL))
	if arg.has("start-log"):
		print("STARTER nr=%d aus=%s" % [int(JSON.parse_string(FileAccess.get_file_as_string("res://version.txt")).nr), "paket" if aus_paket else "exe"])
	# Nicht change_scene_to_file: Das stürzt ab, wenn das Spiel schon in _ready viel auf einmal öffnet
	var geladen := load(szene) as PackedScene
	var s: Node = geladen.instantiate() if geladen else null
	if s == null or s.get_script() == null:
		if aus_paket:
			_zurueckfallen(int(d.nr))
		else:
			meldung.text = "Himmelswall lässt sich nicht starten. Bitte lade es noch einmal neu herunter."
		return
	if aus_paket:
		get_tree().root.add_child(Lebenszeichen.new())
	if arg.has("start-ende"): # nur für Tests
		get_tree().create_timer(float(arg["start-ende"])).timeout.connect(get_tree().quit)
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	queue_free()

## Diese Fassung taugt nichts. Neu starten, dann läuft wieder die aus der EXE.
func _zurueckfallen(nr: int) -> void:
	_schreiben("versuch.json", JSON.stringify({"nr": nr, "zahl": FEHLSTARTS}))
	var vorn := PackedStringArray(["--headless", "--"] if DisplayServer.get_name() == "headless" else ["--"]) # Tests ohne Bildschirm
	OS.set_restart_on_exit(true, vorn + OS.get_cmdline_user_args())
	get_tree().quit()

## Läuft das Spiel ein paar Sekunden oder wird es ganz normal geschlossen, war es kein Fehlstart.
## Nach einem Absturz kommt es dazu nicht mehr, dann bleibt der Versuch gezählt.
class Lebenszeichen extends Timer:
	func _init() -> void:
		wait_time = GESUND_NACH
		one_shot = true
		autostart = true
		process_mode = Node.PROCESS_MODE_ALWAYS
		timeout.connect(queue_free)

	func _exit_tree() -> void:
		if FileAccess.file_exists(ORDNER + "versuch.json"):
			DirAccess.remove_absolute(ORDNER + "versuch.json")

# --- Aussehen ---

func _oberflaeche() -> void:
	var h := ColorRect.new()
	h.color = Color("#17131f")
	h.set_anchors_preset(PRESET_FULL_RECT)
	add_child(h)
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 34)
	add_child(v)
	v.add_child(_text("Himmelswall", 76, CREME))
	mauer = Mauer.new()
	v.add_child(mauer)
	meldung = _text("", 26, Color(CREME, 0.75))
	v.add_child(meldung)

func _text(t: String, groesse: int, farbe: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	return l

## Fortschritt als kleine Mauer, die Stein für Stein entsteht. Unter 0 weiß noch niemand, wie lange es dauert.
class Mauer extends Control:
	const SPALTEN := 12
	const REIHEN := 3
	const STEIN := Vector2(46, 24)
	const FUGE := 4.0
	const FARBEN := [Color("#a39a8d"), Color("#8f8a86"), Color("#9b9288")]
	var anteil := -1.0
	var _zeigt := 0.0
	var _zeit := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(SPALTEN * (STEIN.x + FUGE), (REIHEN + 1) * (STEIN.y + FUGE))
		size_flags_horizontal = SIZE_SHRINK_CENTER

	func fertig() -> void:
		anteil = 1.0
		_zeigt = 1.0

	func _process(delta: float) -> void:
		_zeit += delta
		if anteil >= 0.0:
			_zeigt = move_toward(_zeigt, anteil, delta * 2.5)
		queue_redraw()

	func _draw() -> void:
		var liste: Array[Rect2] = []
		for r in REIHEN:
			var versatz := 0.0 if r % 2 == 0 else -(STEIN.x + FUGE) * 0.5
			for i in SPALTEN + r % 2:
				var a := maxf(0.0, i * (STEIN.x + FUGE) + versatz)
				var b := minf(size.x - FUGE, i * (STEIN.x + FUGE) + versatz + STEIN.x)
				liste.append(Rect2(a, size.y - (r + 1) * (STEIN.y + FUGE), b - a, STEIN.y))
		for i in range(0, SPALTEN, 2): # Zinnen
			liste.append(Rect2(i * (STEIN.x + FUGE) + STEIN.x * 0.5, 0.0, STEIN.x, STEIN.y))
		var fertig := _zeigt * liste.size()
		for i in liste.size():
			var da := clampf(fertig - i, 0.0, 1.0)
			var leer := Color("#2b2438")
			if anteil < 0.0: # ein Lichtschein wandert über die leere Mauer
				leer = leer.lerp(Color("#6d6872"), 0.55 * maxf(0.0, 1.0 - absf(fposmod(_zeit * 420.0, size.x + 300.0) - 150.0 - liste[i].get_center().x) / 130.0))
			draw_rect(liste[i], leer)
			if da > 0.0:
				var f: Color = FARBEN[(i * 7) % 3]
				var fall := (1.0 - da) * -10.0
				draw_rect(Rect2(liste[i].position + Vector2(0.0, fall), liste[i].size), Color(f, da))
				draw_rect(Rect2(liste[i].position + Vector2(0.0, fall), Vector2(liste[i].size.x, 3.0)), Color(CREME, 0.35 * da))
