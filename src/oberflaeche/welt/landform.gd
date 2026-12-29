extends RefCounted
## Form des Landes in Metern über dem Mauerfuß: Schlachtfeld (z < 0) und Dorftal (z > 12), dazu Wege und Bach.
## Im Kampfbereich (|x| < 44, z > -160) gilt genau Gelaende.huegel, damit Brocken auf dem Boden stehen.

const Gelaende := preload("res://src/logik/gelaende.gd")

const MARKT := Vector2(2.0, 62.0)
const MARKT_RADIUS := 13.5
const MUEHLE := Vector2(-50.0, 126.0)
const KIRCHE := Vector2(-25.0, 68.0)
const BRUECKE_X := 8.0

## Wege im Dorf: Punkte und halbe Breite
const WEGE := [
	[[Vector2(-64, 20), Vector2(-30, 21), Vector2(0, 19), Vector2(34, 21), Vector2(64, 20)], 2.8],
	[[Vector2(0, 19), Vector2(3, 34), Vector2(0, 48), Vector2(2, 62), Vector2(5, 78), Vector2(9, 92), Vector2(8, 104), Vector2(8, 118), Vector2(12, 134), Vector2(26, 152), Vector2(30, 190)], 2.6],
	[[Vector2(-52, 20), Vector2(-47, 42), Vector2(-33, 50), Vector2(-12, 60), Vector2(2, 62)], 2.2],
	[[Vector2(-47, 42), Vector2(-56, 62), Vector2(-50, 86), Vector2(-24, 92), Vector2(9, 90)], 2.0],
	[[Vector2(52, 20), Vector2(47, 40), Vector2(30, 54), Vector2(12, 62), Vector2(2, 62)], 2.2],
	[[Vector2(47, 40), Vector2(56, 60), Vector2(50, 84), Vector2(28, 92), Vector2(9, 90)], 2.0],
	[[Vector2(8, 118), Vector2(-20, 122), Vector2(-50, 120)], 1.7],
]

static func bach_z(x: float) -> float:
	return 104.0 + 5.0 * sin(x * 0.045 + 0.3) + 2.0 * sin(x * 0.11)

static func hoehe(x: float, z: float) -> float:
	# Talwände links und rechts, dort endet auch die Mauer
	var s := absf(x) + 5.0 * sin(z * 0.047 + signf(x)) + 2.5 * sin(z * 0.13 + x * 0.02)
	var wand := pow(smoothstep(52.0, 96.0, s), 1.5) * 13.0 + smoothstep(80.0, 114.0, s) * 44.0 + smoothstep(110.0, 160.0, s) * 16.0
	if z < 6.0:
		var h := Gelaende.huegel(x, z)
		if absf(x) > 44.0:
			h += wand
		if z < -160.0:
			var fern := smoothstep(-160.0, -330.0, z)
			h += fern * (6.0 + 22.0 * smoothstep(5.0, 90.0, absf(x)) + 7.0 * sin(x * 0.041 + 1.0) * sin(z * 0.035))
		return h
	var h := wand
	h += smoothstep(150.0, 330.0, z) * (30.0 + 9.0 * sin(x * 0.037 + 0.5) + 5.0 * sin(z * 0.05 + x * 0.02))
	h += smoothstep(26.0, 6.0, Vector2(x, z).distance_to(MUEHLE)) * 6.0
	h += (sin(x * 0.09 + 1.0) * sin(z * 0.08) * 0.35) * smoothstep(110.0, 130.0, z)
	var b := absf(z - bach_z(x))
	return h - smoothstep(6.0, 2.2, b) * 1.9 * smoothstep(130.0, 100.0, absf(x))

static func zur_strecke(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0))

## Abstand zum Rand des nächsten Dorfweges, unter 0 = auf dem Weg
static func dorfweg(p: Vector2) -> float:
	var d := 99.0
	for w: Array in WEGE:
		var q: Array = w[0]
		for i in q.size() - 1:
			d = minf(d, zur_strecke(p, q[i], q[i + 1]) - w[1])
	return d

## Trampelpfad auf dem Schlachtfeld: ein breiter Hauptweg und zwei Nebenwege, vor der Mauer zertrampelt
static func feldweg(x: float, z: float) -> float:
	var t := -z
	var m := sin(t * 0.043) * 4.5 + sin(t * 0.1 + 1.0) * 1.2
	var d := absf(x - m) - lerpf(5.0, 3.0, smoothstep(20.0, 150.0, t))
	for s: float in [-1.0, 1.0]:
		var n := m + s * (3.0 + 20.0 * smoothstep(50.0, 125.0, t)) + sin(t * 0.07 + s) * 2.0 * smoothstep(50.0, 90.0, t)
		d = minf(d, absf(x - n) - 1.7)
	return minf(d, maxf(t - 7.5, (absf(x) - 21.0) * 0.6))

## 1 = dichter Wald, 0 = freies Feld
static func wald(x: float, z: float) -> float:
	var a := absf(x)
	if z < 6.0:
		var rand := 38.0 + 5.0 * sin(z * 0.06 + signf(x) * 1.7) + 3.0 * sin(z * 0.17)
		var seite := smoothstep(rand, rand + 4.0, a)
		var hinten := smoothstep(-162.0, -172.0, z) * (1.0 - smoothstep(14.0, 5.0, a) * smoothstep(-215.0, -200.0, z))
		return maxf(seite, hinten)
	var r := 70.0 + 5.0 * sin(z * 0.07 + signf(x))
	return maxf(smoothstep(r, r + 5.0, a), smoothstep(196.0, 210.0, z + 8.0 * sin(x * 0.06)))
