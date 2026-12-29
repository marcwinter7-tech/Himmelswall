extends "res://tests/pruefung.gd"

const Geschosse := preload("res://src/logik/geschosse.gd")
const Brocken := preload("res://src/logik/brocken.gd")
const Gelaende := preload("res://src/logik/gelaende.gd")
const HOCH := 17.0

func _brocken(art: String, z: float, x := 0.0) -> Brocken:
	var b := Brocken.new()
	b.id = 1
	b.art = art
	b.start_x = x
	b.ziel_x = x
	b.z = z
	b.einordnen(HOCH)
	return b

## Schießt und wartet, was daraus wird
func _schuss(waffe: String, von: Vector3, auf: Vector3, tempo: float, fall: float, ziele: Array, delta := 1.0 / 60.0) -> Dictionary:
	var g := Geschosse.new()
	g.neu(waffe, von, (auf - von).normalized() * tempo, fall)
	for i in 2000:
		var e := g.schritt(delta, ziele, HOCH)
		if not e.is_empty():
			return e[0]
	return {}

func test_schwachstelle() -> void:
	for art: String in Werte.BROCKEN:
		var b := _brocken(art, -40.0)
		var s := b.schwachpunkt()
		# von der Seite, von der die Schwachstelle frei liegt: vorn, sonst von oben hinten
		var frei: Vector3 = (s - b.mitte()).normalized()
		var e := _schuss("jagdbogen", s + frei * 25.0, s, 92.0, 0.0, [b])
		ist(e.get("art") == "brocken" and e.schwach, "%s: Schwachstelle getroffen" % art)

func test_front_des_panzerlings() -> void:
	var b := _brocken("panzerling", -40.0)
	var vorn := _schuss("jagdbogen", b.ort + Vector3(0, 1.4, 25), b.ort + Vector3(0, 1.4, 0), 92.0, 0.0, [b])
	gleich([vorn.art, vorn.schwach, vorn.front], ["brocken", false, true], "von vorn gepanzert")
	var hinten := _schuss("jagdbogen", b.ort + Vector3(0, 1.2, -25), b.ort + Vector3(0, 1.2, 0), 92.0, 0.0, [b])
	gleich([hinten.art, hinten.front], ["brocken", false], "von hinten nicht")
	b.front_weg = true
	ist(not _schuss("jagdbogen", b.ort + Vector3(0, 1.4, 25), b.ort + Vector3(0, 1.4, 0), 92.0, 0.0, [b]).front, "gebrochene Platte schützt nicht")

func test_panzerling_ruecken_von_der_mauer() -> void:
	# Panzerlinge gibt es ab Stockwerk 2, von dort oben muss man mit dem Bogen an den Splitter auf dem Rücken kommen
	for hoch: float in [Werte.MAUER_HOEHE[2], Werte.MAUER_HOEHE[3]]:
		for z in [-25.0, -45.0, -65.0, -85.0]:
			var b := _brocken("panzerling", z)
			b.einordnen(hoch)
			var von := Vector3(0, 1.7, 1)
			var gut := 0
			for dy in range(-10, 11):
				var g := Geschosse.new()
				g.neu("jagdbogen", von, Geschosse.vorhalt(von, b.schwachpunkt() + Vector3(0, dy * 0.1, 0), Vector3.ZERO, 92.0, 9.0) * 92.0, 9.0)
				var e := []
				while e.is_empty():
					e = g.schritt(1.0 / 60.0, [b], hoch)
				gut += int(e[0].art == "brocken" and e[0].schwach)
			ist(gut >= 4, "Höhe %d, %d m weit: %d von 21 Schüssen treffen die Schwachstelle" % [hoch, -z, gut])

func test_front_dreht_sich_mit() -> void:
	var b := _brocken("panzerling", -40.0)
	b.dreh = PI * 0.5 # schaut nach +x
	ist(_schuss("jagdbogen", b.ort + Vector3(25, 1.4, 0), b.ort + Vector3(0, 1.4, 0), 92.0, 0.0, [b]).front, "Front zeigt nach +x")
	ist(not _schuss("jagdbogen", b.ort + Vector3(-25, 1.2, 0), b.ort + Vector3(0, 1.2, 0), 92.0, 0.0, [b]).front, "Rücken nach -x")

func test_boden() -> void:
	var e := _schuss("jagdbogen", Vector3(0, 1.7, 1), Vector3(3, -HOCH, -50), 92.0, 9.0, [])
	gleich(e.art, "boden", "landet im Boden")
	nahe(e.ort.y, Gelaende.boden(e.ort.x, e.ort.z, HOCH), "genau auf der Wiese", 0.35)
	gleich(_schuss("pistole", Vector3(0, 1.7, 1), Vector3(0, 30, -50), 170.0, 0.0, []).art, "weg", "in den Himmel geschossen verschwindet")

func test_schnelle_kugeln_ueberspringen_nichts() -> void:
	# Bei 10 Bildern je Sekunde fliegt eine Kugel 17 Meter je Bild, ein Läufer ist 2 Meter dick
	for delta: float in [1.0 / 144.0, 1.0 / 60.0, 1.0 / 20.0, 1.0 / 10.0]:
		for i in 40:
			var b := _brocken("laeufer", -20.0 - i * 1.7, sin(i) * 15.0)
			var e := _schuss("pistole", Vector3(0, 1.7, 0.9), b.mitte(), 170.0, 0.0, [b], delta)
			ist(e.get("art") == "brocken", "trifft bei %d Bildern in %.0f m" % [roundi(1.0 / delta), -b.z])

func test_vorderster_zuerst() -> void:
	var vorn := _brocken("laeufer", -40.0)
	var hinten := _brocken("laeufer", -44.0)
	hinten.id = 2
	for ziele: Array in [[vorn, hinten], [hinten, vorn]]:
		gleich(_schuss("pistole", vorn.mitte() + Vector3(0, 0, 25), vorn.mitte(), 170.0, 0.0, ziele, 0.1).ziel, 1, "der vordere wird getroffen")

func test_vorhalt() -> void:
	for x: Array in [["laeufer", 92.0, 9.0], ["laeufer", 170.0, 2.0], ["anfuehrer1", 92.0, 9.0]]:
		var b := _brocken(x[0], -90.0, 10.0)
		b.einordnen(HOCH)
		var g := Geschosse.new()
		var von := Vector3(0, 1.7, 1)
		g.neu("jagdbogen", von, Geschosse.vorhalt(von, b.mitte(), b.bewegung(), x[1], x[2]) * x[1], x[2])
		var e := []
		while e.is_empty():
			b.z += Werte.BROCKEN[b.art].tempo / 60.0
			b.einordnen(HOCH)
			e = g.schritt(1.0 / 60.0, [b], HOCH)
		gleich(e[0].art, "brocken", "Vorhalten trifft %s" % x[0])
