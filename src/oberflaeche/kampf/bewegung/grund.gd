extends RefCounted
## Grundlage für die Bewegung eines Brockens. Rechnet je Bild die Werte aus, die der Shader der Art in Verformung umsetzt:
## Gang, Ruhe, Treffer mit Feder und Hit-Stop, Hieb, Auftauchen, Tod, Miene. Jede Art erbt hiervon, stellt im _init ihre
## Kennwerte ein und überschreibt, was bei ihr anders ist. Anleitung: docs/BROCKEN_BEWEGUNG.md

## was: schritt (leichter Schritt: Klang und etwas Staub), stampft (schwerer Schritt: Klang, viel Staub, Beben ab Stärke 0.9),
## holt_aus, hieb (Klang, Staub, Beben), erde, landet, schuetteln, taumeln, platzt. Je Schritt entweder schritt oder stampft.
signal meldet(was: String, staerke: float)

const Werte := preload("res://src/daten/werte.gd")
const MATT := 0.15 ## so viel bleibt vom weißen Trefferblitz, wenn "Helle Blitze" aus ist

## Gedämpfte Feder in drei Richtungen: schwingt nach einem Stoß um die Ruhelage aus
class Feder:
	var ort := Vector3.ZERO
	var tempo := Vector3.ZERO
	var hart := 170.0
	var ruhe := 9.0
	var weit := 0.5 ## weiter schlägt sie nie aus
	func _init(h: float, r: float, w: float) -> void:
		hart = h
		ruhe = r
		weit = w
	func schritt(delta: float) -> void:
		tempo += (-ort * hart - tempo * ruhe) * delta
		ort = (ort + tempo * delta).limit_length(weit)

# --- Kennwerte der Art ---
var takt_je_meter := 1.7 ## Schrittphase je Meter Weg, passend zur Schrittweite im Shader
var gang_wechsel := 4.0 ## wie schnell er vom Stehen ins Laufen kommt
var kurven_lage := 2.5 ## wie stark er sich in Kurven legt
var wucht := 1.0 ## wie stark Treffer den Körper bewegen: klein und leicht 1, groß und schwer nahe 0
var halt_dauer := 0.07 ## Hit-Stop bei Treffern auf die Schwachstelle, in Sekunden
var taumel_dauer := 0.7
var hieb_tempo := 1.1 ## Schläge je Sekunde an der Mauer
var hieb_treffer := 0.5 ## Stelle im Ablauf des Hiebs (0..1), an der er einschlägt
var hieb_wucht := 0.45
var schritt_wucht := 0.3
var auftauch_dauer := 1.3
var tod_dauer := 0.26
var koerper := Feder.new(170.0, 9.0, 0.45) ## Kippen und Stauchen nach Treffern
var locker := Feder.new(90.0, 5.0, 0.4) ## Moos, Gras, Pilze schwingen weicher und länger

# --- Zustand ---
var figur: MeshInstance3D
var brocken: RefCounted
var blitze := true ## Einstellung "Helle Blitze"
var eigen := randf() ## Eigenart: Haltung, Rhythmus und Blinzeln sind bei jedem etwas anders
var takt := randf() * TAU
var gang := 0.0
var kurve := 0.0
var uhr := randf() * 60.0 ## Ruhe-Uhr, steht im Hit-Stop still
var hieb := 0.0
var seite := 1.0 if randf() < 0.5 else -1.0
var da := 1.0 ## Auftauchen 0..1
var tod := -1.0 ## ab 0 stirbt er, bei 1 platzt er
var tod_art := 0
var halt := 0.0
var taumel := 0.0
var blitz := 0.0
var feuer := 0.0
var platte := 1.0
var lid := 0.0
var blick := 0.0
var maul := 0.0
var brauen := 0.0
var schreck := 0.0 ## Sekunden, die er noch erschrocken schaut
var wurfarm := 0.0 ## für Arten, die werfen: Arm 0..1 und ob der Stein noch in der Hand liegt
var stein := 1.0
var _zwinkern := randf_range(0.5, 4.0)
var _lid_zeit := 9.0
var _tempo := 0.0
var _hieb_pause := randf() * 0.4
var _erde := 0.0
var _gesendet := {}

## Hier ist die Art zum ersten Mal bekannt (b.art): Kennwerte, die je Art verschieden sind, vor super.einrichten() setzen
func einrichten(f: MeshInstance3D, b: RefCounted, frisch: bool) -> void:
	figur = f
	brocken = b
	platte = 0.0 if b.front_weg else 1.0
	da = 0.0 if frisch else 1.0
	_senden()

