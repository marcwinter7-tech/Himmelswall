extends "res://src/oberflaeche/kampf/bewegung/grund.gd"
## Die drei Anführer: riesig, träge, jeder Schritt mit Gewicht, Auftritt mit Brüllen. Alle teilen sich diese Datei,
## Eigenheiten stehen in ART. Was die Werte am Körper bewirken, steht in assets/shader/brocken/anfuehrer.gdshaderinc.

const FIGUR := preload("res://assets/shader/brocken/anfuehrer.gdshader")
const UMRISS := preload("res://assets/shader/brocken/anfuehrer_umriss.gdshader")

## nr: Platz in den Tabellen des Shaders, schritt: Meter je Schritt, hieb: Schläge je Sekunde, schlag: Stelle im Hieb, an der er einschlägt,
## pause: Atempause zwischen zwei Hieben, lid und brauen: so schaut er, wenn nichts ist,
## fuss: so weit seitlich setzt er auf, faust: Einschlag an der Mauer, gemessen von 1,2 m Höhe und 1,2 m vor ihm
const ART := {
	"anfuehrer1": {"nr": 0, "schritt": 2.9, "hieb": 0.62, "schlag": 0.56, "pause": [0.35, 0.9], "lid": 0.42, "brauen": 0.1, "fuss": 1.3, "faust": Vector3(0.0, -0.2, 2.6)},
	"anfuehrer2": {"nr": 1, "schritt": 3.3, "hieb": 0.80, "schlag": 0.50, "pause": [0.10, 0.5], "lid": 0.12, "brauen": -0.5, "fuss": 1.4, "faust": Vector3(1.8, 3.0, 3.2)},
	"anfuehrer3": {"nr": 2, "schritt": 4.3, "hieb": 0.50, "schlag": 0.62, "pause": [0.40, 1.0], "lid": 0.18, "brauen": -0.1, "fuss": 2.0, "faust": Vector3(4.2, 3.2, 4.2)},
}
const WEIT := 6.0 ## Meter, um die ausgebreitete Arme über die Maße des Modells hinausragen
const RUF_DAUER := 3.1 ## so lang ist auch der Klang
const RUF_NAH := -46.0 ## so nah vor der Mauer brüllt er noch einmal zu uns hoch
const TAUMEL_PAUSE := 1.5 ## Sekunden, bis ihn der nächste Treffer auf den Splitter wieder ganz aus dem Tritt bringt
const WURF_LOS := 0.6 ## wie im Shader: Stelle im Wurf, an der er loslässt
const WURF_VOR := 1.45 ## Sekunden Ausholen
const WURF_NACH := 1.0

var _art := {}
var _ruf := 0.0 ## 0 = still, sonst 0..1
var _ruf_nah := false ## hat den zweiten Ruf schon hinter sich
var _wut := 0.0
var _wut_soll := 0.0
var _wurf := 0.0
var _wurf_uhr := INF ## läuft wie die Wurfuhr der Regeln, damit das Ausholen vor dem Wurf kommt. Mitspieler kennen die echte Uhr nicht und zählen selbst.
var _kopf := Feder.new(38.0, 7.5, 0.6)
var _kopf_ziel := Vector3.ZERO ## drehen, nicken, neigen
var _schau_rest := 1.0
var _arme := Feder.new(30.0, 4.2, 0.35)
var _taumel_rest := 0.0
var _seite_fuss := 1.0 ## welcher Fuß zuletzt aufgesetzt hat
var _abbruch := false ## ein Treffer auf den Splitter hat ihn beim Ausholen erwischt
var _zuck_rest := 0.0

func _init() -> void:
	gang_wechsel = 1.8
	kurven_lage = 1.2
	wucht = 0.30
	halt_dauer = 0.09
	taumel_dauer = 1.25
	hieb_wucht = 1.2
	schritt_wucht = 1.0
	auftauch_dauer = 2.4
	tod_dauer = 1.15
	koerper = Feder.new(60.0, 6.5, 0.20)
	locker = Feder.new(42.0, 3.6, 0.45)

func einrichten(f: MeshInstance3D, b: RefCounted, frisch: bool) -> void:
	_art = ART[b.art]
	takt_je_meter = PI / _art.schritt / (0.94 + 0.12 * eigen) # genau so, dass kein Fuß rutscht
	hieb_tempo = _art.hieb
	hieb_treffer = _art.schlag
	if Werte.BROCKEN[b.art].has("wurf") and frisch:
		_wurf_uhr = Werte.BROCKEN[b.art].wurf_takt * 0.5
	if b.front_weg:
		_wut = 1.0
		_wut_soll = 1.0
	_ruf_nah = b.z > RUF_NAH
	super(f, b, frisch)
	f.extra_cull_margin = WEIT # sonst verschwindet er am Bildrand, wenn er die Arme ausbreitet

