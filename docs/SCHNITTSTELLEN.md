# Schnittstellen

Wer was baut und wie die Teile miteinander reden. Regeln (src/logik) kennen kein Bild. Bild, Klang und Menüs lesen nur aus `Sitzung` und bitten nur dort um etwas.

## Koordinaten und Maße
- 1 Einheit = 1 Meter. y = 0 ist der Laufweg oben auf der Mauer, -z das Schlachtfeld, +z das Dorf, x entlang der Mauer. Feste Orte: `src/daten/orte.gd`.
- Mauer: 12 m tief (z 0 bis 12). Der Boden liegt bei `-sitzung.hoehe()` (17, 23, 29 m), draußen plus `Gelaende.huegel(x, z)`. Beim Hochbauen sinkt die Welt unter der Krone ab, die Krone bleibt.
- Menschen sind 1,75 m groß, Moosläufer rund 2,5 m, Anführer 7 bis 13 m.

## Sitzung (src/netz/sitzung.gd)
Anfangen: `starten(stand, name, farbe)`, `gastgeben(...) -> bool` (false: Port belegt), `beitreten(adresse, name, farbe)`, `aufgeben()` (vor dem letzten Speichern: eine laufende Welle gilt als Durchbruch), `beenden()`, `adressen()`. Signale dazu: `verbunden`, `getrennt(grund)`, `spieler_kommt(nr)`, `spieler_geht(nr)`, `meldung(text)`.
Lesen: `ich, gastgeber, allein, angehalten, team (Team), phase ("pause" Ruhe ohne Zeitlimit, "vorlauf" geläutet und rest zählt von 3 auf 0, "welle", "durchbruch", "bau"), rest, laeuter (Nummer des Läutenden, 0 = niemand), mauer, abstimmung, brocken {id: Brocken}, spieler {nr: {...}}, hoehe()`.
Bitten: `kaufen(id), neu_verteilen(), glocke(), stimme(ja), aufhelfen(nr), geschossen(...), treffer(...), lage(...), hinweis_gesehen(id)`.
Kauf-Kennungen: `schmiede, werkstatt, stockwerk, waffe:pistole, turm:schuetzenturm, skill:ID`. Preis und Sperrgrund: `team.preis(id)`, `team.sperre(id)`.
Signale: `team_geaendert`, `schuss(nr, waffe, ort, tempo, fall, ladung)` von anderen Spielern, `ereignis(name, werte)`:

| Name | Werte |
|---|---|
| pause | – (Ruhe beginnt, Mauer repariert, Feld leer) |
| glocke | nr (3 s Vorlauf beginnen, genau einmal je Welle) |
| welle | kampf_stock, welle (ab 0), Zahl der Brocken |
| erscheint | Brocken.als_liste() |
| schaden | brocken_id, menge, wie ("treffer","schwach","front","explosion","turm"), ort, spieler_nr |
| besiegt | brocken_id, münzen, wie, spieler_nr |
| brennt / panzer_bricht | brocken_id |
| explosion | ort, radius |
| querschlaeger | von, nach |
| wurf | brocken_id, von, ziel (fliegt Werte.WURF_FLUG Sekunden) |
| einschlag | ort |
| getroffen | nr, wievielter Treffer |
| benommen | nr, sekunden |
| aufgeholfen | helfer_nr, nr |
| turmschuss | platz, brocken_id, trifft, flugzeit, salve |
| gehalten | ohne Kratzer? |
| durchbruch | x des Lochs |
| skillpunkte | anzahl |
| gekauft | nr, id |
| geht_nicht | nr, grund |
| neu_verteilt | nr |
| abstimmung | {} oder {von, rest, ja: [nr]} |
| hochbau | neues Stockwerk; kommt nach `gekauft`. Die Phase `bau` dauert Werte.BAU_DAUER (13,4 s), der Film darin 13,333 s nach eigener Uhr |
| abschnitt_fertig | – (Stockwerk 4 bezahlt: Schlussbild) |

