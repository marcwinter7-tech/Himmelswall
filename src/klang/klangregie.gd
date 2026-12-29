extends Node
## Welche Musik läuft und welche Klänge zu den großen Ereignissen gehören. Kampfklänge macht das Kampfbild.

const Orte := preload("res://src/daten/orte.gd")
const DORF := Vector3(12.0, -8.0, 70.0)
## Die Ruhe hat kein Zeitlimit: Nach zwei Durchläufen schweigt die Musik eine Weile, dann hört man nur Wind und Dorf.
const RUHE_MUSIK := 104.0
const RUHE_STILLE := [45.0, 80.0]

var _sitzung: Node
var _klang: Node
var _uhr := 0.0 ## Sekunden bis zum nächsten Wechsel zwischen Musik und Stille, nur in der Ruhe
var _still := false

func einrichten(sitzung: Node, klang: Node) -> void:
	_sitzung = sitzung
	_klang = klang
	sitzung.ereignis.connect(_ereignis)
	klang.partie(sitzung)
	klang.hochbau().fertig.connect(_ruhe)
	_ruhe()
	klang.umgebung(float(sitzung.team.d.stimmung))

func _exit_tree() -> void:
	if is_instance_valid(_klang):
		_klang.hochbau().abbrechen()
		_klang.partie(null)

func _ruhe() -> void:
	if _sitzung.phase in ["welle", "durchbruch"]:
		return
	_still = false
	_uhr = RUHE_MUSIK
	_klang.musik("pause")

func _process(delta: float) -> void:
	if _uhr <= 0.0 or _sitzung == null or _sitzung.phase != "pause":
		return
	_uhr -= delta
	if _uhr <= 0.0:
		_still = not _still
		_uhr = randf_range(RUHE_STILLE[0], RUHE_STILLE[1]) if _still else RUHE_MUSIK
		_klang.musik("" if _still else "pause", 7.0)

func _ereignis(name: String, w: Array) -> void:
	match name:
		"welle":
			_uhr = 0.0
			_klang.spiele("welle_start")
			_klang.musik("anfuehrer" if _sitzung.team.ist_anfuehrerwelle() else "welle")
		"gehalten": _klang.spiele("gehalten")
		"pause":
			if not _klang.hochbau().laeuft():
				_ruhe()
			_klang.umgebung(float(_sitzung.team.d.stimmung))
		"durchbruch":
			_klang.spiele("durchbruch")
			_klang.spiele("dorfglocke", DORF)
			_klang.umgebung(float(_sitzung.team.d.stimmung))
		"skillpunkte": _klang.spiele("skillpunkte")
		"hochbau":
			# Den Bau vertont hochbauklang.gd, gestartet von der Szene. Der alte Klang bleibt nur, solange sie das nicht tut.
			_uhr = 0.0
			await get_tree().process_frame
			if not _klang.hochbau().laeuft():
				_klang.spiele("hochbau")
		"gekauft":
			# Eigene Käufe klingen schon im Stand
			if w[0] != _sitzung.ich:
				_klang.spiele("skill" if str(w[1]).begins_with("skill:") else "kauf", Orte.STAND, -4.0)
		"abschnitt_fertig":
			_uhr = 0.0
			_klang.spiele("schluss")
			_klang.musik("schluss")
