extends RefCounted
## Drei Plätze zum Speichern. Jede Datei: {version, gespeichert, team}. team ist genau Team.d.
## Geschrieben wird erst daneben und dann umbenannt, die vorige Fassung bleibt als Sicherheitskopie (.alt).
## Neue Felder brauchen nur einen Vorgabewert in Team.neu(). Ändert sich die Bedeutung eines Feldes,
## VERSION erhöhen und in SCHRITTE eintragen, wie die alte Fassung umgewandelt wird.

const Werte := preload("res://src/daten/werte.gd")
const Skilltree := preload("res://src/daten/skilltree.gd")
const Team := preload("res://src/logik/team.gd")

const ORDNER := "user://spielstaende/"
const PLAETZE := 3
const VERSION := 1
const RIESIG := 1e300

## Alte Fassung: Funktion, die daraus die nächste macht. Beispiel: {1: _von_1_auf_2}
static var schritte := {}
## Was beim letzten Laden oder Speichern zu sagen war, sonst leer
static var hinweis := ""

static func pfad(platz: int) -> String:
	return ORDNER + "platz%d.json" % platz

# --- Laden ---

## Leer, wenn der Platz frei ist oder sich nicht laden lässt (dann steht in hinweis, warum)
static func laden(platz: int) -> Dictionary:
	hinweis = ""
	var d := _lesen(platz)
	if d.is_empty():
		return {}
	if d.version > VERSION:
		hinweis = "Dieser Spielstand stammt aus einer neueren Version. Starte das Spiel neu, damit es sich aktualisiert."
		return {}
	if d.kopie:
		hinweis = "Der letzte Spielstand war beschädigt. Geladen wurde die Sicherheitskopie davor."
	return bereinigen(umwandeln(d.team, d.version, VERSION, schritte))

## Drei Einträge {leer, stock, spielzeit, datum, gesperrt}. gesperrt: aus einer neueren Version, nur ansehen
static func uebersicht() -> Array:
	var liste := []
	for platz in PLAETZE:
		var d := _lesen(platz)
		if d.is_empty():
			liste.append({"leer": true, "stock": 0, "spielzeit": 0.0, "datum": "", "gesperrt": false})
			continue
		liste.append({"leer": false, "stock": maxi(1, int(_zahl(d.team.get("stock"), 1.0))), "spielzeit": maxf(0.0, _zahl(d.team.get("spielzeit"), 0.0)),
			"datum": _datum(int(d.gespeichert)), "gesperrt": d.version > VERSION})
	return liste

static func _datum(wann: int) -> String:
	var t := Time.get_datetime_dict_from_unix_time(wann + int(Time.get_time_zone_from_system().bias) * 60)
	return "%02d.%02d.%d, %02d:%02d Uhr" % [t.day, t.month, t.year, t.hour, t.minute]

## {version, gespeichert, team, kopie} oder leer. Nimmt die Sicherheitskopie, wenn die Datei kaputt oder verschwunden ist.
static func _lesen(platz: int) -> Dictionary:
	var p := pfad(platz)
	var d := _datei(p)
	if not d.is_empty():
		d.kopie = false
		return d
	var kaputt := FileAccess.file_exists(p)
	# Ohne Hauptdatei brach das Speichern genau zwischen den beiden Umbenennungen ab, dann liegt die neueste daneben
	if not kaputt:
		d = _datei(p + ".neu")
	if d.is_empty():
		d = _datei(p + ".alt")
	if not d.is_empty():
		d.kopie = kaputt
	return d

static func _datei(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_bytes(p).get_string_from_utf8()) != OK or not j.data is Dictionary:
		return {}
	var d: Dictionary = j.data
	if not d.get("team") is Dictionary or not d.get("version") is float:
		return {}
	return {"version": int(d.version), "gespeichert": _zahl(d.get("gespeichert"), 0.0), "team": d.team}

static func umwandeln(d: Dictionary, von: int, bis: int, kette: Dictionary) -> Dictionary:
	while von < bis:
		if kette.has(von):
			d = kette[von].call(d)
		von += 1
	return d

# --- Speichern ---

