extends "res://src/oberflaeche/kampf/bewegung/grund.gd"
## Werfer: schlaksig, der schwere Wurfarm zieht ihn zur Seite. Humpelt mit dem Gewicht, schleudert den Stein in einem
## vollen Kreis über Kopf, stolpert ihm hinterher und gräbt sich danach den nächsten aus dem Boden.
## Die ganze Haltung wird hier gerechnet, der Shader (assets/shader/brocken/werfer.gdshaderinc) setzt sie nur um.
## Wann er wirft, bestimmen allein die Regeln: Die Bewegung liest ihre Uhr mit und ist im Augenblick des Wurfs genau oben.

const FIGUR := preload("res://assets/shader/brocken/werfer.gdshader")
const UMRISS := preload("res://assets/shader/brocken/werfer_umriss.gdshader")

## Was eine Haltung ausmacht. Winkel im Bogenmaß.
enum {
	VOR, ## Oberkörper kippt nach vorn
	SEITE, ## kippt zum Wurfarm hin
	DREH, ## dreht die Wurfschulter nach hinten
	STAUCH, ## 1 normal, darunter gestaucht
	HUB, ## hebt oder senkt den Rumpf (Meter)
	ARM, ## Wurfarm: 0 hängt, 1,57 zeigt nach vorn, 3,14 nach oben, unter 0 nach hinten
	ARM_AUS, ## Wurfarm zur Seite abgespreizt
	KNICK, ## Ellbogen des Wurfarms
	LINKS, ## der andere Arm, wie ARM
	LINKS_AUS,
	BEIN, ## über 0 hebt er das linke Bein, unter 0 das rechte
	KOPF, ## Kopf dreht zum Wurfarm hin
	NICK, ## Kopf nickt nach vorn
	ANZAHL,
}
## Ein Wurf von Loslassen (0) bis zum nächsten Loslassen (4). Zeile: Zeit, dann die Werte von oben.
const WURF := [
	# Zeit    VOR    SEITE  DREH   STAUCH HUB   ARM    AUS   KNICK  LINKS  L_AUS BEIN   KOPF  NICK
	[0.00,    0.26, -0.12, -0.20,  1.05,  0.04,  2.58, 0.30, 0.05, -0.20, 0.45,  0.0,   0.0,  0.10], # losgelassen
	[0.10,    0.50, -0.20, -0.58,  0.93, -0.08,  1.10, 0.18, 0.00, -0.90, 0.65, -0.4,   0.0,  0.25], # der Arm reißt ihn mit
	[0.24,    0.56, -0.12, -0.62,  0.88, -0.12, -0.20, 0.05, 0.25, -1.00, 0.70, -1.0,   0.0,  0.30],
	[0.42,    0.30,  0.04, -0.25,  0.94, -0.05, -0.85, 0.12, 0.45, -0.30, 0.60, -0.7,   0.0,  0.10],
	[0.62,   -0.08,  0.20,  0.24,  0.95, -0.06, -0.10, 0.30, 0.20,  0.55, 0.45,  0.0,   0.0, -0.12], # fängt sich, der Arm pendelt aus
	[0.88,    0.02,  0.14,  0.12,  1.02,  0.00,  0.48, 0.18, 0.05,  0.20, 0.25,  0.0,  -0.1, -0.05],
	[1.18,    0.08,  0.04, -0.06,  0.99,  0.00, -0.26, 0.04, 0.15, -0.12, 0.12,  0.0,  -0.4,  0.00], # schaut dem Stein nach
	[1.46,    0.04,  0.09,  0.02,  1.00,  0.00,  0.12, 0.04, 0.10,  0.02, 0.10,  0.0,  -0.2, -0.05],
	[1.66,    0.10,  0.14,  0.08,  0.98,  0.00,  0.28, 0.16, 0.30, -0.10, 0.25,  0.0,   0.7,  0.10], # bückt sich nach dem nächsten
	[1.90,    0.30,  0.27,  0.20,  0.87, -0.10,  0.05, 0.10, 0.00, -0.40, 0.75,  0.0,   0.9,  0.25], # Faust im Boden
	[2.10,    0.33,  0.29,  0.25,  0.85, -0.11, -0.02, 0.08, 0.00, -0.50, 0.85,  0.0,   0.9,  0.30], # zerrt
	[2.28,   -0.10, -0.06, -0.14,  1.07,  0.08,  0.62, 0.28, 0.75,  0.35, 0.30,  0.0,   0.6,  0.10], # reißt ihn heraus
	[2.48,    0.04,  0.12,  0.04,  0.95, -0.03,  0.30, 0.05, 0.55,  0.05, 0.12,  0.0,   0.8,  0.18], # wiegt ihn in der Hand
	[2.68,    0.00,  0.05,  0.00,  1.02,  0.02,  0.42, 0.05, 0.75,  0.00, 0.12,  0.0,   0.7,  0.12],
	[2.86,    0.03,  0.07,  0.00,  0.99,  0.00,  0.20, 0.04, 0.30,  0.00, 0.12,  0.0,   0.0,  0.00], # nimmt Maß
	[3.08,    0.20,  0.12, -0.24,  0.90, -0.08,  0.75, 0.10, 0.15, -0.45, 0.20,  0.0,   0.0,  0.00], # holt Schwung nach vorn
	[3.36,   -0.10,  0.06,  0.40,  0.96, -0.03, -1.30, 0.40, 0.00,  0.80, 0.30,  0.3,   0.0,  0.00], # der Arm steigt hinten hoch
	[3.62,   -0.28, -0.12,  0.62,  1.05,  0.05, -2.78, 0.04, 0.05,  1.50, 0.25,  0.9,   0.0,  0.00], # weit zurückgelehnt, zeigt aufs Ziel
	[3.84,   -0.33, -0.17,  0.68,  1.08,  0.07, -3.00, -0.05, 0.15,  1.62, 0.22,  1.0,   0.0, -0.05], # ganz oben, hält kurz
	[3.92,   -0.18, -0.16,  0.46,  1.07,  0.06, -3.08, 0.08, 0.30,  1.10, 0.30,  0.5,   0.0,  0.00],
	[4.00,    0.26, -0.12, -0.20,  1.05,  0.04, -3.703, 0.30, 0.05, -0.20, 0.45, 0.0,   0.0,  0.10], # wie Zeile 1, eine Umdrehung weiter
]
const RUNDE := 4.0 ## Länge der Tabelle
const HOLT_AUS := 2.86 ## ab hier holt er aus, von da an läuft der Warnklang
const GRAEBT := 1.90
const REISST := 2.10
## Auftauchen: Erst stößt die Faust mit dem Stein aus der Erde, schlägt auf und zieht den Rest hinterher.
const TAUCHEN := [
	# da      VOR    SEITE  DREH   STAUCH HUB   ARM    AUS   KNICK  LINKS  L_AUS BEIN   KOPF  NICK
	[0.00,    0.00,  0.00,  0.00,  1.10, -6.60,  3.10, 0.25, 0.00,  2.90, 0.10,  0.0,   0.0, -0.20],
	[0.20,    0.05, -0.06,  0.10,  1.10, -4.55,  3.05, 0.25, 0.10,  2.80, 0.10,  0.0,   0.0, -0.30],
	[0.30,   -0.10, -0.08,  0.25,  1.08, -4.20,  2.95, 0.30, 0.35,  2.60, 0.20,  0.0,   0.0, -0.30],
	[0.38,    0.30,  0.16, -0.20,  0.96, -3.30,  1.50, 0.15, 0.00,  2.20, 0.40,  0.0,   0.0, -0.40],
	[0.46,    0.42,  0.20, -0.10,  0.92, -2.90,  1.38, 0.10, 0.10,  1.70, 0.60,  0.0,   0.0, -0.45],
	[0.60,    0.18,  0.10,  0.12,  1.14,  0.30,  0.10, 0.20, 0.30,  0.50, 0.90,  0.0,   0.0, -0.10],
	[0.68,    0.22,  0.16,  0.00,  0.80, -0.14,  0.05, 0.10, 0.10, -0.10, 0.60,  0.0,   0.0,  0.25],
	[0.78,    0.05,  0.06,  0.00,  1.05,  0.03,  0.10, 0.15, 0.20,  0.10, 0.40,  0.0,   0.0,  0.00],
	[1.00,    0.03,  0.07,  0.00,  1.00,  0.00,  0.10, 0.04, 0.15,  0.00, 0.12,  0.0,   0.0,  0.00],
]

