extends Node
## Welche Musik läuft und welche Klänge zu den großen Ereignissen gehören. Kampfklänge macht das Kampfbild.

const Orte := preload("res://src/daten/orte.gd")
const DORF := Vector3(12.0, -8.0, 70.0)

var _sitzung: Node
var _klang: Node

func einrichten(sitzung: Node, klang: Node) -> void:
	_sitzung = sitzung
	_klang = klang
	sitzung.ereignis.connect(_ereignis)
	klang.musik("pause")
	klang.umgebung(float(sitzung.team.d.stimmung))

func _ereignis(name: String, w: Array) -> void:
	match name:
		"welle":
			_klang.spiele("welle_start")
			_klang.musik("anfuehrer" if _sitzung.team.ist_anfuehrerwelle() else "welle")
		"gehalten": _klang.spiele("gehalten")
		"pause":
			_klang.musik("pause")
			_klang.umgebung(float(_sitzung.team.d.stimmung))
		"durchbruch":
			_klang.spiele("durchbruch")
			_klang.spiele("dorfglocke", DORF)
			_klang.umgebung(float(_sitzung.team.d.stimmung))
		"skillpunkte": _klang.spiele("skillpunkte")
		"hochbau": _klang.spiele("hochbau")
		"gekauft":
			# Eigene Käufe klingen schon im Stand
			if w[0] != _sitzung.ich:
				_klang.spiele("skill" if str(w[1]).begins_with("skill:") else "kauf", Orte.STAND, -4.0)
		"abschnitt_fertig":
			_klang.spiele("schluss")
			_klang.musik("schluss")