func schritt(delta: float, weg: float, vor: bool, dreht: float) -> void:
	if halt <= 0.0:
		var d := minf(delta, 0.1)
		_taumel_rest -= d
		_zuck_rest -= d
		_wut = move_toward(_wut, _wut_soll, d * 0.8)
		if tod < 0.0:
			_rufen(d)
			_wurf_schritt(d)
		_kopf_schritt(d)
	super(delta, weg, vor, dreht)

## Wie in der Grundlage, nur mit schweren Schritten: "stampft" statt "schritt", und alles Lockere sackt nach
func _laufen(delta: float, weg: float, vor: bool, dreht: float) -> void:
	gang = move_toward(gang, 1.0 if weg > delta * 0.4 and vor else 0.0, delta * gang_wechsel)
	var alt := takt
	takt += (minf(weg, 1.0) if vor else -weg * 0.4) * takt_je_meter * (0.94 + 0.12 * eigen)
	kurve = lerpf(kurve, clampf(dreht * kurven_lage, -0.22, 0.22), 1.0 - exp(-delta * 5.0))
	# Bremsen und Anlaufen: der Körper nickt, das Lockere schwappt mit
	var neu := lerpf(_tempo, (weg if vor else -weg) / maxf(delta, 0.001), 1.0 - exp(-delta * 10.0))
	var ruck := clampf(neu - _tempo, -1.0, 1.0)
	_tempo = neu
	koerper.tempo.z -= ruck * 0.5 * wucht
	locker.tempo.z -= ruck * 0.9
	if gang > 0.5 and da >= 0.6 and floori(alt / PI) != floori(takt / PI):
		_seite_fuss = -1.0 if posmod(floori(takt / PI), 2) == 0 else 1.0
		meldet.emit("stampft", schritt_wucht)
		locker.tempo.y -= 1.5
		_arme.tempo.y -= 1.2

## Wo es gerade aufschlägt, von der Figur aus gesehen (x rechts, z vorn). Für Staub und Erde.
func wo(was: String) -> Vector3:
	if was == "hieb":
		return _art.faust * Vector3(seite, 1.0, 1.0)
	if was == "stampft" and da >= 0.6 and tod < 0.0: # beim Auftauchen und Einbrechen bebt es unter ihm
		return Vector3(_seite_fuss * float(_art.fuss), 0.0, float(_art.schritt) * 0.62)
	return Vector3.ZERO

## Wo er den Stein loslässt, von der Figur aus gesehen
func abwurf() -> Vector3:
	return Vector3(4.4, 11.5, 2.5)

func _hauen(delta: float) -> void:
	if _abbruch: # aus dem Ausholen gerissen: Die Faust sinkt zurück
		hieb = move_toward(hieb, 0.0, delta * 1.6)
		_abbruch = hieb > 0.0
		return
	if hieb <= 0.0:
		if _ruf > 0.0 or _wurf > 0.0 or taumel > 0.35 or not brocken.steht or brocken.schaden <= 0.0:
			return # eins nach dem anderen
		_hieb_pause -= delta
		if _hieb_pause > 0.0:
			return
		seite = -seite
	var alt := hieb
	hieb += delta * hieb_tempo
	if alt < hieb_treffer and hieb >= hieb_treffer:
		meldet.emit("hieb", hieb_wucht)
		locker.tempo += Vector3(0.0, -2.5, 3.5)
	if hieb >= 1.0:
		hieb = 0.0
		_hieb_pause = randf_range(_art.pause[0], _art.pause[1]) * (1.0 - 0.6 * _wut)

func _auftauchen(delta: float) -> void:
	var alt := da
	super(delta)
	if da < 0.6 and fmod(da * 9.0, 1.0) < fmod(alt * 9.0, 1.0):
		meldet.emit("stampft", 0.8) # die Fäuste und der Rücken brechen durch die Wiese
	if alt < 0.52 and da >= 0.52:
		meldet.emit("stampft", 1.3)
	if alt < 0.9 and da >= 0.9:
		_ruf_los(1.0)

# --- Brüllen ---

func _ruf_los(staerke: float) -> void:
	if _ruf <= 0.0 and tod < 0.0:
		_ruf = 0.001
		meldet.emit("ruf", staerke)

func _rufen(delta: float) -> void:
	if not _ruf_nah and brocken.z > RUF_NAH and da >= 1.0 and _ruf <= 0.0 and _wurf <= 0.0 and taumel <= 0.0:
		_ruf_nah = true
		_ruf_los(0.8)
	if _ruf <= 0.0:
		return
	var alt := _ruf
	_ruf += delta / RUF_DAUER
	if alt < 0.26 and _ruf >= 0.26:
		locker.tempo += Vector3(0.0, 1.5, -4.0)
	if _ruf > 0.26 and _ruf < 0.82:
		# Der ganze Bewuchs flattert im eigenen Gebrüll
		locker.tempo += Vector3(sin(uhr * 41.0) * 30.0, cos(uhr * 53.0) * 16.0, -9.0) * delta
	if _ruf >= 1.0:
		_ruf = 0.0

