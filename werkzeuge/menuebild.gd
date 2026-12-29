extends SceneTree
## Zeigt ein Menü oder die Anzeige mit gestelltem Spielstand und macht ein Bild davon.
## Aufruf: xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy -s werkzeuge/menuebild.gd --windowed --resolution 1920x1080 -- --bild=/tmp/x.png --was=anzeige
## --was: anzeige, stand, tuerme, mauer, karte, titel, spielen, mitspielen, name, pause, einstellungen, schluss, uebersicht
## Dazu: --stock=2 --muenzen=130 --punkte=3 --schmiede=3 --waffen=jagdbogen,pistole --turm --skills=zwei_finger:1 --spieler=3 --lage=welle|pause|anfuehrer|durchbruch|benommen|abstimmung
## --bilder=20 (so viele Bilder abwarten) --zeig=ID (Kärtchen eines Skills) --zoom=0.2 --farbenblind --taste=ui_down,ui_down

const Eingaben := preload("res://src/eingaben.gd")
const Einstellungen := preload("res://src/speichern/einstellungen.gd")
const Sitzung := preload("res://src/netz/sitzung.gd")
const Team := preload("res://src/logik/team.gd")
const Waffe := preload("res://src/logik/waffe.gd")
const Brocken := preload("res://src/logik/brocken.gd")
const MENUES := "res://src/oberflaeche/menues/"

var arg := {}
var sitzung: Node
var einstellungen := Einstellungen.new()
var ebene := CanvasLayer.new()

class Puppe extends Node:
	signal treffer_gelandet(schwach: bool)
	signal benutzen_moeglich(was: String)
	var gesperrt := false
	var waffe: RefCounted
	var helfen := 0.0
	var zielt := 0.0

class SitzungMitNetz extends "res://src/netz/sitzung.gd":
	func adressen() -> Dictionary:
		return {"lokal": ["192.168.178.42"], "internet": "203.0.113.7", "port": 24710, "status": "offen", "text": "Offen für Freunde aus dem Internet."}

class Ablage extends RefCounted:
	static func uebersicht() -> Array:
		return [{"leer": false, "stock": 3, "spielzeit": 1290.0, "datum": "29.12.2026, 18:42 Uhr", "gesperrt": false}, {"leer": false, "stock": 1, "spielzeit": 95.0, "datum": "28.12.2026, 21:05 Uhr", "gesperrt": false}, {"leer": true, "stock": 0, "spielzeit": 0.0, "datum": "", "gesperrt": false}]
	static func loeschen(_platz: int) -> void:
		pass

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	Eingaben.anlegen()
	einstellungen.werte.name = "" if arg.was == "name" else "Tom"
	einstellungen.werte.farbenblind = arg.has("farbenblind")
	_hintergrund()
	ebene.layer = 5
	root.add_child(ebene)
	_sitzung_stellen()
	await process_frame
	var ding := _aufbauen()
	for i in int(arg.get("bilder", "8")):
		await process_frame
	for t: String in arg.get("taste", "").split(",", false):
		for an: bool in [true, false]:
			var e := InputEventAction.new()
			e.action = t
			e.pressed = an
			root.push_input(e)
			await process_frame
	if ding and arg.has("zoom"):
		ding.karte.vergroessern(float(arg.zoom))
	if ding and arg.has("zeig"):
		ding.karte.anschauen(arg.zeig)
	for i in 40 if arg.has("taste") or arg.has("zeig") or arg.has("zoom") else 1:
		await process_frame
	if arg.has("bild"):
		root.get_texture().get_image().save_png(arg.bild)
	quit()

