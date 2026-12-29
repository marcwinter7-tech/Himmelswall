extends RefCounted
## Wo was steht. y = 0 ist der Laufweg oben auf der Mauer, -z ist das Schlachtfeld, +z das Dorf, x läuft an der Mauer entlang.
## Die Mauerkrone bleibt immer hier, beim Hochbauen sinkt die Welt darunter ab.

const LAUF_X := 24.0 ## so weit kommt man nach links und rechts, dahinter steht eine Absperrung
const LAUF_Z_VORN := 1.15 ## die Brüstung selbst steht zwischen z = 0 und z = 0.8
const LAUF_Z_HINTEN := 11.0 ## dahinter Geländer bis z = 12
const BRUESTUNG := 0.75 ## Höhe der Brüstung in den Lücken
const ZINNE := 1.95 ## Höhe der Zinnen
const ZINNEN_ABSTAND := 3.2 ## Mitte zu Mitte, eine Lücke liegt bei x = 0
const ZINNE_BREITE := 1.2

const STAND := Vector3(0.0, 0.0, 8.7) ## Kiosk, 4,6 breit, 2,4 tief, offen nach -z
const STAND_WEITE := 4.2 ## so nah muss man zum Benutzen sein
const GLOCKE := Vector3(7.2, 0.0, 9.4)
const GLOCKE_WEITE := 3.0
const TUERME := [Vector3(-10.0, 0.0, 3.4), Vector3(10.0, 0.0, 3.4)]
const TURM_HOEHE := 5.6 ## hier stehen die Helfer und schießen
const AUGEN := 1.7

## Wogegen man läuft: Kasten [Mitte x, Mitte z, halbe Breite x, halbe Breite z]
const HINDERNISSE := {
	"stand": [0.0, 8.7, 2.5, 1.35],
	"glocke": [7.2, 9.4, 0.9, 0.6],
	"turm0": [-10.0, 3.4, 1.5, 1.5],
	"turm1": [10.0, 3.4, 1.5, 1.5],
}

static func startplatz(i: int) -> Vector3:
	return Vector3([-1.6, 1.6, -4.8, 4.8][i % 4], 0.0, 2.6)
