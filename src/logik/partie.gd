extends RefCounted
## Der Ablauf einer Partie beim Gastgeber: Wellen, Brocken, Treffer, Türme, Mauer, Abstimmung.
## Kennt weder Bild noch Netz. Alles Sichtbare meldet sie über das Signal "ereignis".

signal ereignis(name: String, werte: Array)

const Werte := preload("res://src/daten/werte.gd")
const Team := preload("res://src/logik/team.gd")
const Brocken := preload("res://src/logik/brocken.gd")
const Wellenplan := preload("res://src/logik/wellenplan.gd")

var team := Team.new()
var zufall := RandomNumberGenerator.new()
var phase := "pause" ## pause (Ruhe, bis jemand läutet), vorlauf, welle, durchbruch, bau
var rest := 0.0 ## Sekunden bis zum Ende von Vorlauf, Durchbruch oder Bau. In der Ruhe und in der Welle ohne Bedeutung.
var laeuter := 0 ## wer die Glocke geläutet hat, 0: niemand oder schon gegangen
var mauer := Werte.MAUERKRAFT
var brocken: Array[Brocken] = []
var kommen := [] ## noch nicht erschienene Brocken der Welle
var naechster := 0.0
var spieler := {} ## Nummer: {name, ort, benommen, treffer: [Zeiten], besiegt, schaden, schuesse, trifft, schwach}
var staerke := 1 ## Spielerzahl, für die die laufende Welle gebaut wurde
var abstimmung := {} ## {von, rest, ja: []}
var zeit := 0.0
var kratzer := 0.0

var _id := 0
var _unterwegs := [] ## Turmpfeile: [Zeit, Brocken, Schaden]
var _wuerfe := [] ## [Zeit, Ort, Schaden]
var _turm := {} ## Platz: {rest, zahl}
var _seite := 1.0

func _init(stand := {}) -> void:
	zufall.randomize()
	if not stand.is_empty():
		team.d = stand
	mauer = team.mauer_max()

func hoehe() -> float:
	return Werte.MAUER_HOEHE[int(team.d.stock)]

# --- Spieler ---

func beitreten(nr: int, name: String) -> void:
	spieler[nr] = {"name": name, "ort": Vector3(0.0, 0.0, 2.0), "benommen": 0.0, "treffer": [], "besiegt": 0, "schaden": 0.0, "schuesse": 0, "trifft": 0, "schwach": 0}

func verlassen(nr: int) -> void:
	if not spieler.has(nr):
		return
	var beschlossen: bool = not abstimmung.is_empty() and abstimmung.ja.size() >= noetige_stimmen()
	spieler.erase(nr)
	if nr == laeuter:
		laeuter = 0 # seine Nummer bekommt vielleicht gleich jemand anderes. Die Welle kommt trotzdem.
	if phase == "welle" and spieler.size() >= 1 and spieler.size() < staerke:
		# Der Rest der Welle wird sofort leichter
		var f: float = Werte.TEAM_LEBEN[spieler.size() - 1] / Werte.TEAM_LEBEN[staerke - 1]
		for b in brocken:
			b.leben *= f
			b.leben_max *= f
		for k: Dictionary in kommen:
			k.leben *= f
		staerke = spieler.size()
	if not abstimmung.is_empty():
		# Wer gefragt hat, ist weg: Die Frage verfällt, sonst könnte sie niemand mehr zurückziehen.
		# War es schon beschlossen, übernimmt der Nächste, der zugestimmt hat.
		abstimmung.ja.erase(nr)
		if nr == abstimmung.von and (not beschlossen or abstimmung.ja.is_empty()):
			abstimmung = {}
			ereignis.emit("abstimmung", [{}])
		else:
			if nr == abstimmung.von:
				abstimmung.von = abstimmung.ja[0]
			ereignis.emit("abstimmung", [abstimmung.duplicate(true)])
			_abstimmung_pruefen()

# --- Zeit ---

func schritt(delta: float) -> void:
	zeit += delta
	team.d.spielzeit += delta
	for s: Dictionary in spieler.values():
		s.benommen = maxf(0.0, s.benommen - delta)
	# Ist die Mehrheit schon da, wartet der Bau nur noch auf das Ende der Welle. Dann läuft die Frage nicht mehr ab.
	if not abstimmung.is_empty() and abstimmung.ja.size() < noetige_stimmen():
		abstimmung.rest -= delta
		if abstimmung.rest <= 0.0:
			abstimmung = {}
			ereignis.emit("abstimmung", [{}])
	match phase:
		"vorlauf":
			rest -= delta
			if rest <= 0.0:
				welle_starten()
		"welle": _welle(delta)
		"durchbruch":
			rest -= delta
			_durchrennen(delta)
			if rest <= 0.0:
				_pause()
		"bau":
			rest -= delta
			if rest <= 0.0:
				_pause()

