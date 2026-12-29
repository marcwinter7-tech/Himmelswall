extends "res://tests/pruefung.gd"

const Zahlen := preload("res://src/logik/zahlen.gd")

func test_kurz() -> void:
	for x: Array in [[0.0, "0"], [0.4, "0"], [7.0, "7"], [950.0, "950"], [999.99, "999"], [1000.0, "1,00 Tsd."], [12400.0, "12,4 Tsd."], [123456.0, "123 Tsd."],
			[999999.0, "999 Tsd."], [1000000.0, "1,00 Mio."], [3810000.0, "3,81 Mio."], [5.67e9, "5,67 Mrd."], [1e12, "1,00 Bio."], [2.5e15, "2,50 Brd."], [1e18, "1,00e18"], [-1500.0, "-1,50 Tsd."]]:
		gleich(Zahlen.kurz(x[0]), x[1], "kurz(%s)" % x[0])

func test_nie_mehr_als_da_ist() -> void:
	gleich(Zahlen.kurz(1999.0), "1,99 Tsd.", "1999 wird abgerundet")
	gleich(Zahlen.kurz(99.99), "99", "99,99 wird abgerundet")
	gleich(Zahlen.kurz(14.0 - 1e-9), "14", "Rechenrest zählt nicht")

func test_wissenschaftlich() -> void:
	Zahlen.wissenschaftlich = true
	gleich(Zahlen.kurz(5.67e9), "5,67e9", "wissenschaftlich")
	gleich(Zahlen.kurz(950.0), "950", "kleine Zahlen bleiben")
	Zahlen.wissenschaftlich = false

func test_fein_prozent_zeit() -> void:
	gleich(Zahlen.fein(13.2), "13,2", "fein")
	gleich(Zahlen.fein(12.0), "12", "fein ohne ,0")
	gleich(Zahlen.fein(250.7), "250", "fein ab 100")
	gleich(Zahlen.prozent(0.85), "85 %", "Prozent")
	gleich(Zahlen.zeit(65.0), "1:05 Min.", "Minuten")
	gleich(Zahlen.zeit(3725.0), "1:02 Std.", "Stunden")