var runde := RUNDE * 0.5 ## Stelle in der Wurf-Tabelle, 0 = Loslassen
var arm := Feder.new(30.0, 2.6, 0.75) ## der schwere Arm pendelt nach: z vor und zurück, x zur Seite
var kopf := Feder.new(110.0, 8.0, 0.4) ## der Kopf sitzt locker auf den Schultern
var _wach := 0.0 ## 1, solange die Wurf-Uhr der Regeln läuft und er steht
var _uhr_alt := -1.0
var _steckt := 0.0 ## Sekunden, in denen die Wurf-Uhr schon stillsteht
var _laune := randf_range(-1.0, 1.0) ## jeder Durchgang ist ein wenig anders
var _werte := PackedFloat32Array()
var _sprung := PackedFloat32Array() ## Rest aus der alten Haltung, wenn die Uhr springt
var _pose_alt := Vector3.ZERO
var _pose_tempo := Vector3.ZERO
var _dick := 1.0
var _begraben := 0.0

func _init() -> void:
	takt_je_meter = 1.5 # ein Doppelschritt trägt ihn 4,2 Meter weit, passend zur Beinbewegung im Shader
	gang_wechsel = 3.5
	kurven_lage = 3.0
	wucht = 0.8
	halt_dauer = 0.08
	taumel_dauer = 0.9
	auftauch_dauer = 1.45
	tod_dauer = 0.32
	koerper = Feder.new(120.0, 6.5, 0.4)
	locker = Feder.new(80.0, 4.5, 0.3)
	_werte.resize(ANZAHL)
	_sprung.resize(ANZAHL)
	_werte[STAUCH] = 1.0

