extends Node
## Welche Musik läuft und welche Klänge zu den großen Ereignissen gehören. Kampfklänge macht das Kampfbild.

const Orte := preload("res://src/daten/orte.gd")
const DORF := Vector3(12.0, -8.0, 70.0)
## Die Ruhe hat kein Zeitlimit: Nach zwei Durchläufen schweigt die Musik eine Weile, dann hört man nur Wind und Dorf.
const RUHE_MUSIK := 104.0
const RUHE_STILLE := [45.0, 80.0]
## Nach dem Sieg über einen Anführer warten Klänge auf ihre Stelle in der Feier (Sekunden nach "besiegt")
const Feier := preload("res://src/oberflaeche/anzeige/siegesfeier.gd")

var _sitzung: Node
var _klang: Node
var _uhr := 0.0 ## Sekunden bis zum nächsten Wechsel zwischen Musik und Stille, nur in der Ruhe
var _still := false
var _anfuehrer := -1 ## Nummer des Anführers, der gerade auf dem Feld ist
var _schlussbild := -100000
var _sieg := -100000 ## wann zuletzt ein Anführer fiel (ms)

func einrichten(sitzung: Node, klang: Node) -> void:
	_sitzung = sitzung
	_klang = klang
	sitzung.ereignis.connect(_ereignis)
	klang.partie(sitzung)
	klang.hochbau().fertig.connect(_ruhe)
	if sitzung.phase == "welle":
		_wellenmusik() # mitten in der Welle dazugekommen
	else:
		_ruhe()
	klang.umgebung(float(sitzung.team.d.stimmung))

func _exit_tree() -> void:
	if is_instance_valid(_klang):
		_klang.hochbau().abbrechen()
		_klang.partie(null)

func _wellenmusik() -> void:
	_uhr = 0.0
	_klang.hochbau().abbrechen()
	_klang.musik("anfuehrer" if _sitzung.team.ist_anfuehrerwelle() else "welle")

func _ruhe() -> void:
	if _sitzung.phase == "welle":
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

func _nach_dem_sieg(name: String, stelle: float) -> void:
	var warten := stelle - (Time.get_ticks_msec() - _sieg) / 1000.0
	if warten > 0.0:
		await get_tree().create_timer(warten).timeout
		if not is_inside_tree():
			return
	_klang.spiele(name)

func _ereignis(name: String, w: Array) -> void:
	match name:
		"welle":
			_klang.spiele("welle_start")
			_wellenmusik()
		"erscheint":
			if str(w[0][1]).begins_with("anfuehrer"):
				_anfuehrer = w[0][0]
		"besiegt":
			if w[0] == _anfuehrer:
				_sieg = Time.get_ticks_msec()
		"gehalten": _nach_dem_sieg("gehalten", Feier.GEHALTEN)
		"pause":
			# Gleich nach dem Schlussbild kommt auch "pause": Das Schlussstück spielt dann zu Ende
			if not _klang.hochbau().laeuft() and Time.get_ticks_msec() - _schlussbild > 1000:
				_ruhe()
			_klang.umgebung(float(_sitzung.team.d.stimmung))
		"durchbruch":
			_klang.spiele("durchbruch")
			_klang.spiele("dorfglocke", DORF)
			_klang.umgebung(float(_sitzung.team.d.stimmung))
		"skillpunkte": _nach_dem_sieg("skillpunkte", Feier.PUNKTE)
		"hochbau": _uhr = 0.0 # den Bau selbst vertont hochbauklang.gd, gestartet von der Szene
		"gekauft":
			# Eigene Käufe klingen schon im Stand
			if w[0] != _sitzung.ich:
				_klang.spiele("skill" if str(w[1]).begins_with("skill:") else "kauf", Orte.STAND, -4.0)
		"abschnitt_fertig":
			_schlussbild = Time.get_ticks_msec()
			_uhr = RUHE_MUSIK
			_klang.spiele("schluss")
			_klang.musik("schluss")