## Bausteine und ihre Aufrufe
| Datei | Aufruf |
|---|---|
| `src/oberflaeche/welt/welt.gd` (Node3D) | `einrichten(sitzung, einstellungen)`; sitzung darf null sein (Titelbild). `titel_kamera() -> Transform3D`, `schlussbild(kamera: Camera3D)` bewegt die Kamera rund 12 s und kehrt zurück (await), `stimmung_setzen(0.7..1)`, `turm_zeigen(platz, art)`, `hochbaubild(kamera)` zeigt den laufenden Bau (13,3 s, await), `hochbau_ueberspringen()` beendet ihn nur auf dem eigenen Bildschirm, `bau` ist die Regie (`laeuft`, `zeit`, `plan`), `durchbruchbild(kamera, x)` (6 s, await), Signal `beben(staerke, dauer)` |
| `src/oberflaeche/bauten/bauten.gd` (Node3D) | Stand, Glocke, Türme. `einrichten(sitzung, einstellungen, klang)`, `pfeil_ort(platz)` |
| `src/oberflaeche/figuren/spieler.gd` (Node3D) | eigener Spieler. `einrichten(sitzung, einstellungen, klang)`; `gesperrt: bool` (Menü offen); `eingabe` Dictionary, das ein Bot überschreibt: `{lauf: Vector2, blick: Vector2 (gier, nick in Radiant), abzug, zielen, springen, rennen: bool}`; `bot: bool`; `vorfuehrung: bool` (eine Filmkamera läuft); `waffe()`, `wackeln(staerke, dauer)`; Signale `treffer_gelandet(schwach)`, `benutzen_moeglich(was: String)`, `stand_oeffnen` |
| `src/oberflaeche/figuren/feder.gd` | Feder für alles in der Welt, rechnet mit Vector3: `stoss(weite, sofort)`, `schritt(delta, ziel, ruhig)`. Für die Oberfläche gibt es `anzeige/feder.gd` mit einer einzelnen Zahl |
| `src/oberflaeche/figuren/muendungsfeuer.gd` | Stern und Rauch an der Mündung, `blitze_an` folgt der Einstellung "blitze" |
| `src/oberflaeche/figuren/mitspieler.gd` (Node3D) | `einrichten(sitzung, nr)`, zeigt andere Spieler |
| `src/oberflaeche/kampf/kampfbild.gd` (Node3D) | zeigt Brocken, Geschosse, Effekte. `einrichten(sitzung, einstellungen, klang)`, `schuss_zeigen(waffe, ort, tempo, fall, ladung, eigenes, nummer)`, `schuss_endet(nummer, art, ort)`, Signal `beben` |
| `src/oberflaeche/kampf/brockenfigur.gd` (Node3D) | vom Kampfbild gerufen: `einrichten(b, frisch)`, `treffer(wie, von)` mit dem Standort des Schützen, `werfen()`, `platte_weg()`, `sterben(wie, von) -> bool`, `mitte()`. Signale: `stampft(ort, wucht)` Staub und Beben, `laut(was, staerke)` Klang, `erde(ort, staerke)`, `geplatzt`. Die Regeln streichen einen besiegten Brocken sofort, nur die Figur bleibt noch kurz stehen und meldet dann `geplatzt` |
| `src/oberflaeche/kampf/wucht.gd` | wie Treffer, Tod und Einschläge aussehen, je Material und Größe: `treffer, stirbt, platzt, bodenwelle, explosion, einschlag, platte_bricht, brennt, boden, knall, spaeter`. Die Stücke liefert `teilchen.gd` aus festen Vorräten, ihren Flug rechnet die Grafikkarte |
| `src/oberflaeche/kampf/bewegung/ART.gd` | Bewegung je Art, siehe `BROCKEN_BEWEGUNG.md`. Wer wirft, hat `abwurf() -> Vector3`, dort startet der Stein |
| `src/ausgang.gd` | `gehen(baum)`: einziger Weg, das Programm zu beenden |
| `src/oberflaeche/anzeige/anzeige.gd` (CanvasLayer) | `einrichten(sitzung, einstellungen, klang, spieler)` |
| `src/oberflaeche/anzeige/bewegung.gd` | `huepfen / quetschen / schuetteln / kippen / rutschen / auftauchen(control, ...)`: nur optisch, die Klickfläche bleibt. Achtet auf "wackeln", "blitze" und Grafikstufe (`folgen(einstellungen)`), `blitz()` erlaubt höchstens drei helle Blitze je Sekunde. Knöpfe aus `Bauteile.vertonen` federn von selbst, die Feder dazu steckt in `feder.gd` |
| `src/oberflaeche/anzeige/funken.gd` | `Funken.holen(control)`, dann `spruehen, fliegen, ring, schein, glanz, zerbrechen`. Höchstens 170 Teilchen |
| `src/oberflaeche/anzeige/muenzzahl.gd`, `siegesfeier.gd`, `menues/kaufmoment.gd` | Geldbeutel (Gruppe "geldbeutel", `muenze_da()`), Anführersieg (Zeitplan als Konstanten oben), neue Waffe oder neuer Turm |
| `src/oberflaeche/menues/titelbild.gd` (Control) | Signale `spielen(platz: int, mit_freunden: bool)`, `beitreten(adresse: String)`, `beenden`; `einrichten(einstellungen, klang, speicher)`; `melden(text)` |
| `src/oberflaeche/menues/standmenue.gd`, `pausenmenue.gd`, `schlusstafel.gd`, `einstellungsmenue.gd` | `einrichten(...)`, `oeffnen()`, `schliessen()`, Signal `geschlossen`; pausenmenue und schlusstafel zusätzlich `zum_titel` |
| `src/klang/klang.gd` (Node) | `einrichten(einstellungen)`, `spiele(name, ort = null, laut_db = 0.0, hoehe = 1.0)`, `musik(name)` ("titel","pause","welle","anfuehrer","schluss",""), `umgebung(stimmung)` (unter 0 blendet aus), `stille(name)` |
| dazu in `klang.gd` | `spiele` gibt die Dauer zurück, 0 heißt übersprungen. `brocken(was, b, ort = null, staerke = 1.0)` für alles, was ein Brocken tut: auftauchen, landet, schritt, holt_aus, wurf, hieb, treffer, schwach, front, taumeln, tot, ruf, schuetteln; Stimme und Material sucht der Klang selbst aus. Signal `brocken_laut(id, dauer)`: Dieser Brocken gibt gerade einen Laut von sich. `partie(sitzung)`: leise Laute zwischendurch. `hochbau().starten(plan, zeit: Callable)` und `abbrechen()`: Schläge nach der Uhr der Szene |
| `src/klang/klangregie.gd` (Node) | `einrichten(sitzung, klang)`: Musikwahl und Klänge der großen Ereignisse |
| `src/speichern/spielstand.gd` | `static laden(platz) -> Dictionary`, `speichern(platz, d) -> bool`, `uebersicht() -> Array` (3 Plätze: {leer, stock, spielzeit, datum}), `loeschen(platz)` |
| `src/speichern/einstellungen.gd` | `werte`, `setzen(name, wert)`, Signal `geaendert(name)` |
| `src/auf_der_mauer.gd` (Node3D) | `einrichten(sitzung, einstellungen, klang)` stellt eine laufende Partie auf, regelt Menüs und Maus, Signal `zum_titel` |
| `src/spiel.gd` | Titelbild, Sitzung starten oder beitreten, speichern, beenden |

