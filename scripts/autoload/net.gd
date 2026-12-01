extends Node
## Conexión LAN entre exactamente dos portátiles.
##
## Antes de que Godot dé por conectado al otro equipo, ambos demuestran que
## conocen el código de la partida (reto-respuesta HMAC-SHA256). El código
## nunca viaja por la red:
##   host    -> hello {v, nonce}
##   cliente -> proof {nonce, machine, name, mac}
##   host    -> ok {mac}   o   reject {reason}
## El tráfico del juego NO va cifrado: esto sirve para que no entre nadie más
## en una red de confianza, no para jugar a través de internet.

signal partner_joined
signal partner_left
signal join_failed(reason: String)
signal session_lost

enum Status { OFF, HOSTING, JOINING, LINKED }

const GAME_PORT := 24642
const MAX_CLIENTS := 1
const PROTOCOL := 1
const JOIN_TIMEOUT := 8.0
const AUTH_TIMEOUT := 4.0
const MAX_AUTH_PACKET := 1024
const MIN_CODE := 4
const CODE_LENGTH := 6
## Sin caracteres que se confundan al leerlos en voz alta (0/O, 1/I/L).
const CODE_ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CONFIG_PATH := "user://lan.cfg"

var status := Status.OFF
var partner_name := ""
var discovery: LanDiscovery

var _crypto := Crypto.new()
var _config := ConfigFile.new()
var _is_host := false
var _key := PackedByteArray()
var _player_name := ""
var _only_paired := true
var _pending := {}  # id de conexión -> nonce del host
var _client_nonce := ""
var _server_nonce := ""
var _join_clock := 0.0


func _ready() -> void:
	_config.load(CONFIG_PATH)  # si no existe todavía, se crea al guardar
	discovery = LanDiscovery.new()
	add_child(discovery)
	var api := multiplayer as SceneMultiplayer
	api.server_relay = false
	api.auth_timeout = AUTH_TIMEOUT
	api.peer_authenticating.connect(_on_peer_authenticating)
	api.peer_authentication_failed.connect(_on_auth_failed)
	api.peer_connected.connect(_on_peer_connected)
	api.peer_disconnected.connect(_on_peer_disconnected)
	api.connection_failed.connect(func() -> void: _fail_join("No se ha podido conectar con el host."))
	api.server_disconnected.connect(_on_server_disconnected)


func _process(delta: float) -> void:
	if status == Status.JOINING:
		_join_clock += delta
		if _join_clock > JOIN_TIMEOUT:
			_fail_join("El host no responde. Puede que ya haya alguien dentro o que el cortafuegos bloquee el puerto %d (UDP)." % GAME_PORT)


## ¿Hay otro portátil conectado y verificado?
func is_linked() -> bool:
	return status == Status.LINKED


func new_code() -> String:
	var code := ""
	while code.length() < CODE_LENGTH:
		var value := _crypto.generate_random_bytes(1)[0]
		# Se descartan los valores altos para que todas las letras salgan por igual.
		if value < 256 - 256 % CODE_ALPHABET.length():
			code += CODE_ALPHABET[value % CODE_ALPHABET.length()]
	return code


func clean_name(text: String, fallback: String) -> String:
	var result := text.strip_edges().strip_escapes().left(14)
	return fallback if result.is_empty() else result


func local_addresses() -> PackedStringArray:
	var result := PackedStringArray()
	for ip in IP.get_local_addresses():
		var private_172 := ip.begins_with("172.") and int(ip.get_slice(".", 1)) in range(16, 32)
		if ip.count(".") == 3 and (ip.begins_with("192.168.") or ip.begins_with("10.") or private_172):
			result.append(ip)
	return result


# --- Crear, unirse y salir ---