func _hintergrund() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("#6fa9dd"), Color("#cfe4ee"), Color("#8dbb58"), Color("#5f8f3c")])
	g.offsets = PackedFloat32Array([0.0, 0.52, 0.55, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = t
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var u := CanvasLayer.new()
	u.layer = -1
	u.add_child(r)
	root.add_child(u)

func _sitzung_stellen() -> void:
	var d := Team.neu()
	d.stock = int(arg.get("stock", "2"))
	d.kampf_stock = d.stock
	d.welle = int(arg.get("welle", "2"))
	d.muenzen = float(arg.get("muenzen", "130"))
	d.schmiede = int(arg.get("schmiede", "3"))
	d.werkstatt = int(arg.get("werkstatt", "0"))
	d.punkte = int(arg.get("punkte", "3"))
	d.stimmung = float(arg.get("stimmung", "1"))
	d.waffen = Array(arg.get("waffen", "jagdbogen").split(","))
	d.tuerme = [{"art": "schuetzenturm", "platz": 0}] if arg.has("turm") else []
	for s: String in arg.get("skills", "").split(",", false):
		d.skills[s.get_slice(":", 0)] = int(s.get_slice(":", 1))
	d.anfuehrer = range(1, int(arg.get("besiegt", str(d.stock - 1))) + 1)
	d.hinweise = [] if arg.has("hinweise") else ["spannen", "schwachstelle", "zielen", "mauer", "panzerling", "werfer", "wechseln", "stand", "skillpunkte", "stockwerk", "pistole", "turm", "glocke", "durchbruch", "ausweichen", "nachladen", "aufhelfen", "laeuten"]
	d.spielzeit = 754.0
	d.statistik = {"besiegt": 87, "verdient": 912.0, "wellen": 9, "durchbrueche": 1, "schuesse": 210, "treffer": 151, "schwach": 58, "kaeufe": 14}
	sitzung = SitzungMitNetz.new() if arg.get("spieler", "1") != "1" else Sitzung.new()
	root.add_child(sitzung)
	sitzung.starten(d, "Tom", 1)
	var wer := [["Tom", 1], ["Mia", 0], ["Jonas", 2], ["Annegret", 3]]
	for i in int(arg.get("spieler", "1")):
		sitzung._partie.beitreten(i + 1, wer[i][0])
		sitzung._spieler_neu(i + 1, wer[i][0], wer[i][1])
		for k: Array in [["besiegt", 40 - i * 9], ["schaden", 1840.0 - 300 * i], ["schuesse", 90 - i * 5], ["trifft", 66 - i * 8], ["schwach", 25 - i * 4]]:
			sitzung._partie.spieler[i + 1][k[0]] = k[1]
	sitzung.allein = arg.get("spieler", "1") == "1"

func _aufbauen() -> Node:
	var spieler := Puppe.new()
	spieler.waffe = Waffe.new(sitzung.team.d.waffen[-1], sitzung.team)
	root.add_child(spieler)
	if not arg.was in ["titel", "spielen", "mitspielen", "name"]:
		var anzeige: Node = load("res://src/oberflaeche/anzeige/anzeige.gd").new()
		root.add_child(anzeige)
		anzeige.einrichten(sitzung, einstellungen, null, spieler)
	spieler.gesperrt = not arg.was in ["anzeige", "uebersicht"]
	_lage(arg.get("lage", "pause"), spieler)
	var datei: String = {"stand": "standmenue", "tuerme": "standmenue", "mauer": "standmenue", "karte": "standmenue", "titel": "titelbild", "spielen": "titelbild", "mitspielen": "titelbild", "name": "titelbild",
		"pause": "pausenmenue", "einstellungen": "einstellungsmenue", "schluss": "schlusstafel"}.get(arg.was, "")
	if datei == "":
		if arg.was == "uebersicht":
			Input.action_press("uebersicht")
		return null
	var m: Control = load(MENUES + datei + ".gd").new()
	ebene.add_child(m)
	match datei:
		"titelbild":
			m.einrichten(einstellungen, null, Ablage)
			if arg.was in ["spielen", "mitspielen"]:
				m.seite(arg.was)
		"einstellungsmenue":
			m.einrichten(einstellungen, null)
			m.oeffnen()
		_:
			m.einrichten(sitzung, einstellungen, null)
			m.oeffnen()
	if datei == "standmenue":
		m.reiter({"stand": 0, "tuerme": 1, "mauer": 2, "karte": 3}[arg.was])
	return m

func _lage(lage: String, spieler: Puppe) -> void:
	var p: RefCounted = sitzung._partie
	match lage:
		"welle", "anfuehrer", "benommen":
			if lage == "anfuehrer":
				sitzung.team.d.welle = sitzung.team.wellen_zahl() - 1
			p.welle_starten()
			for i in 200:
				p.schritt(0.1)
			p.mauer *= 0.24 if lage == "benommen" else 0.7
			spieler.waffe.ladung = 0.7
			spieler.waffe.kugeln = maxi(0, spieler.waffe.kugeln - 3)
			spieler.treffer_gelandet.emit(true)
			if lage == "anfuehrer":
				for b: Brocken in p.brocken:
					b.leben *= 0.62
			if lage == "benommen":
				p.spieler[1].benommen = 3.4
				for nr: int in p.spieler:
					if nr == 3:
						p.spieler[nr].benommen = 3.0
		"durchbruch": p._durchbruch()
		"abstimmung": p.kaufen(2, "stockwerk")
		"pause": spieler.benutzen_moeglich.emit("stand")
	if arg.was == "anzeige": sitzung._melden("gekauft", [mini(2, sitzung.spieler.size()), "schmiede"])
	if arg.has("getroffen"):
		sitzung.ereignis.emit("getroffen", [1, 2])