## Klangnamen
vorlauf, glocke_ruhe, bogen_spannen, bogen_schuss, pistole_schuss, pistole_laden, pistole_leer, treffer_schwach, treffer_front, anfuehrer_ruf, anfuehrer_tot, explosion, panzer_bricht, muenze, kauf, geht_nicht, knopf, knopf_drueber, menue_auf, menue_zu, skill, skillpunkte, glocke, welle_start, gehalten, durchbruch, dorfglocke, wurf, einschlag, getroffen, benommen, aufhelfen, turm_schuss, stein_setzen, splitter_fall, schritt, sprung, landen, schluss, treffer_stein, treffer_schiefer, treffer_lehm, tot_stein, tot_schiefer, tot_lehm, laeufer_laut, panzerling_laut, werfer_laut, anfuehrer_laut, laeufer_schritt, panzerling_schritt, werfer_schritt, anfuehrer_schritt, werfer_ausholen, mauer_hieb, hieb_gross, auftauchen, platten_klappern

## Zu den Klängen
- Die Liste oben liest `tests/klang_test.gd`: nur Namen mit Komma dazwischen.
- Alles ab treffer_stein nie selbst abspielen, sondern `klang.brocken(...)` rufen.
- vorlauf kommt je Zählsekunde, glocke_ruhe alle 10 s in der Ruhe.

