extends RefCounted
## Bewegt zwischen zwei Nachrichten flüssig weiter: Brocken laufen mit ihrem Tempo und gleichen sich sanft an,
## Mitspieler gleiten in gerader Linie zur zuletzt gemeldeten Stelle.

const Werte := preload("res://src/daten/werte.gd")
const GLEITEN := 0.12 ## fast zwei Nachrichten lang, so stockt nichts, wenn eine verloren geht
const SPRUNG_WEIT := 6.0 ## weiter weg wird gesetzt statt geglitten

var _soll := {} ## Brocken-Nummer: z laut Gastgeber, läuft hier mit weiter
var _schub := {} ## Brocken, die gerade zurückgestoßen werden
var _lagen := {} ## Spieler-Nummer: {rest, ziel}

# --- Brocken ---

func brocken_gemeldet(b: RefCounted, w: Array) -> void:
	_soll[b.id] = w[0]
	b.leben = clampf(w[1], 0.0, b.leben) # es heilt nie, ein altes Paket darf nichts zurückdrehen
	if not w[2]:
		b.brennt = 0.0
	elif b.brennt <= 0.0:
		b.brennt = 0.4
	b.front_weg = b.front_weg or w[3]
	b.steht = w[4]
	_schub[b.id] = w[5]

func brocken_schritt(delta: float, brocken: Dictionary, phase: String, hoehe: float) -> void:
	for id: int in _soll.keys():
		if not brocken.has(id):
			_soll.erase(id)
			_schub.erase(id)
	for b: RefCounted in brocken.values():
		var w: Dictionary = Werte.BROCKEN[b.art]
		var rennt := phase == "durchbruch"
		var tempo := 0.0
		if rennt:
			if not w.has("wurf") or w.has("anfuehrer"):
				b.steht = false
				tempo = w.tempo * 1.6
		elif not b.steht and not _schub.get(b.id, false):
			tempo = w.tempo
		var weg := tempo * delta
		var grenze: float = 60.0 if rennt else b.stand_z()
		var soll := minf(_soll.get(b.id, b.z) + weg, grenze)
		_soll[b.id] = soll
		var z: float = minf(b.z + weg, grenze)
		b.z = soll if absf(soll - z) > SPRUNG_WEIT else lerpf(z, soll, 1.0 - exp(-9.0 * delta))
		b.brennt = maxf(0.0, b.brennt - delta)
		b.einordnen(hoehe)

# --- Spieler ---

func lage_gemeldet(nr: int, s: Dictionary, neu: Dictionary) -> void:
	s.waffe = neu.waffe
	_lagen[nr] = {"rest": GLEITEN, "ziel": neu}
	if s.ort.distance_to(neu.ort) > SPRUNG_WEIT:
		s.ort = neu.ort
	if neu.ladung < s.ladung: # losgelassen, das springt auch in Wirklichkeit
		s.ladung = neu.ladung

func vergessen(nr: int) -> void:
	_lagen.erase(nr)

func lagen_schritt(delta: float, spieler: Dictionary) -> void:
	for nr: int in _lagen:
		var l: Dictionary = _lagen[nr]
		if not spieler.has(nr) or l.rest <= 0.0:
			continue
		var s: Dictionary = spieler[nr]
		var t := clampf(delta / l.rest, 0.0, 1.0)
		l.rest -= delta
		var z: Dictionary = l.ziel
		s.ort = s.ort.lerp(z.ort, t)
		s.gier = lerp_angle(s.gier, z.gier, t)
		s.nick = lerpf(s.nick, z.nick, t)
		s.ladung = lerpf(s.ladung, z.ladung, t)
		s.gang = lerpf(s.gang, z.gang, t)