## Abre la partida. Devuelve "" o un mensaje de error.
func host(code: String, player_name: String, only_paired: bool) -> String:
	var clean := _normalize(code)
	if clean.length() < MIN_CODE:
		return "El código debe tener al menos %d caracteres." % MIN_CODE
	leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(GAME_PORT, MAX_CLIENTS) != OK:
		return "No se ha podido abrir el puerto %d. ¿Hay otra partida abierta en este portátil?" % GAME_PORT
	_start(peer, clean, player_name)
	_is_host = true
	_only_paired = only_paired
	status = Status.HOSTING
	discovery.announce(_player_name, GAME_PORT)
	return ""


## Intenta entrar en una partida. El resultado llega por partner_joined o join_failed.
func join(address: String, port: int, code: String, player_name: String) -> String:
	var clean := _normalize(code)
	if clean.length() < MIN_CODE:
		return "Escribe el código que aparece en el otro portátil."
	if not address.strip_edges().is_valid_ip_address():
		return "Elige una partida de la lista o escribe una IP válida."
	leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address.strip_edges(), port) != OK:
		return "No se ha podido iniciar la conexión."
	_start(peer, clean, player_name)
	_is_host = false
	_join_clock = 0.0
	status = Status.JOINING
	return ""


func leave() -> void:
	discovery.stop()
	status = Status.OFF
	partner_name = ""
	_pending.clear()
	_client_nonce = ""
	_server_nonce = ""
	_key = PackedByteArray()
	Controls.reset_remote()
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = Callable()
	if api.multiplayer_peer is ENetMultiplayerPeer:
		api.multiplayer_peer.close()
	api.multiplayer_peer = OfflineMultiplayerPeer.new()


func _start(peer: ENetMultiplayerPeer, code: String, player_name: String) -> void:
	_key = ("interrail|" + code).sha256_buffer()
	_player_name = clean_name(player_name, "Jugador")
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _on_auth_data
	api.multiplayer_peer = peer


func _normalize(code: String) -> String:
	return code.strip_edges().to_upper().replace(" ", "").left(32)


# --- Emparejamiento de portátiles ---

func paired_name() -> String:
	return _config.get_value("paired", "name", "") if not _paired_machine().is_empty() else ""


func forget_paired() -> void:
	if _config.has_section("paired"):
		_config.erase_section("paired")
		_config.save(CONFIG_PATH)


func _paired_machine() -> String:
	return _config.get_value("paired", "machine", "")


## Identificador estable de este equipo. Se envía su hash, nunca el original.
func machine_id() -> String:
	var raw := OS.get_unique_id()
	if raw.is_empty():
		raw = _config.get_value("local", "id", "")
		if raw.is_empty():
			raw = _crypto.generate_random_bytes(16).hex_encode()
			_config.set_value("local", "id", raw)
			_config.save(CONFIG_PATH)
	return ("interrail-equipo|" + raw).sha256_text()


## El propio equipo siempre vale, para poder probar con dos ventanas.
func _machine_allowed(machine: String) -> bool:
	if not _only_paired or machine == machine_id():
		return true
	return _paired_machine().is_empty() or _paired_machine() == machine


func _remember_machine(machine: String, machine_name: String) -> void:
	if _only_paired and _paired_machine().is_empty() and machine != machine_id():
		_config.set_value("paired", "machine", machine)
		_config.set_value("paired", "name", machine_name)
		_config.save(CONFIG_PATH)


# --- Autenticación ---

func _on_peer_authenticating(id: int) -> void:
	if _is_host:
		_pending[id] = _crypto.generate_random_bytes(16).hex_encode()
		_send_auth(id, {"t": "hello", "v": PROTOCOL, "nonce": _pending[id]})


func _on_auth_data(id: int, bytes: PackedByteArray) -> void:
	if bytes.size() > MAX_AUTH_PACKET:
		return
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return
	var data: Dictionary = json.data
	if _is_host:
		if data.get("t") == "proof" and _pending.has(id):
			_check_proof(id, data)
		return
	match data.get("t"):
		"hello":
			_answer_hello(data)
		"ok":
			var expected := _mac(["host", _client_nonce, _server_nonce])
			if not _client_nonce.is_empty() and _same(expected, str(data.get("mac", ""))):
				(multiplayer as SceneMultiplayer).complete_auth(1)
			else:
				_fail_join("El host no ha demostrado que conoce el código.")
		"reject":
			_fail_join(str(data.get("reason", "El host ha rechazado la conexión.")).left(160))