## weg: Meter seit dem letzten Bild, vor: Richtung Mauer, dreht: Bogenmaß je Sekunde
func schritt(delta: float, weg: float, vor: bool, dreht: float) -> void:
	delta = minf(delta, 0.1)
	if halt > 0.0:
		# Hit-Stop: nur diese Figur hält kurz die Luft an, die Spielzeit läuft weiter
		halt -= delta
		blitz = move_toward(blitz, 0.0, delta * 6.5)
		_senden()
		return
	blitz = move_toward(blitz, 0.0, delta * 6.5)
	feuer = move_toward(feuer, 1.0 if brocken.brennt > 0.0 else 0.0, delta * 3.0)
	uhr += delta * (0.85 + 0.3 * eigen)
	if tod >= 0.0:
		_sterben(delta)
	else:
		_laufen(delta, weg, vor, dreht)
		_hauen(delta)
		if da < 1.0:
			_auftauchen(delta)
	_federn(delta)
	_miene(delta)
	_senden()

func _laufen(delta: float, weg: float, vor: bool, dreht: float) -> void:
	var laeuft := weg > delta * 0.4 and vor
	gang = move_toward(gang, 1.0 if laeuft else 0.0, delta * gang_wechsel)
	var alt := takt
	takt += (minf(weg, 1.0) if vor else -weg * 0.4) * takt_je_meter * (0.94 + 0.12 * eigen)
	if gang > 0.5 and da >= 0.6 and floori(alt / PI) != floori(takt / PI):
		meldet.emit("schritt", schritt_wucht)
	kurve = lerpf(kurve, clampf(dreht * kurven_lage, -0.22, 0.22), 1.0 - exp(-delta * 5.0))
	# Bremsen und Anlaufen: der Körper nickt, das Lockere schwappt mit
	var schnell := (weg if vor else -weg) / maxf(delta, 0.001)
	var neu := lerpf(_tempo, schnell, 1.0 - exp(-delta * 10.0))
	var ruck := clampf(neu - _tempo, -1.0, 1.0)
	_tempo = neu
	koerper.tempo.z -= ruck * 0.5 * wucht
	locker.tempo.z -= ruck * 0.9

## An der Mauer: gleichmäßig zuschlagen, abwechselnd links und rechts
func _hauen(delta: float) -> void:
	var soll: bool = brocken.steht and brocken.schaden > 0.0
	if hieb <= 0.0:
		if not soll:
			return
		_hieb_pause -= delta
		if _hieb_pause > 0.0:
			return
		seite = -seite
		meldet.emit("holt_aus", hieb_wucht)
	var alt := hieb
	hieb += delta * hieb_tempo
	if alt < hieb_treffer and hieb >= hieb_treffer:
		meldet.emit("hieb", hieb_wucht)
		locker.tempo.z += 2.5
	if hieb >= 1.0:
		hieb = 0.0

func _auftauchen(delta: float) -> void:
	var alt := da
	da = minf(da + delta / auftauch_dauer, 1.0)
	_erde -= delta
	if _erde <= 0.0 and da < 0.5:
		_erde = 0.07
		meldet.emit("erde", 1.0)
	if alt < 0.52 and da >= 0.52:
		meldet.emit("landet", 1.0)
		locker.tempo.y -= 3.0
	if alt < 0.66 and da >= 0.66:
		meldet.emit("schuetteln", 1.0)
	if da > 0.66 and da < 0.95:
		# Beim Schütteln fliegt das Lockere hin und her und Erde spritzt weg
		var s := (da - 0.66) / 0.34
		locker.tempo.x += cos(s * 34.0) * 70.0 * (1.0 - s) * delta
		if _erde <= 0.0:
			_erde = 0.09
			meldet.emit("erde", 0.5)

func _sterben(delta: float) -> void:
	var alt := tod
	tod = minf(tod + delta / tod_dauer, 1.0)
	gang = move_toward(gang, 0.0, delta * 8.0)
	hieb = _ausklingen(hieb, hieb_treffer, delta)
	if alt < 1.0 and tod >= 1.0:
		meldet.emit("platzt", 1.0)

## Stirbt er mitten im Schlag, sinkt der Arm in einer Viertelsekunde zurück oder schwingt zu Ende, statt zu springen
func _ausklingen(wert: float, mitte: float, delta: float) -> float:
	if wert <= 0.0 or wert >= 1.0:
		return 0.0
	return maxf(0.0, wert - delta * 3.0) if wert < mitte else wert + delta * 3.0

func _federn(delta: float) -> void:
	taumel = move_toward(taumel, 0.0, delta / taumel_dauer)
	var teile := 2 if delta > 0.025 else 1
	for i in teile:
		var alt := koerper.tempo
		koerper.schritt(delta / teile)
		# Was locker sitzt, bleibt zurück, wenn der Körper wegzuckt
		locker.tempo -= (koerper.tempo - alt) * 0.8
		locker.schritt(delta / teile)

