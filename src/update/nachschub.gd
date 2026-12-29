extends CanvasLayer
## Sieht im Titelbild nach, ob es eine neuere Fassung gibt, holt sie und startet das Spiel neu.
## start.gd sieht nur beim Start nach. Wer das Spiel offen lässt oder gerade kein Netz hatte, bekommt es hier.
## Aufruf im Titelbild: var n := Nachschub.new(); n.einrichten(func() -> bool: return partie_laeuft); add_child(n)
## Räumt sich selbst weg. Ablage und Angaben sind dieselben wie in start.gd.

signal hinweis(text: String) ## es wird schon gespielt: Die neue Fassung kommt beim nächsten Start

const Version := preload("res://src/update/version.gd")
const Ausgang := preload("res://src/ausgang.gd")
const STAND := "https://github.com/marcwinter7-tech/Himmelswall.git/info/refs?service=git-upload-pack"
const QUELLE := "https://raw.githubusercontent.com/marcwinter7-tech/Himmelswall/"
const UNTERORDNER := "update/"
const ORDNER := "user://update/"

var _spielt := func() -> bool: return false
var _starter := {}
var _basis := ""
var _meldung: Label
var _balken: ProgressBar

func einrichten(spielt_schon: Callable) -> void:
	_spielt = spielt_schon

func _ready() -> void:
	layer = 50
	hide()
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	_starter = get_tree().root.get_meta("starter", {})
	# --neu: gerade erst neu gestartet, nicht gleich noch einmal, sonst drohte eine Schleife
	if arg.has("neu") or _starter.is_empty() or not arg.has("wurzel") and (arg.has("test") or arg.has("ohne-update") or OS.has_feature("editor")):
		queue_free()
		return
	_oberflaeche()
	await _nachsehen(arg.get("wurzel", ""))
	queue_free()

func _oberflaeche() -> void:
	var h := ColorRect.new()
	h.color = Color("#17131f")
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(h)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	add_child(v)
	_meldung = Label.new()
	_meldung.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meldung.add_theme_font_size_override("font_size", 30)
	_meldung.add_theme_color_override("font_color", Color("#f3e6cf"))
	v.add_child(_meldung)
	_balken = ProgressBar.new()
	_balken.custom_minimum_size = Vector2(460, 14)
	_balken.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_balken.show_percentage = false
	for x: Array in [["background", "#2b2438"], ["fill", "#d9a441"]]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(x[1])
		s.set_corner_radius_all(7)
		_balken.add_theme_stylebox_override(x[0], s)
	v.add_child(_balken)

func _holen(url: String, ziel := "", groesse := 0, schon := 0, gesamt := 0) -> PackedByteArray:
	var r := HTTPRequest.new()
	r.download_chunk_size = 1 << 20 # bewusst ohne use_threads, sonst hängt cancel_request()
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
	while erg.is_empty() and still < (6.0 if ziel == "" else 15.0):
		await get_tree().process_frame
		still += get_process_delta_time()
		var n := r.get_downloaded_bytes()
		if n != alt:
			alt = n
			still = 0.0
		if gesamt > 0:
			_balken.value = 100.0 * (schon + n) / gesamt
	if erg.is_empty():
		r.cancel_request()
	r.queue_free()
	if erg.is_empty() or erg[0] != HTTPRequest.RESULT_SUCCESS or erg[1] != 200:
		return PackedByteArray()
	return erg[2] if ziel == "" else PackedByteArray([1])

func _echt(roh: PackedByteArray, unterschrift: PackedByteArray) -> bool:
	if roh.is_empty() or roh.size() > 65536 or unterschrift.is_empty():
		return false
	var k := CryptoKey.new()
	k.load_from_string(FileAccess.get_file_as_string("res://update.pub"), true)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(roh)
	return Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), unterschrift, k)

func _nachsehen(wurzel: String) -> void:
	var stand := (await _holen(STAND if wurzel == "" else wurzel + "refs")).get_string_from_ascii()
	var finden := RegEx.create_from_string("([0-9a-f]{40}) HEAD").search(stand) # erste Zeile; danach folgt ein Nullzeichen, dort endet der Text
	if not finden:
		return
	_basis = (QUELLE if wurzel == "" else wurzel) + finden.get_string(1) + "/" + UNTERORDNER
	var roh := await _holen(_basis + "version.json")
	var sig := await _holen(_basis + "version.sig")
	if not _echt(roh, sig):
		return
	var d: Dictionary = JSON.parse_string(roh.get_string_from_utf8())
	if int(d.nr) <= Version.lesen().nr or d.motor != _starter.motor or int(d.get("exe", 0)) > _starter.exe or _gescheitert(int(d.nr)):
		return
	if _spielt.call():
		hinweis.emit("Version %s ist da. Sie kommt beim nächsten Start." % d.name)
		return
	_meldung.text = "Neue Version %s wird geladen …" % d.name
	show()
	if not await _pakete(d) or _spielt.call():
		hide()
		return
	# Erst ganz am Ende eintragen: eine Umbenennung, also ganz oder gar nicht. Das laufende Spiel behält seine Pakete.
	var f := FileAccess.open(ORDNER + "stand.json.neu", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"angaben": roh.get_string_from_utf8(), "unterschrift": Marshalls.raw_to_base64(sig)}))
	f.close()
	if DirAccess.rename_absolute(ORDNER + "stand.json.neu", ORDNER + "stand.json") != OK:
		return
	var vorn := PackedStringArray(["--headless", "--", "--neu"] if DisplayServer.get_name() == "headless" else ["--", "--neu"]) # Tests ohne Bildschirm
	Ausgang.gehen(get_tree(), vorn + OS.get_cmdline_user_args())
	await get_tree().create_timer(5.0).timeout # bis das Fenster zu ist, bleibt die Meldung stehen

## Diese Fassung kam schon zweimal nicht hoch, start.gd hat sie ausgemustert
func _gescheitert(nr: int) -> bool:
	if not FileAccess.file_exists(ORDNER + "versuch.json"):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ORDNER + "versuch.json"))
	return d is Dictionary and int(d.get("nr", 0)) == nr and int(d.get("zahl", 0)) >= 2

func _pakete(d: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var fehlt := []
	var gesamt := 0
	for p: Dictionary in d.pakete:
		var da: bool = _starter.eingebaut.get(p.name, "") == p.sha256 or FileAccess.file_exists(_pfad(p)) and FileAccess.get_sha256(_pfad(p)) == p.sha256
		if not da:
			fehlt.append(p)
			gesamt += int(p.groesse)
	var schon := 0
	for p: Dictionary in fehlt:
		var teil := _pfad(p) + ".teil"
		var da := await _holen(_basis + str(p.datei), teil, int(p.groesse), schon, gesamt)
		if da.is_empty() or FileAccess.get_sha256(teil) != p.sha256 or DirAccess.rename_absolute(teil, _pfad(p)) != OK:
			if FileAccess.file_exists(teil):
				DirAccess.remove_absolute(teil)
			return false
		schon += int(p.groesse)
	return true

func _pfad(p: Dictionary) -> String:
	return ORDNER + "%s-%s.pck" % [p.name, str(p.sha256).left(16)]
