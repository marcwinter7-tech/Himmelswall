extends RefCounted
## Erklärt einen Skill mit echten Zahlen: was gilt jetzt, was gilt nach dem Kauf. Rechnet mit denselben Regeln wie das Spiel.

const Werte := preload("res://src/daten/werte.gd")
const Skilltree := preload("res://src/daten/skilltree.gd")
const Team := preload("res://src/logik/team.gd")
const Zahlen := preload("res://src/logik/zahlen.gd")

const KNALL := "Wirkt jetzt schon auf den Splitterknall: Besiegt ihr einen Brocken an der Schwachstelle, zerspringt sein Himmelssplitter und trifft alles daneben."

## Ausführlicher als der eine Satz aus den Daten, wo es nötig ist
const DAZU := {
	"zwei_finger": "Jeder ist etwas schwächer, zusammen sind sie stärker.",
	"splitterpfeil": "Die Stücke treffen Brocken in der Nähe. Alles, was Explosionen verbessert, hilft auch hier.",
	"dicke_luft": KNALL, "brandsatz": KNALL, "wucht": KNALL + " Schwere Brocken weichen weniger, Anführer gar nicht.",
	"volles_magazin": "Zählt für alle Waffen mit Magazin. Der Bogen hat keins, die Pistole schon.",
	"ruhige_hand": "Pfeile und Kugeln streuen weniger, der gespannte Bogen wackelt weniger.",
	"flinke_maurer": "",
	"sparfuchs": "Die Werkstatt auch.",
}

static func beschreibung(s: Dictionary) -> String:
	return "%s. %s" % [s.text, DAZU.get(s.id, "")]

## [[Name, vorher, nachher], ...]. Ist der Skill voll, steht nur der jetzige Wert da.
static func zeilen(id: String, team: RefCounted) -> Array:
	var s := Skilltree.skill(id)
	var voll: bool = team.stufe(id) >= s.stufen
	var nach := Team.new()
	nach.d = team.d.duplicate(true)
	nach.d.skills[id] = mini(team.stufe(id) + 1, s.stufen)
	var a := _werte(id, team)
	var b := _werte(id, nach)
	var z := []
	for i in a.size():
		if voll:
			z.append([a[i][0], "", a[i][1]])
		elif a[i][1] != b[i][1]:
			z.append([a[i][0], a[i][1], b[i][1]])
	return z

static func _werte(id: String, t: RefCounted) -> Array:
	var an: bool = t.hat(id)
	var w := Werte.SKILL
	match id:
		"schnelle_finger": return [["Bogen spannen", "%s s" % _zwei(Werte.WAFFEN.jagdbogen.spannen / t.eile())], ["Pistole, Schüsse je Sekunde", _zwei(1.0 / t.takt("pistole"))]]
		"ruhige_hand": return [["Streuung und Wackeln", Zahlen.prozent(t.ruhe())]]
		"volles_magazin", "groessere_trommel": return [["Magazin der Pistole", "%d Schuss" % t.magazin("pistole")]]
		"dicke_luft": return [["Splitterknall, Umkreis", "%s m" % Zahlen.fein(t.explosion_radius(Werte.SPLITTERKNALL.radius))], ["Splitterpfeil, Umkreis", "%s m" % Zahlen.fein(t.explosion_radius(w.splitterpfeil.radius))]]
		"brandsatz": return [["Feuer, Schaden je Sekunde", Zahlen.fein(w.brandsatz.schaden * t.schmiede_faktor()) if an else "0"], ["Brennt", "%d s" % w.brandsatz.dauer if an else "0 s"]]
		"wucht": return [["Rückstoß", "%s m" % Zahlen.fein(w.wucht.meter) if an else "0 m"]]
		"gute_schule": return [["Schaden Schützenturm", Zahlen.fein(t.turm_schaden("schuetzenturm"))]]
		"flinke_maurer": return [["Heilung je Sekunde", Zahlen.fein(w.flinke_maurer * t.mauer_max()) if an else "0"]]
		"sparfuchs": return [["Schützenturm", _muenzen(t.preis("turm:schuetzenturm"))], ["Werkstatt", _muenzen(t.preis("werkstatt"))]]
		"zwei_finger": return [["Pfeile je Schuss", "2" if an else "1"], ["Schaden je Pfeil", Zahlen.fein(t.schaden("jagdbogen") * (w.zwei_finger.anteil if an else 1.0))]]
		"zittern_verboten": return [["Voll gespannt, Tempo", "%d m/s" % roundi(Werte.WAFFEN.jagdbogen.tempo_max * (w.zittern_verboten.tempo if an else 1.0))], ["Fällt im Flug ab", "nein" if an else "ja"]]
		"splitterpfeil": return [["Splitter treffen", "bis zu %d" % w.splitterpfeil.ziele if an else "0"], ["Schaden je Splitter", Zahlen.fein(t.schaden("jagdbogen") * w.splitterpfeil.anteil) if an else "0"]]
		"beidhaendig": return [["Schüsse je Sekunde", _zwei(1.0 / t.takt("pistole"))]]
		"querschlaeger": return [["Schaden am zweiten Ziel", Zahlen.prozent(w.querschlaeger.anteil) if an else "0 %"], ["Sucht im Umkreis von", "%d m" % w.querschlaeger.radius if an else "0 m"]]
		"adleraugen": return [["Trefferquote", Zahlen.prozent(1.0 if an else Werte.TUERME.schuetzenturm.treffer)]]
		"pfeilhagel": return [["Jeder %d. Schuss" % w.pfeilhagel.jeder, "%d Pfeile" % w.pfeilhagel.pfeile if an else "1 Pfeil"]]
	return []

static func _zwei(w: float) -> String:
	return ("%.2f" % w).replace(".", ",")

static func _muenzen(w: float) -> String:
	return "%s Münzen" % Zahlen.kurz(w)