## Blinzeln, umherschauen, erschrecken. Arten setzen maul und brauen nach Bedarf selbst.
func _miene(delta: float) -> void:
	schreck = maxf(0.0, schreck - delta)
	_zwinkern -= delta
	if _zwinkern <= 0.0:
		_zwinkern = randf_range(1.6, 4.8) * (0.7 + 0.6 * eigen) if randf() > 0.25 else 0.22
		_lid_zeit = 0.0
		blick = randf_range(-1.0, 1.0) if gang < 0.5 and randf() < 0.6 else 0.0
	_lid_zeit += delta
	lid = clampf(1.0 - absf(_lid_zeit - 0.07) / 0.07, 0.0, 1.0)
	var soll_brauen := 1.0 if schreck > 0.0 else -clampf(hieb * 3.0, 0.0, 1.0) * (1.0 - smoothstep(0.5, 0.9, hieb))
	var soll_maul := 0.7 if schreck > 0.0 else (0.5 if hieb > hieb_treffer - 0.06 and hieb < hieb_treffer + 0.25 else 0.0)
	if tod >= 0.0:
		soll_brauen = 1.0
		soll_maul = 1.0
		lid = maxf(lid, 1.0 if tod_art == 0 else 0.0)
	brauen = lerpf(brauen, soll_brauen, 1.0 - exp(-delta * 22.0))
	maul = lerpf(maul, soll_maul, 1.0 - exp(-delta * 22.0))

## richtung: vom Schützen in den Körper hinein, in der Blickrichtung der Figur gemessen (z vorn, x rechts von ihr aus)
func treffer(wie: String, richtung: Vector3) -> void:
	blitz = (1.0 if wie == "schwach" else 0.65) * (1.0 if blitze else MATT)
	var r := Vector3(richtung.x, richtung.y * 0.6, richtung.z)
	match wie:
		"schwach":
			# Deutliches Taumeln: kurz einfrieren, dann torkelt der Körper im Kreis aus. Nur fürs Auge.
			halt = halt_dauer
			koerper.ort = (koerper.ort + r * 0.16 * wucht).limit_length(0.3)
			koerper.tempo = (r * 5.5 + Vector3(-r.z, 0.0, r.x) * (4.0 if eigen > 0.5 else -4.0)) * wucht
			locker.tempo += r * 3.0
			taumel = wucht
			schreck = 0.45
			meldet.emit("taumeln", 1.0)
		"front":
			koerper.tempo += r * 1.2 * wucht
		"explosion":
			koerper.tempo += (r + Vector3(0.0, 0.8, 0.0)) * 4.0 * wucht
			locker.tempo += Vector3(0.0, 4.0, 0.0)
			schreck = 0.3
		_:
			koerper.tempo += r * 3.4 * wucht
			locker.tempo += r * 1.8
			schreck = 0.16
			_lid_zeit = 0.0

func werfen() -> void:
	pass

func platte_weg() -> void:
	platte = 0.0

## Beginnt die Todesbewegung. false heißt: Diese Art platzt sofort.
func sterben(wie: String, richtung: Vector3) -> bool:
	tod = 0.0
	tod_art = 1 if wie == "schwach" else (2 if wie == "explosion" else (1 if eigen > 0.7 else 0))
	halt = 0.0
	blitz = 1.0 if blitze else MATT
	koerper.tempo += richtung * 3.0 * wucht
	locker.tempo += richtung * 4.0
	return true

## So hoch über dem Boden sitzt die Körpermitte, wenn er platzt (zusätzlich zur normalen Höhe)
func platz_hoehe() -> float:
	return 0.0

## Wo eine Meldung am Körper geschieht, zum Beispiel der Fuß bei "stampft" oder die Faust bei "hieb":
## in Metern von der Stelle der Figur aus, z nach vorn. Dort wirbelt der Staub auf.
func wo(_was: String) -> Vector3:
	return Vector3.ZERO

## Feste Werte für den Shader der Art, wenn sich mehrere Arten eine Datei teilen (die drei Anführer):
## Name des uniform im Shader -> Wert. Gilt für Figur und Umriss.
static func masse(_art: String) -> Dictionary:
	return {}

func _senden() -> void:
	_setze(&"lauf", Vector4(takt, gang, kurve, eigen))
	_setze(&"stoss", Vector4(koerper.ort.x, koerper.ort.y, koerper.ort.z, taumel))
	_setze(&"nach", Vector4(locker.ort.x, locker.ort.y, locker.ort.z, 0.0))
	_setze(&"tat", Vector4(hieb, seite, wurfarm, stein))
	_setze(&"wesen", Vector4(da, maxf(tod, 0.0), tod_art, uhr))
	_setze(&"miene", Vector4(lid, blick, maul, brauen))
	_setze(&"zustand", Vector4(blitz, feuer, platte, 0.0))

## Schickt einen Wert nur zur Grafikkarte, wenn er sich geändert hat
func _setze(name: StringName, wert: Vector4) -> void:
	if _gesendet.get(name) != wert:
		_gesendet[name] = wert
		figur.set_instance_shader_parameter(name, wert)