## Ruhe ohne Zeitlimit: Die nächste Welle kommt erst, wenn jemand läutet
func _pause() -> void:
	phase = "pause"
	rest = 0.0
	laeuter = 0
	brocken.clear()
	mauer = team.mauer_max()
	ereignis.emit("pause", [])
	_abstimmung_pruefen()

func glocke(nr: int) -> void:
	if phase == "pause" and spieler.has(nr):
		phase = "vorlauf"
		rest = Werte.VORLAUF
		laeuter = nr
		ereignis.emit("glocke", [nr])

func welle_starten() -> void:
	phase = "welle"
	rest = 0.0
	staerke = clampi(spieler.size(), 1, 4)
	mauer = team.mauer_max()
	kratzer = 0.0
	kommen = Wellenplan.bauen(int(team.d.kampf_stock), int(team.d.welle), staerke)
	naechster = 0.0
	_unterwegs.clear()
	_wuerfe.clear()
	ereignis.emit("welle", [int(team.d.kampf_stock), int(team.d.welle), kommen.size()])

func _welle(delta: float) -> void:
	naechster -= delta
	if not kommen.is_empty() and naechster <= 0.0:
		naechster += Werte.ABSTAND / Werte.TEAM_ANZAHL[staerke - 1]
		_erscheinen(kommen.pop_front())
	for b in brocken.duplicate():
		_bewegen(b, delta)
	_tuerme(delta)
	_wuerfe_landen(delta)
	if team.hat("flinke_maurer") and mauer > 0.0:
		mauer = minf(team.mauer_max(), mauer + team.mauer_max() * Werte.SKILL.flinke_maurer * delta)
	if mauer <= 0.0:
		_durchbruch()
	elif brocken.is_empty() and kommen.is_empty():
		var sauber := kratzer <= 0.0
		team.welle_gehalten()
		ereignis.emit("gehalten", [sauber])
		_pause()

func _erscheinen(k: Dictionary) -> void:
	var b := Brocken.new()
	_id = _id % 60000 + 1 # passt so in zwei Bytes, wenn es über das Netz geht
	b.id = _id
	b.art = k.art
	b.leben = k.leben
	b.leben_max = k.leben
	b.muenzen = k.muenzen
	b.schaden = k.schaden
	b.wurf = k.wurf
	b.wurf_rest = Werte.BROCKEN[k.art].get("wurf_takt", 0.0) * 0.5
	# abwechselnd links und rechts, damit man sich bewegen und umsehen muss
	_seite = -_seite
	var breit := 0.35 if b.ist_anfuehrer() else 1.0
	b.start_x = _seite * zufall.randf_range(0.1, 1.0) * Werte.FELD_BREITE * breit
	b.ziel_x = clampf(b.start_x * 0.5 + zufall.randf_range(-9.0, 9.0) * breit, -Werte.ZIEL_BREITE, Werte.ZIEL_BREITE)
	b.phase = zufall.randf() * TAU
	b.einordnen(hoehe())
	brocken.append(b)
	ereignis.emit("erscheint", [b.als_liste()])

func _bewegen(b: Brocken, delta: float) -> void:
	var w: Dictionary = Werte.BROCKEN[b.art]
	if b.brennt > 0.0:
		b.brennt -= delta
		_verletzen(b, Werte.SKILL.brandsatz.schaden * team.schmiede_faktor() * delta, -1, "feuer")
		if b.leben <= 0.0:
			return
	if b.schub > 0.0:
		var weg := minf(b.schub, delta * 14.0)
		b.schub -= weg
		b.z = maxf(b.z - weg, -Werte.LAUFWEG)
	elif b.z < b.stand_z():
		b.z = minf(b.z + w.tempo * delta, b.stand_z())
	b.steht = b.z >= b.stand_z() - 0.01
	b.einordnen(hoehe())
	if b.wurf > 0.0 and (b.steht or b.ist_anfuehrer()) and b.z > -115.0:
		b.wurf_rest -= delta
		if b.wurf_rest <= 0.0:
			b.wurf_rest += w.wurf_takt
			_werfen(b)
	if b.steht and b.schaden > 0.0:
		_mauer_schaden(b.schaden * delta)

func _mauer_schaden(menge: float) -> void:
	mauer -= menge
	kratzer += menge

