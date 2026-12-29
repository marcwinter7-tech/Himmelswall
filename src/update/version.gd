extends RefCounted
## Nummer und Name der laufenden Fassung aus version.txt. Gastgeber und Mitspieler brauchen dieselbe Nummer.

static func lesen() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://version.txt"))
	if d is Dictionary and d.has("nr") and d.has("name"):
		return {"nr": int(d.nr), "name": str(d.name)}
	return {"nr": 0, "name": "?"}
