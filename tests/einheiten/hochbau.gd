extends "res://tests/pruefung.gd"
## Der Hochbau als Film: Der Plan ist fest, die Szene hängt nur an der Uhr, Überspringen endet wie Durchlaufen,
## und die Welt steht danach genau auf dem neuen Stockwerk, egal in welcher Reihenfolge Kauf und Ereignis ankommen.

const Plan := preload("res://src/oberflaeche/welt/hochbau_plan.gd")
const Welt := preload("res://src/oberflaeche/welt/welt.gd")
const Mauerwerk := preload("res://src/oberflaeche/welt/mauerwerk.gd")
const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")

## Steht für die Sitzung: nur das, was die Welt von ihr liest
class Sitzung extends Node:
	signal ereignis(name: String, werte: Array)
	signal team_geaendert
	var team: RefCounted
	var phase := "pause"
	var rest: float = Werte.BAU_DAUER

## Ein Begleiter des Baus, der nur mitzählt
class Zaehler extends RefCounted:
	var setzen := 0
	var stellen := 0
	var ende := 0
	var zeiten: Array[float] = []
	func bau_setzen(_plan: Dictionary, _alt_hoch: float, _grafik: int, _blitze: bool) -> void:
		setzen += 1
	func bau_stellen(t: float) -> void:
		stellen += 1
		zeiten.append(t)
	func bau_ende() -> void:
		ende += 1

func test_plan() -> void:
	var a := Plan.plan(2)
	gleich(var_to_str(a).hash(), var_to_str(Plan.plan(2)).hash(), "derselbe Plan bei jedem Aufruf, also auf jedem Rechner")
	ist(var_to_str(a).hash() != var_to_str(Plan.plan(3)).hash(), "jedes Stockwerk hat einen eigenen Plan")
	var s: float = 5.0 / 12.0
	for m: Array in [["ruck", 4.0], ["aufbau", 8.0], ["details", 18.0], ["stille", 22.5], ["schluss", 24.0], ["licht", 26.0], ["ende", 32.0]]:
		nahe(a.marken[m[0]], m[1] * s, "Marke %s liegt fest (Musik und Klang sind darauf gebaut)" % m[0])
	nahe(a.dauer, a.marken.ende, "der Film endet mit der letzten Marke")
	ist(Werte.BAU_DAUER >= a.dauer, "der Film (%.2f s) passt in die Phase bau (%.2f s)" % [a.dauer, Werte.BAU_DAUER])
	var vorher := -1.0
	var sortiert := true
	for sch: Dictionary in a.schlaege:
		sortiert = sortiert and sch.t >= vorher and sch.t > 0.0 and sch.t <= a.dauer
		vorher = sch.t
	ist(sortiert and not a.schlaege.is_empty(), "Schläge sind nach der Zeit geordnet und liegen im Film")
	nahe(Plan.hub(0.0), 0.0, "vor dem Ruck liegt die Krone auf")
	nahe(Plan.hub(a.dauer), Plan.STOCK_HOEHE, "am Ende ist die Mauer genau ein Stockwerk höher")
	nahe(Plan.hub(a.marken.schluss + 0.5), Plan.STOCK_HOEHE, "nach dem Schlussstein sitzt die Krone", 0.02)

func _zustand(w: Node3D) -> Array:
	var z := [snappedf(w.unten.position.y, 0.001), w.bau.laeuft, w._baut, w._stock, snappedf(w.himmel.umgebung.tonemap_exposure, 0.001)]
	for n: String in ["mauerstein wand", "nahstoff wand", "haus wand"]:
		for m in Netzbau.alle(n):
			z.append(snappedf(m.get_shader_parameter("kante"), 0.001))
	z.append(w.bau._steine.visible)
	for n: int in w.mauerwerk._schluss:
		var st: Node3D = w.mauerwerk._schluss[n][0]
		z.append([n, st.visible, st.position.snappedf(0.001), st.basis.is_equal_approx(Basis())])
	return z

