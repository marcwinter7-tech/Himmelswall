extends "res://src/oberflaeche/kampf/bewegung/grund.gd"
## Moosläufer: flink, hibbelig, hüpfender Gang, wackelt mit dem ganzen Körper.
## Was die Werte am Körper bewirken, steht in assets/shader/brocken/laeufer.gdshaderinc.

const FIGUR := preload("res://assets/shader/brocken/laeufer.gdshader")
const UMRISS := preload("res://assets/shader/brocken/laeufer_umriss.gdshader")

func _init() -> void:
	takt_je_meter = 1.85 # jeder Schritt ist ein Hüpfer von rund 1,7 Metern
	gang_wechsel = 6.0
	wucht = 1.0
	halt_dauer = 0.07
	hieb_tempo = 1.1
	hieb_treffer = 0.5
	auftauch_dauer = 1.25
	tod_dauer = 0.26
	koerper = Feder.new(190.0, 8.0, 0.42)
	locker = Feder.new(95.0, 4.5, 0.26)

func platz_hoehe() -> float:
	return 1.3 if tod_art == 2 else 0.0
