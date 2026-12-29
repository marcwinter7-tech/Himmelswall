extends "res://werkzeuge/brockenbuehne.gd"
## Bühne für die Anführer, für Videos und Vergleiche. Aufruf wie werkzeuge/brockenbuehne.gd, dazu:
##   --art=anfuehrer1 bis anfuehrer3     --teil=1  welche Einstellung:
##   1 auftauchen und brüllen   2 gehen, Treffer, taumeln   3 an der Mauer zuschlagen und besiegt werden
##   4 zweiter Ruf vor der Mauer (Hügelkönig: Platte bricht, Wurf)   5 so sieht es der Spieler von der Mauer aus

const LANG := {"1": 6.4, "2": 6.6, "3": 7.6, "4": 8.0, "5": 9.0}

func _szene_nah() -> void:
	var art: String = arg.get("art", "anfuehrer1")
	var hoch := {"anfuehrer1": 3.4, "anfuehrer2": 4.4, "anfuehrer3": 6.2}[art] as float
	var teil: String = arg.get("teil", "1")
	var b := [null]
	var neu := func(x: float, z: float) -> void:
		b[0] = _neu(art, x, x, z, 0.0)
		b[0].leben = 1e6
		b[0].leben_max = 1e6
	match teil:
		"1":
			_dann(0.25, func() -> void:
				neu.call(4.0, -Werte.LAUFWEG)
				var ort: Vector3 = b[0].ort
				# feste Kamera, tief im Gras, er kommt auf uns zu
				_blick = func(_d: float) -> void:
					kamera.position = ort + Vector3(2.6, 0.55, 5.4) * hoch
					kamera.position.y = maxf(kamera.position.y, Gelaende.boden(kamera.position.x, kamera.position.z, 17.0) + 1.0)
					kamera.look_at(b[0].ort.lerp(ort, 0.5) + Vector3(0, hoch * 1.05, 0)))
		"2":
			_dann(0.05, func() -> void:
				neu.call(0.0, -100.0)
				_folgen(b[0], Vector3(4.2, 0.6, 2.6) * hoch, hoch * 0.95, true))
			for t: float in [3.0, 3.4, 5.9]:
				_dann(t, func() -> void: _treffen(b[0], "treffer", 6.0))
			_dann(4.2, func() -> void: _treffen(b[0], "schwach", 18.0))
		"3":
			for l: Node in root.find_children("*", "DirectionalLight3D", true, false):
				l.rotation_degrees = Vector3(-40, 140, 0) # sonst steht er im Schatten der Mauer und man sieht nichts
			_dann(0.05, func() -> void:
				neu.call(-6.0, -9.0 if art != "anfuehrer3" else -10.5)
				_folgen(b[0], Vector3(3.6, 0.7, -1.0) * hoch, hoch * 0.95, true))
			_dann(6.0, func() -> void: _treffen(b[0], "schwach", 1e7))
		"4":
			_dann(0.05, func() -> void:
				neu.call(0.0, -49.0 if art != "anfuehrer3" else -66.0)
				_folgen(b[0], Vector3(1.6, 0.9, 4.2) * hoch, hoch * 1.0, true))
			if art == "anfuehrer3":
				_dann(4.8, func() -> void:
					b[0].leben = b[0].leben_max * 0.5
					_treffen(b[0], "front", 10.0))
		"5":
			# vorn an der Kante, dichter heran, damit man den Splitter beurteilen kann. --ab=-20 fängt näher an der Mauer an
			_blick = func(_d: float) -> void:
				kamera.fov = 30.0
				kamera.position = Vector3(0.0, 1.7, 0.3)
				if b[0]:
					kamera.look_at(b[0].ort + Vector3(0.0, hoch * 1.1, 0.0))
			_dann(0.05, func() -> void: neu.call(4.0, float(arg.get("ab", "-58"))))
			for i in 9:
				_dann(1.0 + i * 0.8, func() -> void: _pfeil(b[0], "schwach" if i % 3 == 2 else "treffer", 8.0))
	arg["dauer"] = arg.get("dauer", str(LANG[teil]))