func _answer_hello(data: Dictionary) -> void:
	if int(data.get("v", 0)) != PROTOCOL:
		_fail_join("Los dos portátiles deben tener la misma versión del juego.")
		return
	_server_nonce = str(data.get("nonce", ""))
	_client_nonce = _crypto.generate_random_bytes(16).hex_encode()
	var machine := machine_id()
	_send_auth(1, {
		"t": "proof", "nonce": _client_nonce, "machine": machine, "name": _player_name,
		"mac": _mac(["client", _server_nonce, _client_nonce, machine, _player_name]),
	})


func _check_proof(id: int, data: Dictionary) -> void:
	var server_nonce: String = _pending[id]
	_pending.erase(id)  # cada reto sirve para un único intento
	var client_nonce := str(data.get("nonce", ""))
	var machine := str(data.get("machine", ""))
	var remote_name := str(data.get("name", ""))
	var expected := _mac(["client", server_nonce, client_nonce, machine, remote_name])
	if not _same(expected, str(data.get("mac", ""))):
		_reject(id, "El código no es correcto.")
	elif machine.length() != 64 or not _machine_allowed(machine):
		_reject(id, "El host solo acepta el portátil con el que ya está emparejado.")
	else:
		_remember_machine(machine, clean_name(remote_name, "Jugador 2"))
		partner_name = clean_name(remote_name, "Jugador 2")
		_send_auth(id, {"t": "ok", "mac": _mac(["host", client_nonce, server_nonce])})
		(multiplayer as SceneMultiplayer).complete_auth(id)


func _reject(id: int, reason: String) -> void:
	_send_auth(id, {"t": "reject", "reason": reason})
	# Una pausa breve para que el motivo llegue antes de cortar.
	await get_tree().create_timer(0.3).timeout
	var api := multiplayer as SceneMultiplayer
	if _is_host and status == Status.HOSTING and id in api.get_authenticating_peers():
		api.disconnect_peer(id)


func _send_auth(id: int, data: Dictionary) -> void:
	(multiplayer as SceneMultiplayer).send_auth(id, JSON.stringify(data).to_utf8_buffer())


## Se firma como JSON para que no haya ambigüedad entre los campos.
func _mac(parts: Array) -> String:
	var message := JSON.stringify(parts).to_utf8_buffer()
	return _crypto.hmac_digest(HashingContext.HASH_SHA256, _key, message).hex_encode()


func _same(a: String, b: String) -> bool:
	return a.length() == b.length() and _crypto.constant_time_compare(a.to_utf8_buffer(), b.to_utf8_buffer())


# --- Eventos de conexión ---

func _on_auth_failed(id: int) -> void:
	_pending.erase(id)
	if not _is_host:
		_fail_join("No se ha podido verificar la conexión. Revisa el código.")


func _on_peer_connected(_id: int) -> void:
	status = Status.LINKED
	discovery.stop()
	partner_joined.emit()


func _on_peer_disconnected(_id: int) -> void:
	if _is_host and status == Status.LINKED:
		status = Status.HOSTING
		Controls.reset_remote()
		discovery.announce(_player_name, GAME_PORT)
		partner_left.emit()


func _on_server_disconnected() -> void:
	if status == Status.LINKED:
		status = Status.OFF
		# En diferido: no se puede cambiar el peer mientras se procesa su propia señal.
		leave.call_deferred()
		session_lost.emit()
	else:
		_fail_join("El host ha cerrado la conexión.")


func _fail_join(reason: String) -> void:
	if status != Status.JOINING:
		return
	status = Status.OFF
	leave.call_deferred()
	join_failed.emit(reason)
