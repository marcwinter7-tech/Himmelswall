extends SceneTree
## Balancing-Prüfung mit den echten Spielregeln: wie lange dauern Stockwerk 1 bis 3, wann kommt der nächste Kauf?
## Aufruf: godot --headless --path . -s tests/balancing.gd [-- --laeufe=20 --ruhe=17]
## --ruhe: nach so vielen Sekunden Ruhe wird geläutet. 17 und der Vorlauf ergeben die 20 Sekunden, mit denen der Spielplan rechnet.
## Schätzung: Der Schütze ist ein Rechenmodell, kein Mensch.

const Partie := preload("res://src/logik/partie.gd")
const Modell := preload("res://tests/schuetze_modell.gd")

const SKILLWEGE := {
	"gemischt": ["schnelle_finger", "zwei_finger", "adleraugen", "groessere_trommel", "gute_schule", "schnelle_finger", "beidhaendig"],
	"bogen": ["zwei_finger", "zittern_verboten", "splitterpfeil", "schnelle_finger", "schnelle_finger", "schnelle_finger"],
	"pistole": ["schnelle_finger", "schnelle_finger", "schnelle_finger", "groessere_trommel", "beidhaendig", "querschlaeger"],
	"zerstoerer": ["dicke_luft", "brandsatz", "wucht", "zwei_finger", "zittern_verboten", "splitterpfeil"],
	"baumeister": ["gute_schule", "flinke_maurer", "sparfuchs", "gute_schule", "gute_schule", "adleraugen", "pfeilhagel"],
	"keine": [],
}

const RUHE_ERSTE := 6.0 ## vor der allerersten Welle gibt es noch nichts zu kaufen
var ruhe := 17.0

func lauf(saat: int, spieler: int, quote: float, schwach: float, skills: Array) -> Dictionary:
	var p := Partie.new()
	p.zufall.seed = saat
	var schuetzen := []
	for i in spieler:
		p.beitreten(i + 1, "S%d" % (i + 1))
		schuetzen.append(Modell.new(i + 1, quote, schwach, skills))
	var erg := {"stock": {1: 0.0}, "kaeufe": [], "durch": 0, "pause": 0.0, "min_mauer": {}}
	var ablauf := {"fertig": false}
	p.ereignis.connect(func(name: String, w: Array) -> void:
		match name:
			"hochbau": erg.stock[w[0]] = p.zeit
			"gekauft": erg.kaeufe.append([p.zeit, w[1]])
			"durchbruch": erg.durch += 1
			"gehalten":
				var a: int = p.team.d.kampf_stock
				erg.min_mauer[a] = minf(erg.min_mauer.get(a, 1.0), 1.0 - minf(1.0, p.kratzer / p.team.mauer_max()))
			"abschnitt_fertig": ablauf.fertig = true
	)
	var denken := 6.0
	var ruhig := 0.0
	while not ablauf.fertig and p.zeit < 3600.0:
		p.schritt(0.05)
		for s: RefCounted in schuetzen:
			s.schritt(p, 0.05)
		denken -= 0.05
		if p.phase == "pause" and denken <= 0.0:
			var k: String = schuetzen[0].einkaufen(p)
			denken = 2.0 # so lange braucht ein Mensch für einen Klick
			if k != "":
				p.kaufen(1, k)
				for i in range(2, spieler + 1):
					p.stimme(i, true)
		ruhig = ruhig + 0.05 if p.phase == "pause" else 0.0
		var soll := minf(ruhe, RUHE_ERSTE) if p.team.d.statistik.wellen + p.team.d.statistik.durchbrueche == 0 else ruhe
		if p.phase == "pause" and ruhig >= soll - 0.001:
			p.glocke(randi() % spieler + 1) # wer läutet, ist egal
	erg.ende = p.zeit
	erg.team = p.team
	return erg

func _init() -> void:
	var laeufe := 12
	var nur := -1 # --fall=N rechnet nur eine Zeile, so lassen sich mehrere Aufrufe gleichzeitig starten
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fall="):
			nur = int(a.get_slice("=", 1))
		if a.begins_with("--laeufe="):
			laeufe = int(a.get_slice("=", 1))
		if a.begins_with("--ruhe="):
			ruhe = float(a.get_slice("=", 1))
	var faelle := [[1, .3, .1, "gemischt"], [1, .5, .15, "gemischt"], [1, .7, .2, "gemischt"], [1, .85, .4, "gemischt"], [2, .6, .2, "gemischt"], [3, .6, .2, "gemischt"], [4, .6, .2, "gemischt"],
			[1, .6, .2, "keine"], [1, .6, .2, "bogen"], [1, .6, .2, "pistole"], [1, .6, .2, "zerstoerer"], [1, .6, .2, "baumeister"]]
	for fnr in faelle.size():
		if nur >= 0 and fnr != nur:
			continue
		var fall: Array = faelle[fnr]
		var s2 := 0.0; var s3 := 0.0; var e := 0.0; var d := 0.0; var k1 := 0.0; var kp := 0.0; var kz := 0.0
		var m := {1: 0.0, 2: 0.0, 3: 0.0}
		for i in laeufe:
			var r := lauf(i + 1, fall[0], fall[1], fall[2], SKILLWEGE[fall[3]])
			s2 += r.stock.get(2, 3600.0); s3 += r.stock.get(3, 3600.0); e += r.ende; d += r.durch; k1 += r.kaeufe[0][0]; kz += r.kaeufe.size()
			var vor := 0.0; var laengste := 0.0
			for k: Array in r.kaeufe:
				laengste = maxf(laengste, k[0] - vor); vor = k[0]
			kp += laengste
			for s: int in m:
				m[s] += r.min_mauer.get(s, 0.0)
		var n := float(laeufe)
		print("%4d   %5.0f %%  %-11s %5.1f  %5.1f  %5.1f   %5.1f   %5.1f   %5.1f        %5.1f    %3.0f/%3.0f/%3.0f %%" % [fall[0], fall[1] * 100, fall[3], s2 / n / 60, s3 / n / 60, e / n / 60, d / n, k1 / n / 60, kp / n / 60, kz / n, m[1] / n * 100, m[2] / n * 100, m[3] / n * 100])
	quit()
