extends RefCounted
## Bewegungen für die kleinen Bauteile des Hochbaus (Gesimse, Blöcke, Banner, Rückwand ...). Alles reine Funktionen der Zeit.

## Platz in der Welle, 0 (zuerst) bis 1 (zuletzt): von der Mitte nach außen oder von einer Seite zur anderen, passend zum
## Muster der Steine. innen und aussen sind der kleinste und größte Abstand zur Mitte, den die Teile haben.
static func rang(plan: Dictionary, x: float, innen: float, aussen: float) -> float:
	match String(plan.muster):
		"links": return clampf((x + aussen) / (2.0 * aussen), 0.0, 1.0)
		"rechts": return clampf((aussen - x) / (2.0 * aussen), 0.0, 1.0)
	return clampf((absf(x) - innen) / maxf(aussen - innen, 0.01), 0.0, 1.0)

## 0 bis 1, schießt einmal gut ein Zehntel über das Ziel hinaus und kommt genau auf 1 zur Ruhe
static func feder(u: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 1.0
	return 1.0 - exp(-6.5 * u) * cos(9.0 * u) * (1.0 - u * u)

## Aufprallen nach einem Schlag bei tau = 0: immer kleinere Hüpfer von 1 an, takt = Dauer eines Hüpfers. Nach dauer ganz still.
static func huepfer(tau: float, takt: float, dauer: float) -> float:
	if tau <= 0.0 or tau >= dauer:
		return 0.0
	return absf(sin(tau * PI / takt)) * exp(-tau * 4.0 / dauer) * (1.0 - tau / dauer)

## Schwingen nach einem Stoß bei tau = 0: -1 bis 1, klingt ab, nach dauer ganz still
static func schwingen(tau: float, takt: float, dauer: float) -> float:
	if tau <= 0.0 or tau >= dauer:
		return 0.0
	return sin(tau * TAU / takt) * exp(-tau * 3.5 / dauer) * (1.0 - tau / dauer)

## Schnelles, unregelmäßiges Zittern, -1 bis 1. nr gibt jedem Ding seinen eigenen Lauf.
static func zittern(t: float, nr: float) -> float:
	return sin(t * 47.0 + nr * 2.3) * 0.6 + sin(t * 71.0 + nr * 5.1) * 0.4

## Wie stark die Erde im Auftakt grollt, 0 bis 1: schwillt an, bis die Krone abhebt
static func grollen(plan: Dictionary, t: float) -> float:
	var ruck: float = plan.marken.ruck
	return smoothstep(0.1, ruck - 0.1, t) if t < ruck else 0.0