func einrichten(f: MeshInstance3D, b: RefCounted, frisch: bool) -> void:
	da = 0.0 if frisch else 1.0
	_haltung(0.0) # schon im ersten Bild steckt er ganz im Boden
	super(f, b, frisch)

func schritt(delta: float, weg: float, vor: bool, dreht: float) -> void:
	if tod < 0.0:
		_wurf_uhr(minf(delta, 0.1)) # läuft auch im Hit-Stop weiter, sonst käme er zu spät
	super(delta, weg, vor, dreht)

# --- Wurf ---

## Der Gastgeber kennt die Wurf-Uhr der Regeln. Mitspieler bekommen nur den Wurf selbst gemeldet und zählen dazwischen mit.
func _wurf_uhr(delta: float) -> void:
	var dauer: float = Werte.BROCKEN[brocken.art].wurf_takt
	var alt := runde
	var laeuft: bool = brocken.steht
	if brocken.wurf > 0.0:
		runde = clampf(1.0 - brocken.wurf_rest / dauer, 0.0, 1.0) * RUNDE
		_steckt = _steckt + delta if is_equal_approx(brocken.wurf_rest, _uhr_alt) else 0.0
		_uhr_alt = brocken.wurf_rest
	elif laeuft:
		_steckt = _steckt + delta if runde >= RUNDE else 0.0
		runde = minf(runde + delta / dauer * RUNDE, RUNDE)
	laeuft = laeuft and _steckt < 0.3
	_wach = move_toward(_wach, 1.0 if laeuft else 0.0, delta * 3.5)
	if not laeuft or runde < alt:
		return
	if alt < HOLT_AUS and runde >= HOLT_AUS:
		meldet.emit("holt_aus", 1.0)
	if stein < 1.0:
		if runde >= GRAEBT and runde < REISST + 0.12:
			_erde -= delta
			if _erde <= 0.0:
				_erde = 0.09
				meldet.emit("erde", 0.6)
		stein = clampf((runde - GRAEBT) / (REISST - GRAEBT), 0.0, 1.0)