## Aussehen
- Comic: runde, schwere Formen, gebrochene Kanten, kräftige Farben, dunkle Umrisse (nur an Brocken, Figuren, Waffen, Stand, Glocke). Eckfarben statt Texturen, Schatten in Ecken werden beim Bau eingerechnet (`bau.py`).
- Modelle: Blender-Skripte in `werkzeuge/modelle/` mit dem Baukasten `bau.py`, Ausgabe `assets/modelle/NAME.glb`, geholt mit `Modelle.ding("name")`. Bauachsen wie in Godot.
- Farben: Stein #a39a8d #8f8a86 #6d6872, Holz #9a6a42 #6f4a30, Messing #d9a441, Dachrot #c4553a, Putz #efe0c0, Wiese #7fb648, Moos #6fae3a, Stoff Rot #c8433a und Creme #f3e6cf, Umriss #1a1221.
- Bedeutung: Schwachstellen glühen immer orange, Gefahr ist rot, Geld ist gold, der Riss am Himmel leuchtet violett bis türkis.
- Keine Zeichen, die an Runen oder echte Wappen erinnern.
- Höchstens rund 1.000 Zeichenaufrufe und 700.000 Dreiecke im Bild.
- Texte: Deutsch, kurz, freundlich, etwas frech, mit richtigen Umlauten.

## Hochbau
- `hochbau_plan.gd`: `Plan.plan(stock)` ist der Zeitplan als Daten. Marken in Sekunden: ruck 1,667 · aufbau 3,333 · details 7,5 · stille 9,375 · schluss 10,0 · licht 10,833 · titel 11,667 · ende 13,333. Bei jedem Stockwerk gleich, weil Musik und Klang darauf gebaut sind. Muster, Flug und Kamera wechseln, fester Zufall nur aus `stock`.
- `hochbau.gd`: Regie, eine reine Funktion der Uhr (`stellen(t)`). Signale `marke(name)`, `beben`, `fertig`. `abbrechen()` räumt mitten im Film auf.
- Begleiter in `hochbau.teile` dürfen `bau_setzen(plan, alt_hoch, grafik, blitze)`, `bau_stellen(t)` (t darf springen) und `bau_ende()` (Ruhezustand) haben.
- `welt._hochbauen` stellt die Welt zuerst auf das alte Stockwerk, denn das Team steht beim Ereignis schon auf dem neuen. Wer mitten im Bau dazukommt oder lädt, sieht sofort die fertige Mauer.
- Im Film sind Anzeige und Waffe aus, Menüs gehen nicht auf. Die Leertaste überspringt ab 0,8 s.
- Dauerhaft je Stockwerk: Schlussstein mit Zahl (`mauerwerk.schlussstein(stock, alt_hoch)`), größerer Riss (`riss.stock_zeigen`), höherer Efeu.
