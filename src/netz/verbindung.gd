extends RefCounted
## Die Leitung zwischen den Rechnern: öffnet oder ruft an, holt Pakete ab, verschickt sie. Weiß nichts vom Spiel.

const PORT := 24680
const SICHER := 0 ## Kanal für alles, was ankommen muss
const BROCKEN := 1 ## laufend, darf verloren gehen
const LAGE := 2 ## laufend, darf verloren gehen
const KANAELE := 3
const ABSICHT := 1 ## geht beim Auflegen mit, falls der Abschiedsgruß verloren geht
const PLAETZE := 12 ## mehr als vier, damit auch Abgewiesene noch eine Erklärung bekommen
const STILLE_KURZ := 8000 ## Millisekunden ohne Antwort. Großzügig, weil ein Rechner beim Laden kurz stehen bleiben darf
const STILLE_LANG := 20000

var _host: ENetConnection

## Der Port steht in den Aufrufwerten (--port=NR), sonst gilt der übliche
static func gewaehlter_port() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			return clampi(int(a.get_slice("=", 1)), 1024, 65535)
	return PORT

func oeffnen(port: int) -> bool:
	_host = ENetConnection.new()
	if _host.create_host_bound("*", port, PLAETZE, KANAELE) != OK:
		_host = null
		return false
	return true

func anrufen(ip: String, port: int) -> ENetPacketPeer:
	_host = ENetConnection.new()
	if _host.create_host(1, KANAELE) != OK:
		_host = null
		return null
	var p := _host.connect_to_host(ip, port, KANAELE)
	if p:
		p.set_timeout(32, STILLE_KURZ, STILLE_LANG)
	return p

## Alles, was seit dem letzten Mal ankam: [Ereignisart, Gegenstelle, Kanal, Daten]. Beim Auflegen steht statt des Kanals, ob es Absicht war.
func abholen() -> Array:
	var liste := []
	while _host and liste.size() < 2000:
		var e := _host.service(0)
		var art: int = e[0]
		if art == ENetConnection.EVENT_CONNECT:
			(e[1] as ENetPacketPeer).set_timeout(32, STILLE_KURZ, STILLE_LANG)
			liste.append([art, e[1], 0, PackedByteArray()])
		elif art == ENetConnection.EVENT_DISCONNECT:
			liste.append([art, e[1], e[2], PackedByteArray()])
		elif art == ENetConnection.EVENT_RECEIVE:
			liste.append([art, e[1], e[3], (e[1] as ENetPacketPeer).get_packet()])
		else:
			break
	return liste

## Eine Gegenstelle kann schon weg sein, obwohl ihr Abschied noch ungelesen in der Liste aus abholen() steht.
## Dann ist sie nicht mehr "active", und jede andere Frage an sie wäre ein Fehler.
func senden(an: ENetPacketPeer, kanal: int, daten: PackedByteArray) -> void:
	if an.is_active() and an.get_state() == ENetPacketPeer.STATE_CONNECTED:
		an.send(kanal, daten, ENetPacketPeer.FLAG_RELIABLE if kanal == SICHER else 0)

## Auflegen, sobald alles Verschickte angekommen ist
func auflegen(wen: ENetPacketPeer) -> void:
	if wen.is_active():
		wen.peer_disconnect_later()

func schliessen() -> void:
	if _host == null:
		return
	_host.flush() # was noch wartet, etwa der Abschiedsgruß
	for p in _host.get_peers():
		if p.is_active():
			p.peer_disconnect_now(ABSICHT)
	_host.flush()
	_host.destroy()
	_host = null

## "1.2.3.4", "1.2.3.4:24681", "[::1]:24680" oder ein Rechnername. Gibt {wo, port} zurück, leer bei Unsinn.
static func adresse_lesen(text: String, port: int) -> Dictionary:
	text = text.strip_edges().trim_prefix("http://").trim_suffix("/")
	var wo := text
	if text.begins_with("["):
		wo = text.get_slice("]", 0).trim_prefix("[")
		var hinten := text.get_slice("]", 1)
		if hinten.begins_with(":"):
			port = int(hinten.trim_prefix(":"))
	elif text.count(":") == 1:
		wo = text.get_slice(":", 0)
		port = int(text.get_slice(":", 1))
	wo = wo.strip_edges()
	if wo == "" or " " in wo or wo.length() > 200 or port < 1 or port > 65535:
		return {}
	return {"wo": wo, "port": port}
