extends RefCounted
## Was dem Team gehört: Münzen, Ausbau, Skills, Fortschritt. Dazu alle Preise und was Käufe bewirken.
## Der Stand steckt komplett in "d" (nur einfache Werte), so lässt er sich speichern und verschicken.

const Werte := preload("res://src/daten/werte.gd")
const Skilltree := preload("res://src/daten/skilltree.gd")

var d := neu()

static func neu() -> Dictionary:
	return {
		"stock": 1, "kampf_stock": 1, "welle": 0, "folge": 0,
		"muenzen": 0.0, "schmiede": 0, "werkstatt": 0,
		"waffen": ["jagdbogen"], "tuerme": [],
		"punkte": 0, "skills": {}, "neu_verteilt": 0,
		"anfuehrer": [], "stimmung": 1.0, "abschnitt_fertig": false,
		"hinweise": [], "spielzeit": 0.0,
		"statistik": {"besiegt": 0, "verdient": 0.0, "wellen": 0, "durchbrueche": 0, "schuesse": 0, "treffer": 0, "schwach": 0, "kaeufe": 0},
	}

# --- Skills ---

func stufe(id: String) -> int:
	return int(d.skills.get(id, 0))

func hat(id: String) -> bool:
	return stufe(id) > 0

func punkte_ausgegeben(bereich := "") -> int:
	var summe := 0
	for id: String in d.skills:
		var s := Skilltree.skill(id)
		if not s.is_empty() and (bereich == "" or s.bereich == bereich):
			summe += s.kosten * int(d.skills[id])
	return summe

func punkte_frei() -> int:
	return int(d.punkte) - punkte_ausgegeben()

func besitzt_gruppe(g: String) -> bool:
	if g in d.waffen:
		return true
	for t: Dictionary in d.tuerme:
		if t.art == g:
			return true
	return g in Skilltree.HAUPTAESTE

## Leer, wenn der Skill jetzt gekauft werden kann, sonst der Grund in einem Satz
func skill_sperre(id: String) -> String:
	var s := Skilltree.skill(id)
	if s.is_empty() or not s.aktiv:
		return "Schläft noch. Er erwacht weiter oben an der Mauer."
	if stufe(id) >= s.stufen:
		return "Schon voll ausgebaut."
	if not besitzt_gruppe(s.gruppe):
		return "Dafür braucht ihr zuerst: %s." % Skilltree.gruppen()[s.gruppe].name
	if s.bereich in Skilltree.HAUPTAESTE:
		var noetig: int = Skilltree.REIHE_AB[s.reihe]
		if punkte_ausgegeben(s.bereich) < noetig:
			return "Erst %d Punkte in %s ausgeben." % [noetig, Skilltree.BEREICHE[s.bereich]]
	elif s.bereich in Skilltree.WAFFENAESTE and s.reihe > 1:
		for v: Dictionary in Skilltree.skills().values():
			if v.gruppe == s.gruppe and v.reihe == s.reihe - 1 and not hat(v.id):
				return "Erst „%s“ nehmen." % v.name
	if punkte_frei() < s.kosten:
		return "Kostet %d Punkte, ihr habt %d." % [s.kosten, punkte_frei()]
	return ""

func darf_neu_verteilen() -> bool:
	return int(d.neu_verteilt) < int(d.stock) and punkte_ausgegeben() > 0

# --- Wirkung: eigene Waffen ---

func schmiede_faktor(st := -1) -> float:
	return pow(Werte.SCHMIEDE_PLUS, st if st >= 0 else int(d.schmiede))

func schaden(waffe: String, st := -1) -> float:
	return Werte.WAFFEN[waffe].schaden * schmiede_faktor(st)

## Schüsse je Sekunde mal so viel
func eile() -> float:
	return 1.0 + Werte.SKILL.schnelle_finger * stufe("schnelle_finger")

func ruhe() -> float:
	return maxf(0.0, 1.0 - Werte.SKILL.ruhige_hand * stufe("ruhige_hand"))