static func speichern(platz: int, d: Dictionary) -> bool:
	hinweis = ""
	if platz < 0 or platz >= PLAETZE:
		return false
	var p := pfad(platz)
	var vorher := _datei(p)
	if not vorher.is_empty() and vorher.version > VERSION:
		hinweis = "Auf diesem Platz liegt ein Spielstand aus einer neueren Version. Er bleibt unberührt."
		return false
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var f := FileAccess.open(p + ".neu", FileAccess.WRITE)
	var gut := f != null and f.store_string(JSON.stringify({"version": VERSION, "gespeichert": int(Time.get_unix_time_from_system()), "team": bereinigen(d)}, "\t", true, true))
	if f:
		f.close()
	if not gut or _datei(p + ".neu").is_empty():
		hinweis = "Speichern hat nicht geklappt. Ist die Festplatte voll?"
		return false
	# Nur eine gesunde Fassung darf die Sicherheitskopie ersetzen
	if not vorher.is_empty():
		DirAccess.rename_absolute(p, p + ".alt")
	if DirAccess.rename_absolute(p + ".neu", p) != OK:
		hinweis = "Speichern hat nicht geklappt. Ein anderes Programm hält die Datei fest."
		return false
	return true

static func loeschen(platz: int) -> void:
	for ende: String in ["", ".neu", ".alt"]:
		if FileAccess.file_exists(pfad(platz) + ende):
			DirAccess.remove_absolute(pfad(platz) + ende)

# --- Ordnung schaffen ---

static func _zahl(w: Variant, sonst: float) -> float:
	return float(w) if (w is float or w is int) and is_finite(float(w)) else sonst

## Bringt einen Stand auf die Form von Team.neu(): fehlende Felder, ganze Zahlen, sinnvolle Grenzen, nur Bekanntes
static func bereinigen(roh: Dictionary) -> Dictionary:
	var d := _angleichen(Team.neu(), roh)
	d.stock = clampi(d.stock, 1, Werte.LETZTES_STOCKWERK)
	d.kampf_stock = clampi(d.kampf_stock, 1, d.stock)
	d.welle = clampi(d.welle, 0, Werte.WELLEN[d.kampf_stock].size() - 1)
	d.schmiede = clampi(d.schmiede, 0, 5000)
	d.werkstatt = clampi(d.werkstatt, 0, 5000)
	d.stimmung = clampf(d.stimmung, Werte.STIMMUNG_MINIMUM, 1.0)
	d.punkte = clampi(d.punkte, 0, 100000)
	d.neu_verteilt = clampi(d.neu_verteilt, 0, d.stock)
	var waffen := ["jagdbogen"]
	for w: Variant in d.waffen:
		if w is String and Werte.WAFFEN.has(w) and not w in waffen:
			waffen.append(w)
	d.waffen = waffen
	var plaetze := 0
	for ab: int in Werte.TURM_PLAETZE:
		if ab <= d.stock:
			plaetze = maxi(plaetze, Werte.TURM_PLAETZE[ab])
	var tuerme := []
	for t: Variant in d.tuerme:
		if t is Dictionary and t.get("art") is String and Werte.TUERME.has(t.art) and tuerme.size() < plaetze:
			var neu: Dictionary = t.duplicate(true)
			neu.platz = tuerme.size()
			tuerme.append(neu)
	d.tuerme = tuerme
	var anfuehrer := []
	for a: Variant in d.anfuehrer:
		var s := int(_zahl(a, 0.0))
		if s >= 1 and s <= d.stock and not s in anfuehrer:
			anfuehrer.append(s)
	d.anfuehrer = anfuehrer
	d.hinweise = d.hinweise.filter(func(h: Variant) -> bool: return h is String and h.length() <= 64).slice(0, 200)
	d.skills = _skills(d.skills, d.punkte)
	return d

## Passt die Verteilung nicht zu den Punkten, gibt es alle Punkte frei zurück
static func _skills(roh: Dictionary, punkte: int) -> Dictionary:
	var gut := {}
	var kosten := 0
	for id: Variant in roh:
		var s := Skilltree.skill(str(id))
		var n := int(_zahl(roh[id], 0.0))
		if not s.is_empty() and n > 0:
			gut[str(id)] = mini(n, s.stufen)
			kosten += s.kosten * gut[str(id)]
	return gut if kosten <= punkte else {}

static func _angleichen(muster: Dictionary, roh: Dictionary) -> Dictionary:
	var d := {}
	for k: String in muster:
		var soll: Variant = muster[k]
		var ist: Variant = roh.get(k)
		match typeof(soll):
			TYPE_INT: d[k] = int(clampf(_zahl(ist, soll), 0.0, 9e15))
			TYPE_FLOAT: d[k] = clampf(_zahl(ist, soll), 0.0, RIESIG)
			TYPE_DICTIONARY:
				if soll.is_empty():
					d[k] = ist.duplicate(true) if ist is Dictionary else {}
				else:
					d[k] = _angleichen(soll, ist if ist is Dictionary else {})
			TYPE_ARRAY: d[k] = ist.duplicate(true) if ist is Array else soll
			_: d[k] = ist if typeof(ist) == typeof(soll) else soll
	return d