## Die Regeln haben geworfen: genau jetzt verlässt der Stein die Hand
func werfen() -> void:
	halt = 0.0
	var daneben := runde > 0.02 and runde < RUNDE - 0.02 # Mitspieler: Meldung kam früher als gezählt
	var alt := _werte.duplicate()
	runde = 0.0
	stein = 0.0
	_steckt = 0.0
	_wach = 1.0
	_laune = randf_range(-1.0, 1.0)
	if daneben:
		_sprung.fill(0.0)
		var neu := _aus_tabelle(WURF, 0.0)
		for i in ANZAHL:
			_sprung[i] = angle_difference(neu[i], alt[i]) if i == ARM else alt[i] - neu[i]
	meldet.emit("schritt", 0.6) # das linke Bein stampft auf

## Wo der Stein beim Loslassen ist, im Maß des Modells. Von dort fliegt er los.
func abwurf() -> Vector3:
	var w := _aus_tabelle(WURF, 0.0)
	const SCHULTER := Vector3(1.4, 3.3, 0.0) # dieselben Maße wie in werfer.gdshaderinc
	const ELLBOGEN := Vector3(1.9, 1.95, 0.2)
	const DREHPUNKT := Vector3(0.0, 2.6, 0.5)
	var p := Vector3(2.1, 0.75, 0.6)
	p = Basis(Vector3.RIGHT, -w[KNICK]) * (p - ELLBOGEN) + ELLBOGEN
	p = Basis(Vector3.BACK, w[ARM_AUS]) * Basis(Vector3.RIGHT, -w[ARM]) * (p - SCHULTER) + SCHULTER
	p.y = 1.2 + (p.y - 1.2) * w[STAUCH]
	return Basis(Vector3.UP, w[DREH]) * Basis(Vector3.BACK, -w[SEITE]) * Basis(Vector3.RIGHT, w[VOR]) * (p - DREHPUNKT) + DREHPUNKT + Vector3(0.0, w[HUB], 0.0)

## Weich zwischen den Zeilen einer Tabelle, mit natürlichem Überschwingen
func _aus_tabelle(tabelle: Array, wann: float) -> PackedFloat32Array:
	var n := tabelle.size()
	var i := 0
	while i < n - 2 and tabelle[i + 1][0] <= wann:
		i += 1
	var a: Array = tabelle[i]
	var b: Array = tabelle[i + 1]
	var davor: Array = tabelle[maxi(i - 1, 0)]
	var danach: Array = tabelle[mini(i + 2, n - 1)]
	var weite: float = b[0] - a[0]
	var t := clampf((wann - a[0]) / weite, 0.0, 1.0)
	var r := PackedFloat32Array()
	r.resize(ANZAHL)
	for k in ANZAHL:
		r[k] = cubic_interpolate_in_time(a[k + 1], b[k + 1], davor[k + 1], danach[k + 1], t, weite, davor[0] - a[0] if i > 0 else -weite, danach[0] - a[0] if i + 2 < n else weite * 2.0)
	return r

# --- Haltung ---

func _laufen(delta: float, weg: float, vor: bool, dreht: float) -> void:
	# Er humpelt: Der rechte Fuß trägt den schweren Arm und kracht auf, der linke tippt nur
	schritt_wucht = 0.55 if posmod(floori(takt / PI), 2) == 0 else 0.2
	var alt := koerper.tempo.z
	super(delta, weg, vor, dreht)
	arm.tempo.z += (koerper.tempo.z - alt) * 2.5 # beim Bremsen schwingt der Arm nach vorn durch

func _federn(delta: float) -> void:
	super(delta)
	arm.schritt(delta)
	kopf.schritt(delta)
	_haltung(delta)

