extends RefCounted
## Packt laufend Verschicktes klein zusammen: wo die Brocken sind und wo die Spieler stehen.
## Ein Brocken braucht 9 Bytes, ein Spieler 24. Geht ein Paket verloren, kommt gleich das nächste.

const Werte := preload("res://src/daten/werte.gd")
const PHASEN := ["pause", "welle", "durchbruch", "bau", "vorlauf"]
const Z_VON := -150.0
const Z_WEITE := 220.0
const KOPF := 9
const JE_BROCKEN := 9
const JE_SPIELER := 24

# --- Brocken ---

static func brocken_packen(phase: String, rest: float, mauer: float, liste: Array) -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(KOPF + JE_BROCKEN * liste.size())
	p.encode_u8(0, maxi(0, PHASEN.find(phase)))
	p.encode_float(1, rest)
	p.encode_float(5, mauer)
	var o := KOPF
	for b: RefCounted in liste:
		p.encode_u16(o, b.id & 0xffff)
		p.encode_u16(o + 2, clampi(roundi((b.z - Z_VON) / Z_WEITE * 65535.0), 0, 65535))
		p.encode_float(o + 4, b.leben)
		p.encode_u8(o + 8, int(b.brennt > 0.0) | int(b.front_weg) << 1 | int(b.steht) << 2 | int(b.schub > 0.0) << 3)
		o += JE_BROCKEN
	return p

## Leer bei Unsinn, sonst {phase, rest, mauer, brocken: {id: [z, leben, brennt, front_weg, steht, schub]}}
static func brocken_lesen(p: PackedByteArray) -> Dictionary:
	if p.size() < KOPF or (p.size() - KOPF) % JE_BROCKEN != 0 or p.decode_u8(0) >= PHASEN.size():
		return {}
	var d := {"phase": PHASEN[p.decode_u8(0)], "rest": p.decode_float(1), "mauer": p.decode_float(5), "brocken": {}}
	for o in range(KOPF, p.size(), JE_BROCKEN):
		var f := p.decode_u8(o + 8)
		d.brocken[p.decode_u16(o)] = [p.decode_u16(o + 2) / 65535.0 * Z_WEITE + Z_VON, p.decode_float(o + 4), f & 1 != 0, f & 2 != 0, f & 4 != 0, f & 8 != 0]
	return d

# --- Spieler ---

static func lage_packen(liste: Dictionary) -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(JE_SPIELER * liste.size())
	var waffen: Array = Werte.WAFFEN.keys()
	var o := 0
	for nr: int in liste:
		var s: Dictionary = liste[nr]
		p.encode_u8(o, nr)
		p.encode_u8(o + 1, maxi(0, waffen.find(s.waffe)))
		p.encode_u8(o + 2, clampi(roundi(s.ladung * 255.0), 0, 255))
		p.encode_u8(o + 3, clampi(ceili(s.benommen * 20.0), 0, 255))
		p.encode_float(o + 4, s.ort.x)
		p.encode_float(o + 8, s.ort.y)
		p.encode_float(o + 12, s.ort.z)
		p.encode_s16(o + 16, roundi(wrapf(s.gier, -PI, PI) * 10000.0))
		p.encode_s16(o + 18, roundi(clampf(s.nick, -PI, PI) * 10000.0))
		p.encode_float(o + 20, s.gang)
		o += JE_SPIELER
	return p

## {nr: {waffe, ladung, benommen, ort, gier, nick, gang}}. Unsinnige Werte werden begrenzt oder übersprungen.
static func lage_lesen(p: PackedByteArray) -> Dictionary:
	var d := {}
	if p.size() % JE_SPIELER != 0 or p.size() > JE_SPIELER * 4:
		return d
	var waffen: Array = Werte.WAFFEN.keys()
	for o in range(0, p.size(), JE_SPIELER):
		var ort := Vector3(p.decode_float(o + 4), p.decode_float(o + 8), p.decode_float(o + 12))
		var gang := p.decode_float(o + 20)
		if not ort.is_finite() or not is_finite(gang):
			continue
		d[p.decode_u8(o)] = {
			"waffe": waffen[mini(p.decode_u8(o + 1), waffen.size() - 1)],
			"ladung": p.decode_u8(o + 2) / 255.0,
			"benommen": p.decode_u8(o + 3) / 20.0,
			"ort": ort.clamp(Vector3(-40, -10, -10), Vector3(40, 40, 30)),
			"gier": p.decode_s16(o + 16) / 10000.0,
			"nick": p.decode_s16(o + 18) / 10000.0,
			"gang": clampf(gang, -1000000.0, 1000000.0),
		}
	return d
