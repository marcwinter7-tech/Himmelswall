extends Node3D
## Münzen springen aus besiegten Brocken, hüpfen auf dem Boden und fliegen zum Spieler. Gutgeschrieben ist das Geld schon vorher.
## Jede ankommende Münze lässt den Geldbeutel in der Anzeige hüpfen.

signal angekommen

const Modelle := preload("res://src/oberflaeche/modelle.gd")
const Bewegung := preload("res://src/oberflaeche/anzeige/bewegung.gd")
const Muenzzahl := preload("res://src/oberflaeche/anzeige/muenzzahl.gd")
const ZAHL := 140
const FONTAENE := 1.0 ## ab dieser Weite ist es ein Anführer: Dann schießt eine ganze Fontäne hoch
const SCHWERE := 24.0
const NULL := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -500, 0))

var _mm: MultiMesh
var _teile: Array[Dictionary] = [] ## je Münze leer oder {ort, tempo, alter, warten, dreh, eile, boden, kippt, seite, groesse}
var _naechste := 0
var _fliegen := 0

func _init() -> void:
	var orte: Array[Transform3D] = []
	for i in ZAHL:
		orte.append(NULL)
		_teile.append({})
	var m := Modelle.menge("muenze", orte, self, Modelle.stoff(Color.WHITE, false, 1.0), 0.0, false)
	m.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	_mm = m.multimesh

## ort: Mitte des Brockens. weite: wie groß er ist, 0,4 beim Moosläufer, 1,4 beim Anführer
func werfen(ort: Vector3, zahl: int, weite: float) -> void:
	var gross := weite >= FONTAENE
	if gross:
		zahl = int(zahl * (1.3 if Bewegung.sparsam else 2.2))
	for i in zahl:
		var r := Vector2.from_angle(randf() * TAU) * sqrt(randf())
		var hoch := randf_range(17, 27) if gross else randf_range(8, 12) * (0.6 + weite * 0.4)
		if not _teile[_naechste].is_empty():
			_fliegen -= 1
		_teile[_naechste] = {"ort": ort + Vector3(r.x, randf(), r.y) * weite, "tempo": Vector3(r.x * 5.5, hoch, r.y * 5.5) * (1.0 if not gross else 1.35),
			"alter": -0.018 * i if gross else 0.0, "warten": (1.15 if gross else 0.62) + i * (0.028 if gross else 0.05), "dreh": randf() * TAU, "eile": randf_range(9, 17),
			"boden": ort.y - 3.1 * weite + 0.25, "kippt": randf_range(0.2, 1.1), "seite": randf_range(-1, 1), "groesse": 2.1 if gross else 1.2}
		_fliegen += 1
		_naechste = (_naechste + 1) % ZAHL

func schritt(delta: float, spieler_ort: Vector3) -> void:
	if _fliegen <= 0:
		return
	delta = minf(delta, 0.05)
	for i in ZAHL:
		var t := _teile[i]
		if t.is_empty():
			continue
		t.alter += delta
		if t.alter < 0.0: # die Fontäne schießt nacheinander hoch
			_mm.set_instance_transform(i, NULL)
			continue
		var g: float = _ploppen(t.alter) * t.groesse
		var streck := 1.0
		if t.alter < t.warten:
			_springen(t, delta)
		else:
			# Im Bogen zum Spieler: erst kurz hochziehen, dann immer schneller
			var a: float = t.alter - t.warten
			var hin: Vector3 = spieler_ort - t.ort
			var weit := hin.length()
			var richtung := hin / maxf(weit, 0.001)
			var quer := richtung.cross(Vector3.UP) * float(t.seite) * maxf(0.0, 1.0 - a * 1.4) * 7.0
			t.ort += richtung * minf(weit, (7.0 + a * a * 190.0 + a * 60.0) * delta) + (quer + Vector3(0, maxf(0.0, 1.0 - a * 1.8) * 12.0, 0)) * delta
			t.eile = minf(26.0, t.eile + delta * 22.0)
			streck = 1.0 + minf(0.35, a * 0.5)
			g *= clampf(weit / (6.0 * t.groesse), 0.2, 1.0)
			if weit < 1.2 or a > 4.0:
				_teile[i] = {}
				_fliegen -= 1
				_mm.set_instance_transform(i, NULL)
				angekommen.emit()
				get_tree().call_group(Muenzzahl.GRUPPE, "muenze_da")
				continue
		# In der Ferne größer, sonst sieht man sie nicht
		g *= clampf(spieler_ort.distance_to(t.ort) / 28.0, 0.35, 2.4)
		t.dreh += delta * t.eile
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, t.dreh) * Basis(Vector3.RIGHT, t.kippt) * Basis.from_scale(Vector3(g / streck, g * streck, g)), t.ort))

## Aus dem Nichts auf volle Größe, mit einem kleinen Überschwinger
static func _ploppen(alter: float) -> float:
	var a := minf(1.0, alter / 0.22)
	return 1.0 + 2.4 * pow(a - 1.0, 3.0) + 1.4 * pow(a - 1.0, 2.0)

func _springen(t: Dictionary, delta: float) -> void:
	t.tempo.y -= SCHWERE * delta
	t.ort += t.tempo * delta
	if t.ort.y < t.boden and t.tempo.y < 0.0: # aufprallen, jedes Mal niedriger
		t.ort.y = t.boden
		t.tempo = Vector3(t.tempo.x * 0.6, -t.tempo.y * 0.46, t.tempo.z * 0.6)
		t.eile *= 0.7