func _haltung(delta: float) -> void:
	var w := PackedFloat32Array()
	w.resize(ANZAHL)
	w[STAUCH] = 1.0
	var atem := sin(uhr * 1.7 + eigen * 6.0)

	# Ruhe: Er atmet, verlagert das Gewicht und schaut umher, der Arm hängt schwer nach rechts
	var steht := 1.0 - gang
	var gewicht := sin(uhr * 0.62 + eigen * 11.0)
	w[SEITE] = 0.05 + 0.05 * eigen + 0.05 * gewicht * steht
	w[VOR] = 0.03 + 0.05 * (1.0 - eigen)
	w[DREH] = 0.05 * sin(uhr * 0.47 + eigen * 5.0) * steht
	w[STAUCH] += 0.016 * atem * (0.4 + 0.6 * steht)
	w[ARM] = 0.10 + 0.09 * sin(uhr * 1.24 + eigen * 11.0 - 0.9) * steht
	w[ARM_AUS] = 0.05 + 0.02 * atem
	w[KNICK] = 0.16
	w[LINKS] = 0.06 * sin(uhr * 1.24 + eigen * 3.0) * steht
	w[LINKS_AUS] = 0.12 + 0.05 * atem
	w[KOPF] = 0.45 * blick * steht
	w[NICK] = 0.04 * atem

	# Gang: Auf den rechten Fuß sackt er tief ein, vom linken hebelt er sich hoch und schleppt den Arm nach
	if gang > 0.001:
		var rechts := fposmod(takt / TAU, 1.0) >= 0.5
		var v := fposmod(takt / PI, 1.0)
		var tief := sin(PI * v / 0.42) if v < 0.42 else 0.0
		var hoch := 4.0 * (v - 0.42) * (1.0 - v) / 0.3364 if v >= 0.42 else 0.0
		w[HUB] += gang * (hoch * (0.10 if rechts else 0.24) - tief * (0.13 if rechts else 0.05))
		w[STAUCH] += gang * (hoch * (0.03 if rechts else 0.06) - tief * (0.12 if rechts else 0.05))
		w[VOR] += gang * (0.13 + tief * (0.09 if rechts else 0.02))
		w[SEITE] += gang * (0.04 - 0.14 * cos(takt - 0.7) + kurve)
		w[DREH] += gang * (0.04 - 0.24 * cos(takt - 0.35))
		w[ARM] += gang * (0.10 + 0.44 * cos(takt - 0.75))
		w[ARM_AUS] += gang * (0.05 + 0.08 * sin(takt - 0.4))
		w[KNICK] += gang * (0.16 + 0.12 * cos(takt - 1.3) + (0.22 * tief if rechts else 0.0)) # hebt den Stein über den Boden
		w[LINKS] += gang * -0.75 * cos(takt - 0.3)
		w[LINKS_AUS] += gang * (0.22 + 0.16 * hoch)
		w[KOPF] += gang * 0.16 * cos(takt - 0.9)
		w[NICK] += gang * (0.14 * sin(2.0 * takt - 1.9) - 0.05)

	# Wurf
	if tod >= 0.0: # stirbt er mitten im Wurf, erschlafft er in einer Viertelsekunde
		_wach = maxf(0.0, _wach - delta * 4.0)
	if _wach > 0.0:
		var wann := runde
		if wann > 0.7 and wann < HOLT_AUS:
			# Zwischendurch hat jeder sein eigenes Tempo, Wurf und Ausholen bleiben genau
			var frei := sin(PI * (wann - 0.7) / (HOLT_AUS - 0.7))
			wann += 0.10 * frei * frei * _laune * (0.0 if stein < 1.0 and wann > 1.5 else 1.0)
		var t := _aus_tabelle(WURF, wann)
		var wach := smoothstep(0.0, 1.0, _wach)
		var halten := smoothstep(3.5, 3.75, wann) * (1.0 - smoothstep(3.86, 3.95, wann))
		t[ARM] += halten * 0.035 * sin(uhr * 41.0) # zittert unter dem Gewicht
		t[SEITE] += halten * 0.012 * sin(uhr * 37.0)
		if wann > 0.2 and wann < 1.6:
			t[SEITE] *= 1.0 + 0.2 * _laune
			t[ARM] *= 1.0 + 0.2 * _laune
		if tod >= 0.0 and t[ARM] < -PI * 0.5:
			t[ARM] += TAU # der erhobene Arm fällt nach vorn, nicht hinten herum
		var ruhig := 1.0 - smoothstep(0.7, 1.3, wann) * (1.0 - smoothstep(2.3, HOLT_AUS, wann)) * 0.8
		for i in ANZAHL:
			w[i] = lerpf(w[i], t[i] + (w[i] - (1.0 if i == STAUCH else 0.0)) * (1.0 - ruhig), wach) + _sprung[i]
			_sprung[i] *= exp(-delta * 13.0)

	# Auftauchen
	_begraben = 0.0
	if da < 1.0:
		var t := _aus_tabelle(TAUCHEN, da)
		var mit := 1.0 - smoothstep(0.7, 0.95, da)
		for i in ANZAHL:
			w[i] = lerpf(w[i], t[i], mit)
		var wuehlt := 1.0 - smoothstep(0.3, 0.5, da)
		w[SEITE] += 0.10 * sin(da * 52.0) * wuehlt
		w[DREH] += 0.18 * sin(da * 37.0) * wuehlt
		# Schüttelt sich die Erde ab wie ein nasser Hund, der Kopf schlackert hinterher
		var s := clampf((da - 0.7) / 0.3, 0.0, 1.0)
		var ab := (1.0 - s) * smoothstep(0.0, 0.12, s)
		w[DREH] += 0.34 * sin(s * 30.0) * ab
		w[KOPF] += 0.5 * sin(s * 30.0 - 1.0) * ab
		w[LINKS_AUS] += 0.5 * ab
		_begraben = 1.0 - smoothstep(0.5, 0.62, da)

	# Treffer: die Feder kippt den Körper, Arme und Beine rudern beim Taumeln
	w[SEITE] += koerper.ort.x
	w[VOR] += koerper.ort.z
	w[STAUCH] *= 1.0 + clampf(koerper.ort.y, -0.3, 0.3)
	if taumel > 0.0:
		w[LINKS] += taumel * 0.9 * sin(uhr * 11.0)
		w[LINKS_AUS] += taumel * 1.1
		w[BEIN] += taumel * 0.8 * sin(uhr * 12.0) * steht
		w[KOPF] += taumel * 0.35 * sin(uhr * 9.0)

	# Tod
	_dick = 1.0
	if tod >= 0.0:
		var e := 1.0 - (1.0 - tod) * (1.0 - tod)
		match tod_art:
			0: # Der Arm zieht ihn um
				w[SEITE] += 0.75 * tod * tod + 0.1 * e
				w[VOR] += 0.25 * e
				w[STAUCH] *= 1.0 - 0.28 * e
				w[HUB] -= 0.35 * e
				w[LINKS_AUS] += 1.5 * e
				w[NICK] += 0.4 * e
			1: # Bäumt sich auf, reißt die Arme hoch
				w[VOR] -= 0.45 * e
				w[STAUCH] *= 1.0 + 0.2 * e
				w[HUB] += 0.15 * e
				w[ARM] = lerpf(w[ARM], 2.3, e)
				w[ARM_AUS] += 0.6 * e
				w[LINKS] = lerpf(w[LINKS], 2.5, e)
				w[LINKS_AUS] += 0.7 * e
				w[NICK] -= 0.5 * e
			_: # Hochgeschleudert, die Glieder fliegen
				w[HUB] += 1.4 * e
				w[VOR] -= 0.9 * tod
				w[DREH] += 2.6 * tod
				w[ARM] += 1.6 * e
				w[ARM_AUS] += 0.9 * e
				w[LINKS_AUS] += 1.6 * e
				_begraben = smoothstep(0.0, 0.2, tod)
		_dick = 1.0 + 0.16 * smoothstep(0.72, 1.0, tod)

	# Was hängt, hängt nach unten, auch wenn der Oberkörper kippt
	var haengt := maxf(0.0, cos(w[ARM]))
	w[ARM] += arm.ort.z + 0.75 * haengt * w[VOR]
	w[ARM_AUS] += absf(arm.ort.x) * 0.5 + arm.ort.x * 0.5 + 0.75 * haengt * maxf(w[SEITE], -0.2)
	w[ARM_AUS] = maxf(w[ARM_AUS], -0.05)
	w[LINKS] += 0.6 * maxf(0.0, cos(w[LINKS])) * w[VOR]
	w[LINKS_AUS] = maxf(w[LINKS_AUS] - 0.6 * w[SEITE], -0.05)
	# Der Kopf hält den Blick auf der Mauer und kommt nach
	w[KOPF] += -0.65 * w[DREH] if tod < 0.0 else 0.0
	w[NICK] += -0.55 * w[VOR] + kopf.ort.z

	# Beschleunigt der Oberkörper, bleiben Moos, Pilze, Geweih und Kopf zurück
	if delta > 0.0 and da > 0.62:
		var jetzt := Vector3(w[SEITE] * 1.1 - w[DREH] * 0.4, w[HUB] + (w[STAUCH] - 1.0) * 2.0, w[VOR] * 1.1)
		var tempo := (jetzt - _pose_alt) / delta
		var ruck := (tempo - _pose_tempo).limit_length(3.0)
		locker.tempo -= ruck * 0.55
		kopf.tempo -= Vector3(ruck.x, 0.0, ruck.z) * 0.35
		_pose_alt = jetzt
		_pose_tempo = tempo
	_werte = w

