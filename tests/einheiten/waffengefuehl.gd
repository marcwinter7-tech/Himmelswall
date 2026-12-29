extends "res://tests/pruefung.gd"
## Rückstoß und Nachfedern sind nur Bild: Das Zielen darf sich dadurch nie verschieben.

const Feder := preload("res://src/oberflaeche/figuren/feder.gd")
const Kamera := preload("res://src/oberflaeche/figuren/spieler_kamera.gd")

func test_feder_ist_bei_jeder_bildrate_gleich() -> void:
	var werte := []
	for bilder: int in [15, 30, 60, 144]:
		var f := Feder.new(4.5, 0.4)
		f.stoss(Vector3(1.0, 0.0, 0.0), 0.3)
		for i in bilder:
			f.schritt(0.2 / bilder)
		werte.append(f.wert.x)
	for w: float in werte:
		ist(absf(w - werte[0]) < 0.0005, "nach 0,2 s überall gleich weit: %s" % [werte])

func test_feder_schlaegt_so_weit_aus_wie_bestellt() -> void:
	for d: float in [0.15, 0.4, 0.7]:
		var f := Feder.new(5.0, d)
		f.stoss(Vector3(0.0, 2.0, 0.0))
		var hoch := 0.0
		for i in 400:
			hoch = maxf(hoch, f.schritt(0.002).y)
		ist(absf(hoch - 2.0) < 0.02, "Dämpfung %s: Ausschlag %s" % [d, hoch])

func test_ohne_wackeln_kein_ueberschwingen() -> void:
	var f := Feder.new(5.0, 0.2, Vector3(1.0, 0.0, 0.0))
	var tief := 1.0
	for i in 300:
		tief = minf(tief, f.schritt(1.0 / 60.0, Vector3.ZERO, true).x)
	ist(tief >= -0.0001 and f.wert.length() < 0.001, "kommt ruhig an, tiefster Wert %s" % tief)

func _blick(k: Kamera, spannung: float) -> Vector3:
	k.stellen(1.0 / 60.0, Vector3(0, 0, 3), 0.4, -0.2, 0.0, "jagdbogen", 66.0, 0.0, 0.0, false, false, spannung)
	return -k.basis.z

func test_rueckstoss_verschiebt_das_zielen_nicht() -> void:
	var mit := Kamera.new()
	var ohne := Kamera.new()
	mit.rueckstoss(2.0, 0.03)
	var bewegt := false
	for i in 60:
		var a := _blick(mit, 1.0)
		var b := _blick(ohne, 0.0)
		ist(a.distance_to(b) < 0.00001 and mit.position.distance_to(ohne.position) < 0.00001, "Bild %d: Blickrichtung und Ort bleiben" % i)
		ist(is_equal_approx(mit.grund_fov, ohne.grund_fov), "Maustempo bleibt")
		bewegt = bewegt or absf(mit.fov - ohne.fov) > 0.5
	ist(bewegt, "man sieht den Rückstoß")
	mit.free()
	ohne.free()

func test_einstellung_wackeln_nimmt_den_rueckstoss_der_kamera_weg() -> void:
	var k := Kamera.new()
	k.wackeln_an = false
	k.rueckstoss(2.0, 0.03)
	for i in 20:
		_blick(k, 1.0)
		ist(is_equal_approx(k.fov, 66.0) and absf(k.rotation.z) < 0.00001, "Bild %d ruhig" % i)
	k.free()