func test_welt() -> void:
	await baum.process_frame # erst dann hängt alles wirklich im Baum
	var s := Sitzung.new()
	s.team = partie(1).team
	var w := Welt.new()
	baum.root.add_child(s)
	baum.root.add_child(w)
	w.einrichten(s, null)
	w.bau.set_process(false) # die Uhr stellt der Test
	w.set_process(false)
	var zaehler := Zaehler.new()
	w.bau.teile.append(zaehler)
	nahe(w.unten.position.y, -Werte.MAUER_HOEHE[1], "Stockwerk 1 steht")

	# Beim Gastgeber kommt erst der Kauf (Team geändert, Phase noch pause), dann das Ereignis: der Bau beginnt trotzdem unten
	s.team.d.stock = 2
	s.team_geaendert.emit()
	s.phase = "bau"
	s.ereignis.emit("hochbau", [2])
	ist(w.bau.laeuft, "der Bau läuft nach dem Ereignis")
	nahe(w.bau.alt_hoch, Werte.MAUER_HOEHE[1], "der Bau beginnt auf der alten Höhe")
	nahe(w.unten.position.y, -Werte.MAUER_HOEHE[1], "die Mauer steht zu Beginn noch auf der alten Höhe")
	gleich(zaehler.setzen, 1, "Begleiter werden einmal gesetzt")

	# Reine Funktion der Zeit, auch wenn die Zeit springt
	var bild := {}
	for t: float in [0.0, 1.0, 2.0, 5.0, 9.9, 10.05, 10.2, 12.0]:
		w.bau.stellen(t)
		bild[t] = _zustand(w)
		nahe(w.unten.position.y, -(Werte.MAUER_HOEHE[1] + Plan.hub(t)), "Höhe bei %.2f s folgt dem Plan" % t)
	for t: float in [12.0, 5.0, 10.05, 0.0, 9.9, 2.0, 10.2, 1.0]:
		w.bau.stellen(t)
		gleich(_zustand(w), bild[t], "bei %.2f s sieht es nach einem Zeitsprung genauso aus" % t)
	s.team_geaendert.emit() # mitten im Bau darf eine Meldung vom Team nichts verstellen
	gleich(_zustand(w), bild[1.0], "eine Meldung vom Team stört den Bau nicht")

	# Durchlaufen
	var marken := []
	w.bau.marke.connect(func(name: String) -> void: marken.append(name))
	var fertig := [0]
	w.bau.fertig.connect(func() -> void: fertig[0] += 1)
	w.bau.zeit = 0.0
	var schritte := 0
	while w.bau.laeuft and schritte < 2000:
		w.bau._process(0.05)
		w._process(0.05)
		schritte += 1
	ist(schritte < 2000 and not w.bau.laeuft, "der Bau geht von selbst zu Ende")
	nahe(schritte * 0.05, w.bau.plan.dauer, "er dauert so lange wie geplant", 0.06)
	gleich(marken, ["ruck", "aufbau", "details", "stille", "schluss", "licht", "titel", "ende"], "jede Marke kommt genau einmal, in der Reihenfolge")
	gleich([fertig[0], zaehler.ende], [1, 1], "fertig und bau_ende kommen genau einmal")
	nahe(w.unten.position.y, -Werte.MAUER_HOEHE[2], "danach steht die Mauer genau auf Stockwerk 2")
	var zeiten_steigen := true
	for i in range(1, zaehler.zeiten.size()):
		zeiten_steigen = zeiten_steigen and zaehler.zeiten[i] >= 0.0
	ist(zaehler.stellen >= schritte and zeiten_steigen, "Begleiter werden in jedem Bild gestellt")
	var durchgelaufen := _zustand(w)
	for m in Netzbau.alle("mauerstein wand"):
		nahe(m.get_shader_parameter("kante"), Mauerwerk.KANTE, "die Mauer ist nicht mehr gekappt")
	ist(w.mauerwerk._schluss.has(2) and w.mauerwerk._schluss[2][0].visible, "der Schlussstein von Stockwerk 2 sitzt")
	nahe(w.mauerwerk._schluss[2][0].position.y, Werte.MAUER_HOEHE[1] + Plan.SCHLUSS_HOEHE[0], "an seinem Ruheplatz")

	# Überspringen: gleich zu Beginn, mittendrin, kurz vor Schluss, auch doppelt. Endet wie Durchlaufen.
	for wann: float in [0.0, 0.1, 4.0, 10.02, 13.3]:
		w.stock_setzen(1)
		marken.clear()
		fertig[0] = 0
		zaehler.ende = 0
		s.phase = "bau"
		s.ereignis.emit("hochbau", [2])
		while w.bau.zeit < wann:
			w.bau._process(0.05)
			w._process(0.05)
		w.hochbau_ueberspringen()
		w.hochbau_ueberspringen()
		w._process(0.05)
		gleich(_zustand(w), durchgelaufen, "nach dem Überspringen bei %.2f s steht alles wie nach dem Durchlaufen" % wann)
		gleich(marken.size(), 8, "beim Überspringen bei %.2f s kommt jede Marke genau einmal" % wann)
		gleich([fertig[0], zaehler.ende], [1, 1], "beim Überspringen bei %.2f s kommen fertig und bau_ende genau einmal" % wann)
	s.phase = "pause"
	s.team_geaendert.emit()
	nahe(w.unten.position.y, -Werte.MAUER_HOEHE[2], "nach der Phase bau bleibt die Mauer auf Stockwerk 2")

	# Der nächste Bau beginnt, bevor der letzte zu Ende gezeigt ist
	w.stock_setzen(1)
	s.ereignis.emit("hochbau", [2])
	w.bau._process(3.0)
	s.team.d.stock = 3
	s.ereignis.emit("hochbau", [3])
	nahe(w.bau.alt_hoch, Werte.MAUER_HOEHE[2], "der zweite Bau beginnt auf Stockwerk 2")
	nahe(w.unten.position.y, -Werte.MAUER_HOEHE[2], "und die Mauer steht dazu auf Stockwerk 2")
	w.hochbau_ueberspringen()
	nahe(w.unten.position.y, -Werte.MAUER_HOEHE[3], "danach steht Stockwerk 3")
	ist(w.mauerwerk._schluss.has(3) and w.mauerwerk._schluss[2][0].visible and w.mauerwerk._schluss[3][0].visible, "beide Schlusssteine sitzen")
	w.queue_free()
	s.queue_free()

	# Wer mitten in der Phase bau dazukommt oder lädt, sieht gleich die fertige Mauer mit allen Schlusssteinen
	var s2 := Sitzung.new()
	s2.team = partie(1, {"stock": 3}).team
	s2.phase = "bau"
	var w2 := Welt.new()
	baum.root.add_child(s2)
	baum.root.add_child(w2)
	w2.einrichten(s2, null)
	nahe(w2.unten.position.y, -Werte.MAUER_HOEHE[3], "später Gast: die Mauer steht sofort auf dem neuen Stockwerk")
	ist(not w2.bau.laeuft, "später Gast: kein halber Bau")
	gleich(w2.mauerwerk._schluss.keys(), [2, 3], "später Gast: Schlusssteine für Stockwerk 2 und 3")
	s2.team_geaendert.emit()
	s2.phase = "pause"
	s2.team_geaendert.emit()
	nahe(w2.unten.position.y, -Werte.MAUER_HOEHE[3], "später Gast: bleibt so, wenn die Phase endet")
	w2.queue_free()
	s2.queue_free()
	await baum.process_frame

	# Die Welt verschwindet mitten im Film (Partie verlassen, Verbindung weg). Die Stoffe werden geteilt und überleben die Welt:
	# ihre Werte müssen trotzdem zurück in den Ruhezustand, sonst steht in der nächsten Welt eine Druckwelle auf der Wiese.
	var s3 := Sitzung.new()
	s3.team = partie(1).team
	var w3 := Welt.new()
	baum.root.add_child(s3)
	baum.root.add_child(w3)
	w3.einrichten(s3, null)
	w3.bau.set_process(false)
	w3.set_process(false)
	var ruhe := _stoffwerte()
	for wann: float in [0.9, 5.0, 10.4]:
		s3.team.d.stock = 2
		s3.phase = "bau"
		s3.ereignis.emit("hochbau", [2])
		w3.bau.stellen(wann)
		ist(_stoffwerte() != ruhe, "bei %.1f s sind die Stoffe der Welt in Bewegung" % wann)
		w3.bau.abbrechen()
		gleich(_anders(_stoffwerte(), ruhe), [], "Abbruch bei %.1f s: alle Stoffe sind wieder in Ruhe" % wann)
		ist(not w3.bau.laeuft, "Abbruch bei %.1f s: der Bau läuft nicht mehr" % wann)
		w3.stock_setzen(1)
	# Stockt das Bild, holt der Film auf: Er läuft der Partie höchstens kurz nach und ist mit der Bauphase zu Ende
	s3.ereignis.emit("hochbau", [2])
	s3.rest = Werte.BAU_DAUER - 6.0
	w3.bau._process(0.1)
	nahe(w3.bau.zeit, 6.0, "der Film springt der Partie hinterher")
	w3.bau._process(0.1)
	nahe(w3.bau.zeit, 6.1, "kleine Abweichungen bleiben, sonst zittert er")
	s3.phase = "pause"
	w3.bau._process(0.1)
	ist(not w3.bau.laeuft, "ist die Bauphase vorbei, ist es auch der Film")
	w3.stock_setzen(1)
	s3.phase = "bau"
	s3.rest = Werte.BAU_DAUER
	w3.mauerwerk._oeffnung(3.0, 1.0) # Durchbruch, und dann geht der Spieler zum Titelbild
	s3.ereignis.emit("hochbau", [2])
	w3.bau.stellen(10.4)
	baum.root.remove_child(w3) # so verlässt die Welt den Baum, wenn die Partie endet
	gleich(_anders(_stoffwerte(), ruhe), [], "Welt verschwindet mitten im Film: alle Stoffe sind wieder in Ruhe")
	w3.free()
	s3.queue_free()

func _anders(a: Dictionary, b: Dictionary) -> Array:
	return a.keys().filter(func(k: String) -> bool: return a[k] != b.get(k))

## Die Werte aller geteilten Stoffe, die man auch ohne Hochbau sieht (ohne die Schnittkante, die hängt an der Mauerhöhe).
## Stoffe, die nur der Film zeigt, sind danach unsichtbar: ihre Werte dürfen stehen bleiben.
func _stoffwerte() -> Dictionary:
	var z := {}
	for k: String in Netzbau._stoffe:
		if k.get_slice(" ", 0) in ["flugstein", "glut", "bauwolke", "baufunke", "strahl", "schein", "vogel"]:
			continue
		var m: ShaderMaterial = Netzbau._stoffe[k]
		for u: Dictionary in m.shader.get_shader_uniform_list():
			var wert: Variant = m.get_shader_parameter(u.name)
			if u.name != "kante" and typeof(wert) in [TYPE_FLOAT, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_COLOR, TYPE_INT, TYPE_BOOL]:
				z["%s %s" % [k, u.name]] = wert
	return z