func platte_weg() -> void:
	super()
	_wut_soll = 1.0
	koerper.tempo += Vector3(0.0, 0.0, -1.6)
	_ruf = 0.0
	if da >= 1.0:
		_ruf_los(0.8)

# --- Wurf ---

func _wurf_schritt(delta: float) -> void:
	if brocken.wurf > 0.0 and tod < 0.0:
		_wurf_uhr = brocken.wurf_rest # wer die Partie leitet, kennt die echte Uhr
	elif _wurf_uhr != INF and brocken.z > -115.0:
		_wurf_uhr -= delta
	if _wurf <= 0.0:
		if _wurf_uhr < WURF_VOR and _wurf_uhr > 0.2 and hieb <= 0.0 and _ruf <= 0.0:
			_wurf = 0.001
			meldet.emit("holt_aus", 1.0)
		return
	if _wurf < WURF_LOS:
		# Der Stein fliegt, wenn die Regeln es melden. Bis dahin hält er ihn über dem Kopf.
		_wurf = minf(maxf(_wurf, WURF_LOS * (1.0 - _wurf_uhr / WURF_VOR)), WURF_LOS - 0.055)
		if _wurf_uhr < -0.6: # doch kein Wurf, zum Beispiel weil die Welle vorbei ist
			_wurf_uhr = INF
			_wurf = 0.0
	else:
		_wurf += delta * (1.0 - WURF_LOS) / WURF_NACH
		if _wurf >= 1.0:
			_wurf = 0.0

func werfen() -> void:
	_wurf = WURF_LOS
	_wurf_uhr = Werte.BROCKEN[brocken.art].get("wurf_takt", 7.0)
	locker.tempo.z += 2.0
	_arme.tempo.z += 1.0

# --- Kopf und schwere Arme ---

func _kopf_schritt(delta: float) -> void:
	_schau_rest -= delta
	if _schau_rest <= 0.0:
		_schau_rest = randf_range(1.8, 4.5)
		var weit := 0.42 if _art.nr != 2 else 0.22
		_kopf_ziel.x = randf_range(-weit, weit) if randf() < 0.65 else 0.0
		_kopf_ziel.z = randf_range(-0.10, 0.10) if _art.nr != 2 else 0.0
	# Je näher er kommt, desto mehr schaut er zu uns auf die Mauer hoch
	var nah := smoothstep(-70.0, -8.0, float(brocken.z))
	_kopf_ziel.y = -nah * (0.30 if _art.nr != 2 else 0.10)
	var ziel := _kopf_ziel
	if hieb > 0.0 or _ruf > 0.0 or _wurf > 0.0 or tod >= 0.0:
		ziel.x = 0.0
		ziel.z = 0.0
	_kopf.tempo += ziel * _kopf.hart * delta # verschiebt die Ruhelage der Feder
	var alt := koerper.tempo
	var teile := 2 if delta > 0.025 else 1
	for i in teile:
		_kopf.schritt(delta / teile)
		_arme.schritt(delta / teile)
	_arme.tempo -= Vector3(alt.x, 0.0, alt.z) * delta * 2.0

# --- Treffer ---

func treffer(wie: String, richtung: Vector3) -> void:
	blitz = (1.0 if wie == "schwach" else 0.65) * (1.0 if blitze else MATT)
	if da < 1.0 or tod >= 0.0:
		return
	var r := Vector3(richtung.x, 0.0, richtung.z)
	# An der Mauer bringt ihn nur ab und zu ein Treffer aus dem Ausholen, sonst sähe man ihn nie zuschlagen
	var frei := hieb <= 0.0 or (hieb < 0.38 and _taumel_rest < -2.0)
	if wie == "schwach" and _taumel_rest <= 0.0 and _ruf <= 0.0 and _wurf <= 0.0 and frei:
		_abbruch = hieb > 0.0
		# Aus dem Tritt gebracht: kurz einfrieren, dann rudern die Arme, die Knie geben nach. Nur fürs Auge.
		_taumel_rest = TAUMEL_PAUSE
		halt = halt_dauer
		taumel = 1.0
		koerper.tempo += Vector3(r.x * 1.5, -0.7, r.z * 1.7)
		locker.tempo += r * 3.5 + Vector3(0.0, 1.5, 0.0)
		_kopf.tempo += Vector3(signf(r.x) * 1.5, -2.6, r.x * 1.8)
		_arme.tempo += Vector3(r.x, 0.6, r.z) * 1.4
		schreck = 0.7
		meldet.emit("taumeln", 1.0)
		return
	# Kleine Geschosse bewegen einen Berg kaum: Der Kopf ruckt, das Moos zittert. Viele kurz nacheinander summieren sich nicht.
	var k := 1.0 if _zuck_rest <= 0.0 else 0.25
	_zuck_rest = 0.22
	var stark: float = {"schwach": 1.6, "explosion": 1.5, "front": 0.5}.get(wie, 1.0) * k
	koerper.tempo += Vector3(r.x * 0.45, 0.0, r.z * 0.45) * stark
	locker.tempo += (r * 1.3 + Vector3(0.0, 0.5, 0.0)) * stark
	_kopf.tempo += Vector3(r.x * 0.5, -0.7, r.x * 0.9) * stark * (1.0 if _art.nr != 2 else 0.5)
	if wie != "front":
		schreck = maxf(schreck, 0.12)
		_lid_zeit = minf(_lid_zeit, 0.03)

