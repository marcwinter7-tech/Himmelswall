extends RefCounted
## Persönliche Einstellungen dieses Computers. Lesen: werte.fov, ändern: setzen("fov", 80).

signal geaendert(name: String)

const DATEI := "user://einstellungen.json"
const VORGABE := {
	"name": "", "farbe": 0,
	"maus": 1.0, "maus_umkehren": false, "fov": 78.0,
	"laut_gesamt": 0.8, "laut_effekte": 0.9, "laut_musik": 0.6,
	"wackeln": true, "blitze": true, "farbenblind": false, "wissenschaftlich": false,
	"grafik": 1, # 0 schnell, 1 mittel, 2 schön
	"vollbild": true, "vsync": true, "schadenszahlen": true,
	"adresse": "",
}
const FARBEN := [Color("#d9563f"), Color("#3f8fd9"), Color("#e0a93a"), Color("#6fb04a")]

var werte := VORGABE.duplicate()

func laden() -> void:
	if not FileAccess.file_exists(DATEI):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATEI))
	if d is Dictionary:
		for k: String in VORGABE:
			if d.has(k) and typeof(d[k]) == typeof(VORGABE[k]) or (d.has(k) and VORGABE[k] is int and d[k] is float):
				werte[k] = int(d[k]) if VORGABE[k] is int else d[k]

func setzen(name: String, wert: Variant) -> void:
	werte[name] = wert
	var f := FileAccess.open(DATEI, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(werte, "\t"))
	geaendert.emit(name)