func _werfen(b: Brocken) -> void:
	var ziel := Vector3(zufall.randf_range(-14.0, 14.0), 0.0, 1.5)
	if not spieler.is_empty():
		var s: Dictionary = spieler.values()[zufall.randi() % spieler.size()]
		ziel = Vector3(s.ort.x, 0.0, clampf(s.ort.z, 1.0, 9.0))
	_wuerfe.append([Werte.WURF_FLUG, ziel, b.wurf])
	ereignis.emit("wurf", [b.id, b.mitte() + Vector3(0.0, 2.0, 0.0), ziel])

func _wuerfe_landen(delta: float) -> void:
	for w: Array in _wuerfe.duplicate():
		w[0] -= delta
		if w[0] > 0.0:
			continue
		_wuerfe.erase(w)
		_mauer_schaden(w[2])
		ereignis.emit("einschlag", [w[1]])
		for nr: int in spieler:
			var s: Dictionary = spieler[nr]
			if s.benommen <= 0.0 and Vector2(s.ort.x - w[1].x, s.ort.z - w[1].z).length() < Werte.WURF_RADIUS:
				s.treffer = s.treffer.filter(func(t: float) -> bool: return zeit - t < Werte.TREFFER_FENSTER)
				s.treffer.append(zeit)
				if s.treffer.size() >= Werte.TREFFER_BIS_BENOMMEN:
					s.treffer = []
					s.benommen = Werte.BENOMMEN
					ereignis.emit("benommen", [nr, Werte.BENOMMEN])
				else:
					ereignis.emit("getroffen", [nr, s.treffer.size()])

func aufhelfen(helfer: int, wem: int) -> void:
	if helfer == wem or not spieler.has(wem) or not spieler.has(helfer) or spieler[wem].benommen <= 0.0 or spieler[helfer].benommen > 0.0:
		return
	if spieler[wem].ort.distance_to(spieler[helfer].ort) <= Werte.AUFHELFEN_WEITE + 1.0:
		spieler[wem].benommen = 0.0
		ereignis.emit("aufgeholfen", [helfer, wem])

# --- Treffer ---

func finden(id: int) -> Brocken:
	for b in brocken:
		if b.id == id:
			return b
	return null

func geschossen(nr: int, zahl := 1) -> void:
	team.d.statistik.schuesse += zahl
	if spieler.has(nr):
		spieler[nr].schuesse += zahl

## Schaden eines Treffers, bevor er abgezogen wird
func treffer_schaden(b: Brocken, waffe: String, ladung: float, schwach: bool, front: bool, entfernung: float) -> float:
	var w: Dictionary = Werte.WAFFEN[waffe]
	var s := team.schaden(waffe) * ladung
	if waffe == "jagdbogen" and team.hat("zwei_finger"):
		s *= Werte.SKILL.zwei_finger.anteil
	if w.has("voll_bis"):
		s *= lerpf(1.0, w.fern_faktor, clampf((entfernung - w.voll_bis) / (w.fern_ab - w.voll_bis), 0.0, 1.0))
	if schwach:
		s *= Werte.SCHWACHSTELLE
	elif front and not b.front_weg:
		s *= Werte.BROCKEN[b.art].get("front", 1.0)
	return s

func treffer(nr: int, id: int, waffe: String, ladung: float, schwach: bool, front: bool, entfernung: float, ort: Vector3) -> void:
	var b := finden(id)
	if b == null or phase != "welle" or not waffe in team.d.waffen:
		return
	ladung = clampf(ladung, 0.0, 1.0)
	team.d.statistik.treffer += 1
	if schwach:
		team.d.statistik.schwach += 1
	if spieler.has(nr):
		spieler[nr].trifft += 1
		if schwach:
			spieler[nr].schwach += 1
	var s := treffer_schaden(b, waffe, ladung, schwach, front, entfernung)
	_verletzen(b, s, nr, "schwach" if schwach else ("front" if front and not b.front_weg else "treffer"), ort)
	if waffe == "jagdbogen" and team.hat("splitterpfeil"):
		var sp: Dictionary = Werte.SKILL.splitterpfeil
		_explosion(ort, sp.radius, s * sp.anteil / (Werte.SCHWACHSTELLE if schwach else 1.0), nr, sp.ziele)
	if waffe == "pistole" and team.hat("querschlaeger"):
		var q: Dictionary = Werte.SKILL.querschlaeger
		var ziel: Brocken = null
		var nah: float = q.radius
		for a in brocken:
			var weit := a.mitte().distance_to(ort)
			if a != b and weit < nah:
				nah = weit
				ziel = a
		if ziel:
			ereignis.emit("querschlaeger", [ort, ziel.mitte()])
			_verletzen(ziel, s * q.anteil / (Werte.SCHWACHSTELLE if schwach else 1.0), nr, "treffer", ziel.mitte())