func _auftauchen(delta: float) -> void:
	var alt := da
	da = minf(da + delta / auftauch_dauer, 1.0)
	_erde -= delta
	if _erde <= 0.0 and da < 0.58:
		_erde = 0.07
		meldet.emit("erde", 1.0)
	if alt < 0.39 and da >= 0.39: # die Faust schlägt auf
		meldet.emit("stampft", 0.55)
	if alt < 0.66 and da >= 0.66:
		meldet.emit("landet", 1.0)
	if alt < 0.72 and da >= 0.72:
		meldet.emit("schuetteln", 1.0)
	if da > 0.72 and da < 0.95:
		var s := (da - 0.7) / 0.3
		locker.tempo.x += cos(s * 30.0) * 60.0 * (1.0 - s) * delta
		if _erde <= 0.0:
			_erde = 0.09
			meldet.emit("erde", 0.5)

func treffer(wie: String, richtung: Vector3) -> void:
	super(wie, richtung)
	var stark: float = {"schwach": 3.2, "explosion": 3.5, "front": 0.6}.get(wie, 1.5)
	# Der Körper zuckt weg, der schwere Arm kommt erst später nach
	arm.tempo += Vector3(-richtung.x, 0.0, -richtung.z) * stark
	kopf.tempo += Vector3(richtung.x, 0.0, richtung.z) * stark * 1.6

