extends RefCounted
## Liest skills.json: alle 200 Skills und die 60 Waffen, Rufe und Türme, an denen sie hängen.
## Neue Skills kommen nur dort dazu ("aktiv": true), die Sternenkarte und die Regeln brauchen keinen Umbau.

const DATEI := "res://src/daten/skills.json"
const BEREICHE := {
	"schuetze": "Schütze", "zerstoerer": "Zerstörer", "baumeister": "Baumeister",
	"boegen": "Bögen", "kugeln": "Kugeln", "boeller": "Böller", "faenger": "Fänger", "elemente": "Elemente", "risse": "Risse",
	"rufe": "Rufe", "tuerme": "Türme", "verbindungen": "Verbindungen",
}
const HAUPTAESTE := ["schuetze", "zerstoerer", "baumeister"]
const WAFFENAESTE := ["boegen", "kugeln", "boeller", "faenger", "elemente", "risse"]
## Ausgegebene Punkte im Hauptast, ab denen Reihe 1 bis 4 offen ist
const REIHE_AB := {1: 0, 2: 3, 3: 9, 4: 18}
const VERBINDUNG_AB := 6

static var _skills := {}
static var _gruppen := {}

static func skills() -> Dictionary:
	if _skills.is_empty():
		_laden()
	return _skills

static func gruppen() -> Dictionary:
	if _gruppen.is_empty():
		_laden()
	return _gruppen

static func skill(id: String) -> Dictionary:
	return skills().get(id, {})

static func _laden() -> void:
	var roh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATEI))
	for g: Dictionary in roh.gruppen:
		g.ab_stock = int(g.ab_stock)
		_gruppen[g.id] = g
	for s: Dictionary in roh.skills:
		for zahl: String in ["reihe", "kosten", "stufen"]:
			s[zahl] = int(s[zahl])
		_skills[s.id] = s
