extends RefCounted
## Der Schlussstein eines Stockwerks: der letzte, gewaltige Stein, der beim Hochbau einschlägt und danach für immer
## auf der Feldseite in der Mitte der Mauer sitzt. Ursprung unten in der Mitte, Rücken in der Mauer (+z), Schauseite nach -z.
## Er füllt das Loch im Verband: 6 m breit unten, 4,5 m hoch, ragt 0,8 m aus der Wand.

const Netzbau := preload("res://src/oberflaeche/welt/netzbau.gd")

static func bauen(_stock: int, eltern: Node3D) -> Node3D:
	var b := Netzbau.new()
	b.farbe = Color(0.78, 0.74, 0.66)
	b.kasten(Vector3(-2.8, 0.0, -0.8), Vector3(2.8, 4.5, 0.9), Vector2(-0.6, 0.0))
	b.farbe = Color(0.88, 0.70, 0.30) # Messing
	b.kasten(Vector3(-1.3, 1.2, -0.95), Vector3(1.3, 3.6, -0.78), Vector2(0.0, 0.0))
	return b.fertig(Netzbau.stoff("nahstoff"), eltern)