func _explosion(ort: Vector3, radius: float, schaden: float, nr: int, hoechstens := 99) -> void:
	radius = team.explosion_radius(radius)
	ereignis.emit("explosion", [ort, radius])
	var zahl := 0
	for b in brocken.duplicate():
		if b.leben <= 0.0 or zahl >= hoechstens:
			continue
		var k: Array = Werte.BROCKEN[b.art].koerper[0]
		if b.mitte().distance_to(ort) > radius + k[3]:
			continue
		zahl += 1
		if team.hat("brandsatz"):
			b.brennt = Werte.SKILL.brandsatz.dauer
			ereignis.emit("brennt", [b.id])
		if team.hat("wucht"):
			b.schub = maxf(b.schub, Werte.SKILL.wucht.meter * Werte.BROCKEN[b.art].stoss)
		_verletzen(b, schaden, nr, "explosion", b.mitte())

func _verletzen(b: Brocken, menge: float, nr: int, wie: String, ort := Vector3.INF) -> void:
	if b.leben <= 0.0:
		return
	menge = minf(menge, b.leben)
	b.leben -= menge
	if b.leben < 0.05: # Rundungsrest
		b.leben = 0.0
	if spieler.has(nr):
		spieler[nr].schaden += menge
	if wie != "feuer":
		ereignis.emit("schaden", [b.id, menge, wie, b.mitte() if ort == Vector3.INF else ort, nr])
	var w: Dictionary = Werte.BROCKEN[b.art]
	if w.has("front_bis") and not b.front_weg and b.leben <= b.leben_max * w.front_bis:
		b.front_weg = true
		ereignis.emit("panzer_bricht", [b.id])
	if b.leben <= 0.0:
		_besiegt(b, nr, wie)

func _besiegt(b: Brocken, nr: int, wie: String) -> void:
	brocken.erase(b)
	var geld: float = b.muenzen * team.d.stimmung
	team.d.muenzen += geld
	team.d.statistik.besiegt += 1
	team.d.statistik.verdient += geld
	if spieler.has(nr):
		spieler[nr].besiegt += 1
	ereignis.emit("besiegt", [b.id, geld, wie, nr])
	if b.ist_anfuehrer() and int(team.d.kampf_stock) == int(team.d.stock) and not team.anfuehrer_besiegt(int(team.d.stock)):
		team.d.anfuehrer.append(int(team.d.stock))
		team.d.punkte += Werte.PUNKTE_ANFUEHRER
		ereignis.emit("skillpunkte", [Werte.PUNKTE_ANFUEHRER])
	if wie == "schwach":
		_explosion(b.schwachpunkt(), Werte.SPLITTERKNALL.radius, Werte.SPLITTERKNALL.schaden * team.schmiede_faktor(), nr)

# --- Türme ---

func turm_ort(platz: int) -> Vector3:
	return Vector3(-10.0 if platz % 2 == 0 else 10.0, 5.6, 3.4)

func _tuerme(delta: float) -> void:
	for t: Dictionary in team.d.tuerme:
		var platz := int(t.platz)
		var w: Dictionary = Werte.TUERME[t.art]
		var z: Dictionary = _turm.get_or_add(platz, {"rest": 1.0, "zahl": 0})
		z.rest -= delta
		if z.rest > 0.0:
			continue
		var da := brocken.filter(func(b: Brocken) -> bool: return b.leben > 0.0 and b.ort.distance_to(turm_ort(platz)) < w.reichweite)
		if da.is_empty():
			z.rest = 0.2
			continue
		z.rest = w.takt
		z.zahl += 1
		var sicher := team.hat("adleraugen")
		if sicher:
			da.sort_custom(func(a: Brocken, b: Brocken) -> bool: return a.z > b.z)
		var pfeile := 1
		if team.hat("pfeilhagel") and z.zahl % int(Werte.SKILL.pfeilhagel.jeder) == 0:
			pfeile = Werte.SKILL.pfeilhagel.pfeile
		var erster := 0 if sicher else zufall.randi() % da.size()
		for i in pfeile:
			var b: Brocken = da[(erster + i) % da.size()]
			var trifft: bool = sicher or zufall.randf() < w.treffer
			var flug: float = turm_ort(platz).distance_to(b.ort) / w.pfeil_tempo
			var s: float = team.turm_schaden(t.art) * Werte.TEAM_LEBEN[staerke - 1]
			if b.ist_anfuehrer():
				s *= Werte.TURM_GEGEN_ANFUEHRER
			if trifft:
				_unterwegs.append([flug, b, s])
			ereignis.emit("turmschuss", [platz, b.id, trifft, flug, pfeile > 1])
	for u: Array in _unterwegs.duplicate():
		u[0] -= delta
		if u[0] <= 0.0:
			_unterwegs.erase(u)
			var ziel: Brocken = u[1]
			if ziel.leben > 0.0:
				_verletzen(ziel, u[2], 0, "turm", ziel.mitte())

