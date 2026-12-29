extends RefCounted
## Bittet den Router (UPnP), den Spiel-Port durchzulassen, damit Freunde über das Internet beitreten können.
## Läuft in einem eigenen Faden, weil der Router sich Zeit lassen darf.

var status := "aus" ## aus, sucht, offen, zu
var internet := ""
var _port := 0
var _faden: Thread
var _upnp: UPNP

func oeffnen(port: int) -> void:
	if _faden:
		return
	_port = port
	status = "sucht"
	_faden = Thread.new()
	_faden.start(_arbeiten.bind(UPNP.new(), port))

func _arbeiten(u: UPNP, port: int) -> Array:
	if u.discover(1800, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS:
		return ["zu", "", null]
	var g := u.get_gateway()
	if g == null or not g.is_valid_gateway():
		return ["zu", "", null]
	var ip := u.query_external_address()
	if u.add_port_mapping(port, port, "Himmelswall", "UDP", 0) != UPNP.UPNP_RESULT_SUCCESS \
			and u.add_port_mapping(port, port, "Himmelswall", "UDP", 7200) != UPNP.UPNP_RESULT_SUCCESS:
		return ["zu", ip, null]
	# Manche Anbieter teilen eine Adresse unter vielen Kunden auf. Dann hilft auch die Freigabe nicht.
	return ["offen" if oeffentlich(ip) else "zu", ip, u]

## Jedes Bild fragen, ob der Faden fertig ist
func schritt() -> void:
	if _faden and _faden.is_started() and not _faden.is_alive():
		_uebernehmen(_faden.wait_to_finish())

func _uebernehmen(e: Array) -> void:
	status = e[0]
	internet = e[1] if oeffentlich(e[1]) else ""
	_upnp = e[2]
	_faden = null

func schliessen() -> void:
	if _faden and _faden.is_started():
		_uebernehmen(_faden.wait_to_finish())
	if _upnp:
		_upnp.delete_port_mapping(_port, "UDP")
		_upnp = null
	status = "aus"

static func oeffentlich(ip: String) -> bool:
	var t := ip.split(".")
	if t.size() != 4 or not ip.is_valid_ip_address():
		return false
	var a := int(t[0])
	var b := int(t[1])
	return not (a in [0, 10, 127] or a >= 224 or a == 192 and b == 168 or a == 172 and b >= 16 and b < 32 or a == 169 and b == 254 or a == 100 and b >= 64 and b < 128)

## Adressen dieses Rechners im eigenen Netz, die wahrscheinlichste zuerst
static func lokale() -> Array:
	var liste := []
	for ip in IP.get_local_addresses():
		if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254.") and not ip in liste:
			liste.append(ip)
	liste.sort_custom(func(a: String, b: String) -> bool: return _rang(a) < _rang(b))
	return liste

static func _rang(ip: String) -> int:
	return 0 if ip.begins_with("192.168.") else (1 if ip.begins_with("10.") else 2)
