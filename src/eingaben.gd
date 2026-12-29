extends RefCounted
## Tastenbelegung an einer Stelle. Überall nur die Namen hier abfragen, nie Tasten direkt.

const TASTEN := {
	"vor": [KEY_W, KEY_UP], "zurueck": [KEY_S, KEY_DOWN], "links": [KEY_A, KEY_LEFT], "rechts": [KEY_D, KEY_RIGHT],
	"springen": [KEY_SPACE], "rennen": [KEY_SHIFT], "nachladen": [KEY_R], "waffe1": [KEY_1], "waffe2": [KEY_2],
	"benutzen": [KEY_E], "glocke": [KEY_G], "uebersicht": [KEY_TAB], "menue": [KEY_ESCAPE], "ja": [KEY_J], "nein": [KEY_N],
}
const MAUS := {"schiessen": MOUSE_BUTTON_LEFT, "zielen": MOUSE_BUTTON_RIGHT, "waffe_vor": MOUSE_BUTTON_WHEEL_UP, "waffe_zurueck": MOUSE_BUTTON_WHEEL_DOWN}

static func anlegen() -> void:
	for name: String in TASTEN:
		_aktion(name)
		for t: int in TASTEN[name]:
			var e := InputEventKey.new()
			e.physical_keycode = t as Key
			InputMap.action_add_event(name, e)
	for name: String in MAUS:
		_aktion(name)
		var m := InputEventMouseButton.new()
		m.button_index = MAUS[name] as MouseButton
		InputMap.action_add_event(name, m)

static func _aktion(name: String) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name, 0.3)

## Beschriftung für Hinweise, zum Beispiel "E" oder "Linke Maustaste"
static func taste(name: String) -> String:
	if MAUS.has(name):
		return {"schiessen": "Linke Maustaste", "zielen": "Rechte Maustaste"}.get(name, "Mausrad")
	var k: Key = TASTEN[name][0]
	if DisplayServer.get_name() != "headless":
		k = DisplayServer.keyboard_get_label_from_physical(k)
	return {KEY_SPACE: "Leertaste", KEY_SHIFT: "Umschalt", KEY_ESCAPE: "Esc", KEY_TAB: "Tab"}.get(k, OS.get_keycode_string(k))
