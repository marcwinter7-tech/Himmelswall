extends Node3D
## Die Glocke im Holzrahmen. Beim Läuten schwingt sie aus, der Klöppel hinkt hinterher.
## Wartet in der Ruhe alles auf sie, wiegt sie sich ab und zu leicht und glänzt auf.

signal summt ## sie wiegt sich gerade von allein, Gelegenheit für einen leisen Ton

const Orte := preload("res://src/daten/orte.gd")
const Stoff := preload("res://src/oberflaeche/figuren/waffen_stoff.gd")
const GLANZ := preload("res://assets/shader/glanz.gdshader")
const SCHIMMER := preload("res://assets/shader/schimmer.gdshader")
const AUFHAENGUNG := Vector3(0.0, 1.86, 0.0)
const GLANZ_ORT := Vector3(-0.17, -0.30, -0.24) ## an der Glocke, zur Mauermitte hin
const RUHE_TAKT := 10.0 ## Sekunden von einem Wiegen zum nächsten
const RUHE_ERSTES := 7.0 ## so weit ist der Takt schon, wenn die Ruhe beginnt
const RUHE_DAUER := 3.6
const RUHE_WEITE := 0.13

var _sitzung: Node
var _einstellungen: RefCounted
var _glocke: MeshInstance3D
var _kloeppel: Node3D
var _licht := ShaderMaterial.new() ## wandernder Streif
var _glanz := ShaderMaterial.new() ## kleiner Stern
var _schwung := 0.0
var _zeit := 0.0
var _ruhe := RUHE_ERSTES
var _hell := 0.0

func bauen(sitzung: Node, einstellungen: RefCounted) -> void:
	_sitzung = sitzung
	_einstellungen = einstellungen
	position = Orte.GLOCKE
	Stoff.ding("glocke_rahmen", self, false)
	_glocke = Stoff.ding("glocke", self, false, AUFHAENGUNG)
	_kloeppel = Stoff.ding("glocke_kloeppel", self, false, AUFHAENGUNG)
	_licht.shader = SCHIMMER
	_glocke.material_overlay = _licht
	_glanz.shader = GLANZ
	var q := QuadMesh.new()
	q.size = Vector2(0.44, 0.44)
	var stern := MeshInstance3D.new()
	stern.mesh = q
	stern.material_override = _glanz
	stern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stern.position = GLANZ_ORT
	_glocke.add_child(stern) # schwingt mit

func laeuten() -> void:
	_schwung = 1.0
	_zeit = 0.0

func _process(delta: float) -> void:
	_zeit += delta
	_schwung = maxf(0.0, _schwung - delta * (0.10 + 0.32 * _schwung))
	var wind := sin(Time.get_ticks_msec() * 0.0011) * 0.012
	var staerke := smoothstep(0.0, 1.0, _schwung)
	var wiegen := _wiegen(delta)
	_glocke.rotation.x = sin(_zeit * 6.2) * 0.72 * staerke + wind + wiegen.x
	_kloeppel.rotation.x = sin(_zeit * 6.2 - 0.9) * 0.50 * staerke + wind * 2.0 + wiegen.y

## Leichtes Wiegen in der Ruhe: [Glocke, Klöppel] als Winkel. Stellt nebenbei Schimmer und Glanz.
func _wiegen(delta: float) -> Vector2:
	var ruhe: bool = _sitzung != null and _sitzung.phase == "pause" and _schwung <= 0.0
	if ruhe:
		if not _sitzung.angehalten:
			_ruhe += delta
		if _ruhe >= RUHE_TAKT:
			_ruhe -= RUHE_TAKT
			summt.emit()
	else:
		_ruhe = RUHE_ERSTES
	var t := _ruhe / RUHE_DAUER
	var kraft := pow(sin(t * PI), 2.0) if ruhe and t < 1.0 else 0.0
	_hell = move_toward(_hell, kraft, delta * 3.0) # wer mitten hinein läutet, soll kein Ausknipsen sehen
	_licht.set_shader_parameter("lauf", clampf(t, 0.0, 1.0))
	_licht.set_shader_parameter("kraft", _hell)
	_glanz.set_shader_parameter("kraft", _hell if _einstellungen.werte.blitze else 0.0)
	_glanz.set_shader_parameter("dreh", t * 0.7)
	if not _einstellungen.werte.wackeln:
		return Vector2.ZERO
	return Vector2(sin(_ruhe * 4.4), sin(_ruhe * 4.4 - 0.9) * 1.5) * RUHE_WEITE * kraft