# --- Mauer ---

func _durchbruch() -> void:
	mauer = 0.0
	phase = "durchbruch"
	rest = Werte.DURCHBRUCH_DAUER
	kommen.clear()
	_unterwegs.clear()
	_wuerfe.clear()
	team.welle_verloren()
	ereignis.emit("durchbruch", [_loch_x()])

## Wer die Partie mitten in der Welle beendet, verliert sie wie bei einem Durchbruch, nur ohne Schauspiel.
## Gespeichert wird danach, also kommt er beim nächsten Mal in der Ruhe davor an.
func aufgeben() -> void:
	if phase != "welle":
		return
	kommen.clear()
	_unterwegs.clear()
	_wuerfe.clear()
	brocken.clear()
	team.welle_verloren()
	abstimmung = {} # niemand ist mehr da, für den gebaut werden soll
	phase = "pause"
	laeuter = 0
	mauer = team.mauer_max()

## Das Loch bricht dort auf, wo die meisten Brocken stehen
func _loch_x() -> float:
	var summe := 0.0
	var n := 0
	for b in brocken:
		if b.steht and b.schaden > 0.0:
			summe += b.ziel_x
			n += 1
	return summe / n if n > 0 else 0.0

func _durchrennen(delta: float) -> void:
	for b in brocken:
		if b.wurf <= 0.0 or b.ist_anfuehrer():
			b.steht = false
			b.z += Werte.BROCKEN[b.art].tempo * 1.6 * delta
			b.einordnen(hoehe())

# --- Käufe ---

func kaufen(nr: int, id: String) -> void:
	var grund: String = team.sperre(id)
	if grund == "" and id == "stockwerk" and phase != "pause":
		grund = "Die Glocke hat schon geläutet. Hochbauen geht nach der Welle." if phase == "vorlauf" else "Hochbauen geht nur zwischen zwei Wellen."
	if grund != "":
		ereignis.emit("geht_nicht", [nr, grund])
		return
	if id == "stockwerk" and spieler.size() > 1:
		if abstimmung.is_empty():
			abstimmung = {"von": nr, "rest": Werte.ABSTIMMUNG, "ja": [nr]}
			ereignis.emit("abstimmung", [abstimmung.duplicate(true)])
			_abstimmung_pruefen()
		else:
			stimme(nr, true)
		return
	_ausfuehren(nr, id)

func noetige_stimmen() -> int:
	return spieler.size() / 2 + 1

func stimme(nr: int, ja: bool) -> void:
	if abstimmung.is_empty() or not spieler.has(nr):
		return
	if not ja:
		if nr == abstimmung.von:
			abstimmung = {}
			ereignis.emit("abstimmung", [{}])
		return
	if not nr in abstimmung.ja:
		abstimmung.ja.append(nr)
		ereignis.emit("abstimmung", [abstimmung.duplicate(true)])
	_abstimmung_pruefen()

func _abstimmung_pruefen() -> void:
	if abstimmung.is_empty() or abstimmung.ja.size() < noetige_stimmen():
		return
	if phase != "pause":
		return # wird gleich nach der Welle noch einmal geprüft
	var von: int = abstimmung.von
	abstimmung = {}
	ereignis.emit("abstimmung", [{}])
	_ausfuehren(von, "stockwerk")

func _ausfuehren(nr: int, id: String) -> void:
	var grund: String = team.kaufen(id)
	if grund != "":
		ereignis.emit("geht_nicht", [nr, grund])
		return
	ereignis.emit("gekauft", [nr, id])
	if id == "stockwerk":
		if team.d.abschnitt_fertig:
			ereignis.emit("abschnitt_fertig", [])
			_pause()
		else:
			phase = "bau"
			rest = Werte.BAU_DAUER
			brocken.clear()
			mauer = team.mauer_max()
			ereignis.emit("hochbau", [int(team.d.stock)])

func neu_verteilen(nr: int) -> void:
	if team.neu_verteilen():
		ereignis.emit("neu_verteilt", [nr])
	else:
		ereignis.emit("geht_nicht", [nr, "Neu verteilen geht einmal pro Stockwerk."])
