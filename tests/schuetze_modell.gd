extends RefCounted
## Rechenmodell eines Spielers für die Balancing-Prüfung: schießt mit echten Waffenregeln auf den nächsten Brocken,
## trifft mit einer festen Wahrscheinlichkeit und kauft nach einer einfachen Vorliebe ein.

const Werte := preload("res://src/daten/werte.gd")
const Waffe := preload("res://src/logik/waffe.gd")
const Skilltree := preload("res://src/daten/skilltree.gd")

var nr := 1
var trefferquote := 0.7
var schwachquote := 0.2 ## Anteil der Treffer, die die Schwachstelle erwischen
var skills: Array = []
var waffen := {}
var unterwegs := []
var reagieren := 0.0
var _ziel := -1

func _init(n: int, quote: float, schwach: float, s: Array) -> void:
	nr = n; trefferquote = quote; schwachquote = schwach; skills = s

func schritt(p: RefCounted, delta: float) -> void:
	for u: Array in unterwegs.duplicate():
		u[0] -= delta
		if u[0] <= 0.0:
			unterwegs.erase(u)
			p.treffer(nr, u[1], u[2], u[3], u[4], u[5], u[6], u[7])
	if p.phase != "welle" or p.brocken.is_empty():
		return
	# Werfer und nahe Brocken zuerst
	var ziel: RefCounted = null
	for b: RefCounted in p.brocken:
		if ziel == null or _dringend(b) > _dringend(ziel):
			ziel = b
	if ziel.id != _ziel:
		_ziel = ziel.id
		reagieren = 0.35
	reagieren -= delta
	var weit := Vector3(0, 1.7, 1).distance_to(ziel.ort)
	var art := "pistole" if "pistole" in p.team.d.waffen and weit < 48.0 else "jagdbogen"
	if not waffen.has(art):
		waffen[art] = Waffe.new(art, p.team)
	var w: RefCounted = waffen[art]
	var abzug: bool = reagieren <= 0.0 and not (art == "jagdbogen" and w.ladung >= 1.0)
	for s: Dictionary in w.schritt(delta, abzug, p.team):
		p.geschossen(nr)
		# ruhige Hand und gerade Pfeile treffen öfter
		var q: float = 1.0 - (1.0 - trefferquote) * (0.6 + 0.4 * p.team.ruhe()) * (0.7 if art == "jagdbogen" and p.team.hat("zittern_verboten") else 1.0)
		if p.zufall.randf() > q:
			continue
		var schwach: bool = p.zufall.randf() < schwachquote
		var flug: Array = Waffe.flug(art, s.ladung, p.team)
		unterwegs.append([weit / flug[0], ziel.id, art, s.ladung, schwach, Werte.BROCKEN[ziel.art].has("front") and not schwach, weit, ziel.mitte()])

func _dringend(b: RefCounted) -> float:
	return b.z + (200.0 if b.art == "werfer" else 0.0)

## Kauft, was gerade sinnvoll ist. Gibt die Kennung zurück oder "".
func einkaufen(p: RefCounted) -> String:
	var t: RefCounted = p.team
	for id: String in skills:
		if Skilltree.skill(id).aktiv and t.sperre("skill:" + id) == "":
			return "skill:" + id
	var wunsch: Array
	if t.d.stock >= 2 and not "pistole" in t.d.waffen:
		wunsch = ["waffe:pistole"]
	elif t.d.stock >= 2 and t.d.tuerme.is_empty():
		wunsch = ["turm:schuetzenturm"]
	elif t.anfuehrer_besiegt(t.d.stock):
		wunsch = ["stockwerk"]
	else:
		wunsch = ["schmiede", "werkstatt"]
		wunsch.sort_custom(func(a: String, b: String) -> bool: return t.preis(a) < t.preis(b))
	for w: String in wunsch:
		if t.sperre(w) == "":
			return w
	return ""
