extends RefCounted
## Was über die sichere Leitung geht: eine Liste [Art, Inhalt ...]. Hier steht, welche Arten es gibt
## und wie der Gastgeber prüft, was Mitspieler schicken. Ungeprüftes kommt nie bei den Regeln an.

# HALLO, WILLKOMMEN und ABGELEHNT nie umbauen: Damit verstehen sich auch verschiedene Versionen gut genug,
# um zu erklären, warum es nicht geht.
const HALLO := 1 ## [Art, {nr, version, name, farbe}]
const WILLKOMMEN := 2 ## [Art, {nr, team, phase, rest, laeuter, mauer, abstimmung, spieler, brocken}]
const ABGELEHNT := 3 ## [Art, Grund als Satz]
const ENDE := 4 ## Gastgeber hört auf oder Mitspieler geht
const BUENDEL := 5 ## [Art, Team oder null, phase, rest, mauer, Zähler, [[name, werte] ...]]
const BITTE := 6 ## [Art, name, werte]
const KOMMT := 7 ## [Art, nr, eintrag]
const GEHT := 8 ## [Art, nr, {Brocken: volle Lebenskraft}]

const Werte := preload("res://src/daten/werte.gd")

const BITTEN := {
	"kaufen": [TYPE_STRING], "neu_verteilen": [], "glocke": [], "stimme": [TYPE_BOOL], "aufhelfen": [TYPE_INT],
	"geschossen": [TYPE_STRING, TYPE_VECTOR3, TYPE_VECTOR3, TYPE_FLOAT, TYPE_FLOAT], # waffe, ort, tempo, fall, ladung
	"treffer": [TYPE_INT, TYPE_STRING, TYPE_FLOAT, TYPE_BOOL, TYPE_BOOL, TYPE_FLOAT, TYPE_VECTOR3], # id, waffe, ladung, schwach, front, entfernung, ort
}
const NAME_LANG := 16

static func packen(m: Array) -> PackedByteArray:
	return var_to_bytes(m)

## Leer, wenn es keine Botschaft ist
static func lesen(daten: PackedByteArray) -> Array:
	# Jede Liste beginnt mit ihrem Kennwert. So bleibt der größte Unsinn dem Entpacker erspart.
	if daten.size() < 12 or daten.decode_u16(0) != TYPE_ARRAY:
		return []
	var m: Variant = bytes_to_var(daten)
	if m is Array and not m.is_empty() and m[0] is int:
		return m
	return []

## Prüft eine Bitte und bringt Zahlen in vernünftige Grenzen. Gibt die Werte zurück oder null.
static func bitte_pruefen(m: Array) -> Variant:
	if m.size() != 3 or not m[1] is String or not m[2] is Array or not BITTEN.has(m[1]):
		return null
	var soll: Array = BITTEN[m[1]]
	var w: Array = m[2]
	if w.size() != soll.size():
		return null
	for i in soll.size():
		if typeof(w[i]) != soll[i]:
			return null
		if w[i] is String and w[i].length() > 64:
			return null
		if (w[i] is float or w[i] is Vector3) and not is_finite(w[i] if w[i] is float else w[i].length()):
			return null
	match m[1]:
		"geschossen":
			if not Werte.WAFFEN.has(w[0]):
				return null
			return [w[0], w[1].clamp(Vector3(-60, -60, -60), Vector3(60, 60, 60)), w[2].limit_length(400.0), clampf(w[3], 0.0, 50.0), clampf(w[4], 0.0, 1.0)]
		"treffer":
			if not Werte.WAFFEN.has(w[1]):
				return null
			return [w[0], w[1], clampf(w[2], 0.0, 1.0), w[3], w[4], clampf(w[5], 0.0, 400.0), w[6].clamp(Vector3(-400, -100, -400), Vector3(400, 100, 100))]
	return w

## Ein Name, den man gefahrlos überall anzeigen kann
static func name_putzen(roh: Variant) -> String:
	var s := ""
	for z in str(roh if roh is String else "").left(200).strip_escapes():
		var c := z.unicode_at(0)
		# keine Steuerzeichen, nichts Unsichtbares, nichts, was in einer Anzeige als Befehl gelten könnte
		if c < 32 or c >= 127 and c < 160 or c >= 0x2000 and c <= 0x206f or c == 0xfeff or z in "[]<>{}\\":
			continue
		s += z
	s = s.strip_edges().left(NAME_LANG).strip_edges()
	return s if s != "" else "Gast"

## Gibt es den Namen schon, wird daraus "Mia 2"
static func name_eindeutig(wunsch: String, vergeben: Array) -> String:
	var klein := vergeben.map(func(n: String) -> String: return n.to_lower())
	var s := wunsch
	var i := 2
	while s.to_lower() in klein:
		s = "%s %d" % [wunsch.left(NAME_LANG - 2).strip_edges(), i]
		i += 1
	return s