func sterben(_wie: String, richtung: Vector3) -> bool:
	tod = 0.0
	tod_art = 0
	halt = 0.12
	_abbruch = false
	blitz = 1.0 if blitze else MATT
	koerper.tempo += Vector3(richtung.x, 0.0, richtung.z) * 0.9
	locker.tempo += richtung * 3.0
	meldet.emit("taumeln", 1.0)
	return true

func _sterben(delta: float) -> void:
	var alt := tod
	super(delta)
	_ruf = _ausklingen(_ruf, 0.3, delta)
	_wurf = _ausklingen(_wurf, WURF_LOS, delta)
	taumel = move_toward(taumel, 0.0, delta * 3.0)
	if alt < 0.52 and tod >= 0.52:
		meldet.emit("stampft", 1.3) # er bricht ein
		locker.tempo.y -= 4.0
	if tod > 0.45:
		locker.tempo += Vector3(sin(uhr * 60.0), 0.0, cos(uhr * 47.0)) * 40.0 * tod * delta

func platz_hoehe() -> float:
	return [-1.0, -0.8, -2.0][_art.nr]

# --- Miene ---

func _miene(delta: float) -> void:
	schreck = maxf(0.0, schreck - delta)
	_zwinkern -= delta
	if _zwinkern <= 0.0:
		_zwinkern = randf_range(2.2, 5.5)
		_lid_zeit = 0.0
	_lid_zeit += delta
	blick = lerpf(blick, clampf(_kopf_ziel.x * 2.5, -1.0, 1.0), 1.0 - exp(-delta * 9.0)) # erst schauen die Augen, dann dreht sich der Kopf
	var wach: float = clampf(maxf(maxf(hieb, _ruf) * 8.0, maxf(schreck, _wurf) * 6.0), 0.0, 1.0)
	wach = maxf(wach, _wut)
	var zu := clampf(1.0 - absf(_lid_zeit - 0.12) / 0.12, 0.0, 1.0) # große Augen blinzeln langsamer
	var soll_brauen: float = lerpf(_art.brauen, -0.8, _wut)
	var soll_maul := 0.0
	var ruht: float = lerpf(_art.lid, 0.0, wach)
	if hieb > 0.0:
		soll_brauen = -1.0
		soll_maul = 0.55 * smoothstep(hieb_treffer - 0.25, hieb_treffer - 0.05, hieb) * (1.0 - smoothstep(hieb_treffer + 0.1, 0.9, hieb))
	if _wurf > 0.0:
		soll_brauen = -1.0
		soll_maul = 0.5 if _wurf > 0.5 and _wurf < 0.75 else 0.0
	if _ruf > 0.0:
		soll_brauen = -1.0
		if _ruf < 0.24:
			ruht = 0.6 * smoothstep(0.0, 0.1, _ruf) # Augen zu beim Luftholen
	if taumel > 0.0 or schreck > 0.0:
		soll_brauen = 1.0
		soll_maul = 0.5 if taumel > 0.0 else soll_maul
	if tod >= 0.0:
		soll_brauen = 1.0
		ruht = 0.75 * smoothstep(0.45, 0.8, tod)
		zu = 0.0
	lid = maxf(zu, lerpf(lid, ruht, 1.0 - exp(-delta * 12.0)))
	brauen = lerpf(brauen, soll_brauen, 1.0 - exp(-delta * 12.0))
	maul = lerpf(maul, soll_maul, 1.0 - exp(-delta * 14.0))

func _senden() -> void:
	super()
	_setze(&"anf", Vector4(_art.nr, _ruf, _wut, _wurf))
	_setze(&"kopf", Vector4(_kopf.ort.x, _kopf.ort.y, _kopf.ort.z, 2.0 * float(_art.schritt)))
	_setze(&"schlenker", Vector4(_arme.ort.x, _arme.ort.y, _arme.ort.z, 0.0))