func magazin(waffe: String) -> int:
	var w: Dictionary = Werte.WAFFEN[waffe]
	if not w.has("schuss"):
		return 0
	var n: int = Werte.SKILL.groessere_trommel if waffe == "pistole" and hat("groessere_trommel") else w.schuss
	return ceili(n * (1.0 + Werte.SKILL.volles_magazin * stufe("volles_magazin")) - 0.001)

func takt(waffe: String) -> float:
	var t: float = Werte.WAFFEN[waffe].takt / eile()
	return t * Werte.SKILL.beidhaendig.takt if waffe == "pistole" and hat("beidhaendig") else t

func explosion_radius(basis: float) -> float:
	return basis * (1.0 + Werte.SKILL.dicke_luft * stufe("dicke_luft"))

# --- Wirkung: Türme und Mauer ---

func werkstatt_faktor(st := -1) -> float:
	return pow(Werte.WERKSTATT_PLUS, st if st >= 0 else int(d.werkstatt))

func turm_schaden(art: String, st := -1) -> float:
	return Werte.TUERME[art].schaden * werkstatt_faktor(st) * (1.0 + Werte.SKILL.gute_schule * stufe("gute_schule"))

func turm_plaetze(stock := -1) -> int:
	var n := 0
	for ab: int in Werte.TURM_PLAETZE:
		if ab <= (stock if stock > 0 else int(d.stock)):
			n = Werte.TURM_PLAETZE[ab]
	return n

func mauer_max(stock := -1) -> float:
	return Werte.MAUERKRAFT * pow(Werte.WACHSTUM_SCHADEN, (stock if stock > 0 else int(d.stock)) - 1)

# --- Preise und Käufe. Kennungen: schmiede, werkstatt, stockwerk, waffe:ID, turm:ID, skill:ID ---

func _rabatt() -> float:
	return 1.0 - Werte.SKILL.sparfuchs * stufe("sparfuchs")

func preis(id: String) -> float:
	match id.get_slice(":", 0):
		"schmiede": return roundf(Werte.SCHMIEDE_PREIS * pow(Werte.SCHMIEDE_TEURER, d.schmiede))
		"werkstatt": return roundf(Werte.WERKSTATT_PREIS * pow(Werte.WERKSTATT_TEURER, d.werkstatt) * _rabatt())
		"stockwerk": return Werte.STOCKWERK_PREIS.get(int(d.stock) + 1, INF)
		"waffe": return Werte.WAFFEN[id.get_slice(":", 1)].preis
		"turm": return roundf(Werte.TUERME[id.get_slice(":", 1)].preis * _rabatt())
	return 0.0

## Leer, wenn der Kauf jetzt geht, sonst der Grund. Fehlendes Geld kommt zuletzt.
func sperre(id: String) -> String:
	var was := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"skill": return skill_sperre(was)
		"schmiede": pass
		"werkstatt":
			if d.tuerme.is_empty():
				return "Erst einen Turm bauen."
		"stockwerk":
			if d.abschnitt_fertig:
				return "Hier geht es bald weiter."
			if not anfuehrer_besiegt(int(d.stock)):
				return "Erst den Anführer besiegen."
		"waffe":
			if not Werte.WAFFEN.has(was):
				return "Kommt später."
			if was in d.waffen:
				return "Gehört euch schon."
			if int(d.stock) < Werte.WAFFEN[was].ab_stock:
				return "Ab Stockwerk %d." % Werte.WAFFEN[was].ab_stock
		"turm":
			if not Werte.TUERME.has(was):
				return "Kommt später."
			if int(d.stock) < Werte.TUERME[was].ab_stock:
				return "Ab Stockwerk %d." % Werte.TUERME[was].ab_stock
			if d.tuerme.size() >= turm_plaetze():
				return "Alle Turmplätze sind besetzt."
		_: return "Unbekannt."
	if d.muenzen + 0.001 < preis(id):
		return "Zu wenig Münzen."
	return ""

