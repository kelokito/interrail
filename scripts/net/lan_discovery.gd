class_name LanDiscovery
extends Node
## Descubrimiento de partidas en la red local por broadcast UDP.
##
## El host se anuncia una vez por segundo y el cliente escucha. El anuncio
## nunca incluye el código de la partida.

signal hosts_changed

const PORT := 24643
const GAME_ID := "interrail"
const INTERVAL := 1.0
const EXPIRES := 4.0
const MAX_HOSTS := 8
const MAX_PACKET := 512

## Partidas encontradas: id -> {name, ip, port, seen}
var hosts := {}

var _socket: PacketPeerUDP
var _message := PackedByteArray()
var _announcing := false
var _timer := 0.0


func announce(host_name: String, game_port: int) -> void:
	stop()
	_message = JSON.stringify({
		"juego": GAME_ID, "v": Net.PROTOCOL, "nombre": host_name, "puerto": game_port,
		"id": Crypto.new().generate_random_bytes(8).hex_encode(),
	}).to_utf8_buffer()
	_socket = PacketPeerUDP.new()
	_socket.set_broadcast_enabled(true)
	_announcing = true
	_timer = INTERVAL


## Devuelve false si el puerto de descubrimiento ya está ocupado.
func listen() -> bool:
	stop()
	_socket = PacketPeerUDP.new()
	if _socket.bind(PORT, "0.0.0.0") != OK:
		_socket = null
		return false
	return true


func stop() -> void:
	if _socket != null:
		_socket.close()
	_socket = null
	_announcing = false
	hosts.clear()


func _process(delta: float) -> void:
	if _socket == null:
		return
	if _announcing:
		_timer += delta
		if _timer >= INTERVAL:
			_timer = 0.0
			for address in _broadcast_addresses():
				_socket.set_dest_address(address, PORT)
				_socket.put_packet(_message)
	else:
		_read_announcements()


## Además del broadcast general, prueba el de cada red privada: si hay VPN o
## Docker, el general puede salir por la interfaz equivocada. Las redes se
## tratan como /24, lo habitual en casa. 127.0.0.1 sirve para probar en un solo PC.
func _broadcast_addresses() -> PackedStringArray:
	var result := PackedStringArray(["255.255.255.255", "127.0.0.1"])
	for ip in Net.local_addresses():
		result.append(ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + ".255")
	return result


func _read_announcements() -> void:
	var dirty := false
	var now := Time.get_ticks_msec() / 1000.0
	while _socket.get_available_packet_count() > 0:
		var packet := _socket.get_packet()
		var ip := _socket.get_packet_ip()
		if packet.size() > MAX_PACKET:
			continue
		var json := JSON.new()
		if json.parse(packet.get_string_from_utf8()) != OK or not json.data is Dictionary:
			continue
		var data: Dictionary = json.data
		if data.get("juego") != GAME_ID or not data.get("id") is String \
				or not data.get("nombre") is String or not data.get("puerto") is float:
			continue
		var key: String = data.id
		var port := int(data.puerto)
		if port < 1024 or port > 65535 or key.length() > 32:
			continue
		if hosts.has(key):
			hosts[key].seen = now
		elif hosts.size() < MAX_HOSTS:
			hosts[key] = {"name": Net.clean_name(data.nombre, "Host"), "ip": ip, "port": port, "seen": now}
			dirty = true
	for key: String in hosts.keys():
		if now - hosts[key].seen > EXPIRES:
			hosts.erase(key)
			dirty = true
	if dirty:
		hosts_changed.emit()
