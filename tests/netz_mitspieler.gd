extends SceneTree
## Ein Rechner im Netztest: Gastgeber oder Mitspieler mit Modell-Schütze, spielt im Zeitraffer. Aufgerufen von tests/netztest.sh.
## --name=A --host | --join=127.0.0.1, --port=NR, --wellen=N (nach so vielen Wellen Endstand ausgeben)
## --geht-nach=N (in Welle N mittendrin gehen), --signal=DATEI (Gastgeber legt sie in Welle 3 an), --warten=DATEI (erst dann beitreten)

const Sitzung := preload("res://src/netz/sitzung.gd")
const Modell := preload("res://tests/schuetze_modell.gd")
const TEMPO := 10.0
const SKILLS := ["zwei_finger", "schnelle_finger", "splitterpfeil", "adleraugen", "querschlaeger", "brandsatz"]

func _initialize() -> void:
	Engine.time_scale = TEMPO
	Engine.max_fps = 120
	var r := Rechner.new()
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		r.arg[p[0]] = p[1] if p.size() > 1 else "1"
	root.add_child(r)

## Zeigt dem Modell-Schützen die Sitzung so, wie er sonst die Partie sieht
class Sicht:
	var s: Sitzung
	var zufall := RandomNumberGenerator.new()
	var phase: String:
		get: return s.phase
	var team: RefCounted:
		get: return s.team
	var brocken: Array:
		get: return s.brocken.values()

	func geschossen(_nr: int) -> void:
		s.geschossen("jagdbogen", Vector3(0, 1.7, 1), Vector3(0, 0, -90), 9.0, 1.0)

	func treffer(_nr: int, id: int, waffe: String, ladung: float, schwach: bool, front: bool, weit: float, ort: Vector3) -> void:
		s.treffer(id, waffe, ladung, schwach, front, weit, ort)

class Rechner extends Node:
	var arg := {}
	var s := Sitzung.new()
	var sicht := Sicht.new()
	var modell: Modell
	var wellen := 0
	var fertig := false
	var denken := 1.0
	var gesehen := {}

	func _ready() -> void:
		sicht.s = s
		sicht.zufall.randomize()
		add_child(s)
		s.ereignis.connect(_ereignis)
		s.getrennt.connect(func(g: String) -> void: _sagen("GETRENNT " + g); _schluss(0.0 if fertig else 1.0))
		s.spieler_kommt.connect(func(nr: int) -> void: _sagen("KOMMT %d %s" % [nr, s.spieler[nr].name]))
		s.spieler_geht.connect(func(nr: int) -> void: _sagen("GEHT %d" % nr))
		s.schuss.connect(func(nr: int, _w: String, _o: Vector3, _t: Vector3, _f: float, _l: float) -> void: gesehen["schuss%d" % nr] = true)
		s.verbunden.connect(func() -> void: _sagen("DRIN nr=%d phase=%s brocken=%d" % [s.ich, s.phase, s.brocken.size()]))
		if arg.has("host"):
			if not s.gastgeben({}, arg.name, 0):
				_sagen("PORT BELEGT")
				get_tree().quit(1)
			s.team.d.welle = 2 # gleich mit dem ersten Anführer beginnen
			_sagen("OFFEN")
		else:
			while arg.has("warten") and not FileAccess.file_exists(arg.warten):
				await get_tree().process_frame
			s.beitreten(arg.join, arg.name, 0)
		modell = Modell.new(1, 0.85, 0.35, SKILLS)

	func _sagen(t: String) -> void:
		print("# %s %s" % [arg.name, t])

	func _ereignis(name: String, w: Array) -> void:
		gesehen[name] = true
		match name:
			"welle": wellen = s.team.d.statistik.wellen + s.team.d.statistik.durchbrueche + 1
			"erscheint":
				if arg.has("signal") and wellen == 3 and s.brocken.size() >= 2 and not FileAccess.file_exists(arg.signal):
					FileAccess.open(arg.signal, FileAccess.WRITE).store_string("los")
			"abstimmung":
				if not w[0].is_empty() and not s.ich in w[0].ja:
					s.stimme(true)
			"pause":
				if s.team.d.statistik.wellen + s.team.d.statistik.durchbrueche >= int(arg.wellen) and not fertig:
					fertig = true
					_endstand()

	func _endstand() -> void:
		var d := s.team.d.duplicate(true)
		d.erase("hinweise") # gehören jedem Rechner selbst
		d.erase("spielzeit") # läuft weiter
		_sagen("STAND " + JSON.stringify(d, "", true))
		var z := {}
		for nr: int in s.spieler:
			var p: Dictionary = s.spieler[nr]
			z[str(nr)] = [p.name, p.farbe, p.besiegt, snappedf(p.schaden, 0.01), p.schuesse, p.trifft, p.schwach]
		_sagen("SPIELER " + JSON.stringify(z, "", true))
		_sagen("GESEHEN " + " ".join(gesehen.keys()))
		_schluss(2.5 if arg.has("host") else 1.0)

	func _schluss(sekunden: float) -> void:
		await get_tree().create_timer(sekunden, true, false, true).timeout
		s.beenden()
		get_tree().quit()

	func _process(delta: float) -> void:
		if modell == null or not s.spieler.has(s.ich) or fertig:
			return
		s.lage(Vector3(sin(Time.get_ticks_msec() * 0.001) * 8.0, 0, 2.6), 0.3, -0.2, "jagdbogen", 0.5, 0.0)
		modell.schritt(sicht, delta)
		if arg.has("geht-nach") and wellen >= int(arg["geht-nach"]) and s.brocken.size() >= 2:
			_sagen("ICH GEHE phase=%s" % s.phase)
			fertig = true
			_schluss(0.0)
		denken -= delta
		if s.phase == "pause" and denken <= 0.0:
			denken = 0.8
			var k: String = modell.einkaufen(sicht)
			if k != "" and s.abstimmung.is_empty():
				s.kaufen(k)
			elif k == "" and s.abstimmung.is_empty():
				s.glocke()