func _miene(delta: float) -> void:
	super(delta)
	if tod >= 0.0 or schreck > 0.0 or _wach < 0.5:
		return
	if runde > HOLT_AUS:
		# Kneift die Augen zusammen und zielt
		var zielt := smoothstep(HOLT_AUS, 3.3, runde)
		brauen = lerpf(brauen, -1.0, zielt)
		lid = maxf(lid, 0.42 * zielt)
		blick = 0.0
	elif runde < 0.5:
		brauen = lerpf(brauen, -1.0, 1.0 - runde / 0.5)
		maul = maxf(maul, 1.0 - smoothstep(0.25, 0.5, runde)) # stöhnt beim Wurf auf
	elif runde > GRAEBT - 0.1 and runde < REISST + 0.15:
		lid = maxf(lid, 0.75) # presst beim Zerren die Augen zu
		maul = maxf(maul, 0.45)

## Beim Auftauchen schlägt die Faust vor ihm auf, dort staubt es
func wo(was: String) -> Vector3:
	return Vector3(1.7, 0.0, 2.6) if was == "stampft" else Vector3.ZERO

func platz_hoehe() -> float:
	return 1.4 if tod_art == 2 else 0.0

func _senden() -> void:
	var w := _werte
	_setze(&"lauf", Vector4(takt, gang, 0.0, eigen))
	_setze(&"nach", Vector4(locker.ort.x, locker.ort.y, locker.ort.z, 0.0))
	_setze(&"tat", Vector4(0.0, 1.0, 0.0, stein))
	_setze(&"wesen", Vector4(da, maxf(tod, 0.0), tod_art, uhr))
	_setze(&"miene", Vector4(lid, blick, maul, brauen))
	_setze(&"zustand", Vector4(blitz, feuer, 1.0, 0.0))
	_setze(&"rumpflage", Vector4(w[VOR], w[SEITE], w[DREH], w[STAUCH]))
	_setze(&"wurfarm", Vector4(w[ARM], w[ARM_AUS], w[KNICK], w[BEIN]))
	_setze(&"beiwerk", Vector4(w[LINKS], w[LINKS_AUS], w[KOPF], w[NICK]))
	_setze(&"ganzes", Vector4(w[HUB], _dick, _begraben, kopf.ort.x))
