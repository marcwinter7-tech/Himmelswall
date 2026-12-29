extends RefCounted
## Welche Art sich nach welcher Datei bewegt. Jede Art hat ihre eigene Datei (und ihre eigenen Shader),
## so kann an mehreren Arten gleichzeitig gearbeitet werden, ohne dass jemand diese Liste anfasst.

const Alt := preload("res://src/oberflaeche/kampf/bewegung/alt.gd")
const BEWEGUNG := {
	"laeufer": preload("res://src/oberflaeche/kampf/bewegung/laeufer.gd"),
	"panzerling": preload("res://src/oberflaeche/kampf/bewegung/panzerling.gd"),
	"werfer": preload("res://src/oberflaeche/kampf/bewegung/werfer.gd"),
	"anfuehrer1": preload("res://src/oberflaeche/kampf/bewegung/anfuehrer.gd"),
	"anfuehrer2": preload("res://src/oberflaeche/kampf/bewegung/anfuehrer.gd"),
	"anfuehrer3": preload("res://src/oberflaeche/kampf/bewegung/anfuehrer.gd"),
}

static func fuer(art: String) -> GDScript:
	return BEWEGUNG.get(art, Alt)