## Führt den Kauf aus. Gibt den Grund zurück, wenn er nicht geht.
func kaufen(id: String) -> String:
	var grund := sperre(id)
	if grund != "":
		return grund
	var was := id.get_slice(":", 1)
	d.muenzen = maxf(0.0, d.muenzen - preis(id)) # sperre() übersieht einen winzigen Rechenrest
	d.statistik.kaeufe += 1
	match id.get_slice(":", 0):
		"skill": d.skills[was] = stufe(was) + 1
		"schmiede": d.schmiede += 1
		"werkstatt": d.werkstatt += 1
		"waffe": d.waffen.append(was)
		"turm": d.tuerme.append({"art": was, "platz": d.tuerme.size()})
		"stockwerk":
			if int(d.stock) >= Werte.LETZTES_STOCKWERK:
				d.abschnitt_fertig = true
			else:
				d.stock += 1
				d.kampf_stock = d.stock
				d.welle = 0
				d.folge = 0
	return ""

func neu_verteilen() -> bool:
	if not darf_neu_verteilen():
		return false
	d.skills = {}
	d.neu_verteilt = d.stock
	return true

# --- Fortschritt ---

func anfuehrer_besiegt(stock: int) -> bool:
	for s: Variant in d.anfuehrer: # aus einer Speicherdatei kommen Kommazahlen
		if int(s) == stock:
			return true
	return false

func wellen_zahl(stock := -1) -> int:
	return Werte.WELLEN[stock if stock > 0 else int(d.kampf_stock)].size()

func ist_anfuehrerwelle() -> bool:
	return int(d.welle) == wellen_zahl() - 1

func welle_gehalten() -> void:
	d.folge = 0
	d.stimmung = minf(1.0, d.stimmung + Werte.STIMMUNG_ERHOLUNG)
	d.statistik.wellen += 1
	var letzte := wellen_zahl() - 1
	if int(d.kampf_stock) < int(d.stock):
		# Nach einem Rückschlag unten: die leichteren Wellen genügen, dann geht es oben weiter
		if int(d.welle) >= letzte - 1:
			d.kampf_stock += 1
			d.welle = 0
		else:
			d.welle += 1
	elif anfuehrer_besiegt(int(d.stock)):
		d.welle = letzte - 1 if int(d.welle) == letzte else letzte
	else:
		d.welle = mini(int(d.welle) + 1, letzte)

func welle_verloren() -> void:
	d.folge += 1
	d.stimmung = maxf(Werte.STIMMUNG_MINIMUM, d.stimmung - Werte.STIMMUNG_VERLUST)
	d.statistik.durchbrueche += 1
	if int(d.welle) > 0:
		d.welle -= 1
	elif int(d.kampf_stock) > 1:
		d.kampf_stock -= 1
		d.welle = wellen_zahl() - 2

## Das nächste nahe Ziel, ein Satz für die Anzeige: [Text, erreicht, nötig]
func ziel() -> Array:
	if d.abschnitt_fertig:
		return ["Haltet die Mauer, der Himmel wartet", 0.0, 0.0]
	if punkte_frei() > 0 and _skill_kaufbar():
		return ["%d Skillpunkte warten am Stand" % punkte_frei() if punkte_frei() > 1 else "1 Skillpunkt wartet am Stand", 0.0, 0.0]
	if anfuehrer_besiegt(int(d.stock)):
		return ["Stockwerk %d bauen" % (int(d.stock) + 1), float(d.muenzen), preis("stockwerk")]
	for w: String in Werte.WAFFEN:
		if not w in d.waffen and Werte.WAFFEN[w].ab_stock <= int(d.stock):
			return ["%s kaufen" % Werte.WAFFEN[w].name, float(d.muenzen), preis("waffe:" + w)]
	if d.tuerme.size() < turm_plaetze():
		return ["Schützenturm bauen", float(d.muenzen), preis("turm:schuetzenturm")]
	if ist_anfuehrerwelle():
		return ["Besiegt den Anführer", 0.0, 0.0]
	return ["Schmiede Stufe %d" % (int(d.schmiede) + 1), float(d.muenzen), preis("schmiede")]

func _skill_kaufbar() -> bool:
	for id: String in Skilltree.skills():
		if Skilltree.skills()[id].aktiv and skill_sperre(id) == "":
			return true
	return false
