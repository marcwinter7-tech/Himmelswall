extends PanelContainer
## Zeigt die Hinweise aus src/daten/hinweise.gd: jeden nur einmal je Spielstand, nie zwei zugleich.
## Ein Hinweis verschwindet, sobald man getan hat, was er sagt.

const Hinweise := preload("res://src/daten/hinweise.gd")
const Thema := preload("res://src/oberflaeche/anzeige/thema.gd")
const Bauteile := preload("res://src/oberflaeche/anzeige/bauteile.gd")
const BREITE := 860.0
const MINDESTENS := 1.6 ## so lange bleibt ein Hinweis auch dann stehen, wenn er schon erledigt ist

var _sitzung: Node
var _spieler: Node
var _jetzt := {}
var _zeit := 0.0
var _ruhe := 1.2 ## Pause zwischen zwei Hinweisen
var _pruefen := 0.0
var _geschehen := {} ## was seit dem Start passiert ist
var _erledigt := {} ## in diesem Spiel schon gezeigt

func einrichten(sitzung: Node, spieler: Node) -> void:
	_sitzung = sitzung
	_spieler = spieler
	theme_type_variation = "Zettel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for id: String in sitzung.team.d.hinweise:
		_erledigt[id] = true
	sitzung.ereignis.connect(_ereignis)

func _ereignis(name: String, werte: Array) -> void:
	match name:
		"getroffen", "benommen":
			if werte[0] == _sitzung.ich:
				_geschehen["ausweichen"] = true
			elif name == "benommen":
				_geschehen["aufhelfen"] = true
		"aufgeholfen": _geschehen["geholfen"] = true
		"durchbruch": _geschehen["durchbruch"] = true
		"glocke": _geschehen["gelaeutet"] = true

func zeigen(delta: float, w: RefCounted, frei: bool) -> void:
	if w and "zielt" in _spieler and _spieler.zielt > 0.5:
		_geschehen["gezielt"] = true
	if w and w.laden_rest > 0.0:
		_geschehen["geladen"] = true
	if not _jetzt.is_empty():
		_zeit += delta
		var weg: bool = (_getan(_jetzt.id, w) and _zeit > MINDESTENS) or (_jetzt.dauer > 0.0 and _zeit > _jetzt.dauer)
		if weg:
			_jetzt = {}
			_ruhe = 1.5
			create_tween().tween_property(self, "modulate:a", 0.0, 0.25)
		visible = frei or weg
		return
	if modulate.a <= 0.01:
		visible = false
	_ruhe -= delta
	_pruefen -= delta
	if _ruhe > 0.0 or _pruefen > 0.0 or not frei:
		return
	_pruefen = 0.25
	for h: Dictionary in Hinweise.LISTE:
		if not _erledigt.has(h.id) and _dran(h.id, w):
			if _getan(h.id, w):
				_merken(h.id) # weiß man offenbar schon
				continue
			_zeigen(h)
			return

func _merken(id: String) -> void:
	_erledigt[id] = true
	_sitzung.hinweis_gesehen(id)

func _zeigen(h: Dictionary) -> void:
	_merken(h.id)
	_jetzt = h
	_zeit = 0.0
	Bauteile.leeren(self)
	var satz := Bauteile.tastensatz(h.text, 28, Thema.HOLZ_DUNKEL)
	satz.alignment = FlowContainer.ALIGNMENT_CENTER
	satz.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(Bauteile.reihe(16, [Bauteile.bild(h.symbol, 60.0), satz]))
	# Erst im Baum kennen die Wörter ihre Schrift. Kurze Sätze bekommen eine schmale Tafel, lange brechen um.
	var breit := 0.0
	for c: Control in satz.get_children():
		breit += c.get_combined_minimum_size().x + 7.0
	satz.custom_minimum_size.x = minf(breit + 6.0, BREITE)
	reset_size()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)

func _da(art: String, ab_z := -140.0) -> bool:
	for b: RefCounted in _sitzung.brocken.values():
		if b.art == art and b.z > ab_z:
			return true
	return false

func _an_der_mauer() -> bool:
	for b: RefCounted in _sitzung.brocken.values():
		if b.steht and b.schaden > 0.0:
			return true
	return false

func _ich() -> Dictionary:
	return _sitzung.spieler.get(_sitzung.ich, {})

func _dran(id: String, w: RefCounted) -> bool:
	var t: RefCounted = _sitzung.team
	var pause: bool = _sitzung.phase == "pause"
	var welle: bool = _sitzung.phase == "welle"
	match id:
		"ausweichen", "durchbruch": return _geschehen.has(id)
		"aufhelfen": return _geschehen.has(id) and _sitzung.spieler.values().any(func(s: Dictionary) -> bool: return s.benommen > 0.0)
		"spannen": return w != null and w.art == "jagdbogen"
		"mauer": return welle and _an_der_mauer()
		"werfer": return welle and _da("werfer")
		"panzerling": return welle and _da("panzerling", -110.0)
		"schwachstelle": return welle and int(_ich().get("trifft", 0)) >= 1 and not _sitzung.brocken.is_empty()
		"zielen": return welle and int(_ich().get("schuesse", 0)) >= 6
		"nachladen": return w != null and w.art == "pistole" and w.kugeln <= 3 and w.laden_rest <= 0.0
		"wechseln": return t.d.waffen.size() > 1
		"stand": return pause and int(t.d.schmiede) == 0 and t.sperre("schmiede") == ""
		"skillpunkte": return pause and t.punkte_frei() > 0 and t.d.skills.is_empty()
		"stockwerk": return pause and int(t.d.stock) == 1 and t.anfuehrer_besiegt(1) and t.sperre("stockwerk") == ""
		"pistole": return pause and t.sperre("waffe:pistole") == ""
		"turm": return pause and t.d.tuerme.is_empty() and t.sperre("turm:schuetzenturm") == ""
		"glocke": return pause and _sitzung.rest > 7.0 and _sitzung.rest < 16.0 and int(t.d.statistik.wellen) >= 2
	return false

func _getan(id: String, w: RefCounted) -> bool:
	var t: RefCounted = _sitzung.team
	match id:
		"spannen": return int(_ich().get("schuesse", 0)) >= 2
		"aufhelfen": return _geschehen.has("geholfen")
		"mauer": return not _an_der_mauer()
		"schwachstelle": return int(_ich().get("schwach", 0)) >= 1
		"zielen": return _geschehen.has("gezielt")
		"nachladen": return _geschehen.has("geladen")
		"wechseln": return w != null and _zeit > 3.0 and w.art != "jagdbogen"
		"stand": return int(t.d.schmiede) > 0
		"skillpunkte": return not t.d.skills.is_empty()
		"stockwerk": return int(t.d.stock) > 1
		"pistole": return "pistole" in t.d.waffen
		"turm": return not t.d.tuerme.is_empty()
		"glocke": return _geschehen.has("gelaeutet") or _sitzung.phase != "pause"
	return false
