extends Node
## Entrada unificada para los dos jugadores.
##
## El resto del juego solo pregunta por "el jugador 0" o "el jugador 1", sin
## saber si está en este teclado o en el otro portátil:
##   - En local, p1_* controla al jugador 0 y p2_* al jugador 1.
##   - En LAN, cada portátil controla a su jugador con cualquiera de los dos
##     juegos de teclas. El cliente envía sus pulsaciones al host.
## Las teclas se cambian en Proyecto > Configuración > Mapa de entrada.

const UP := 1
const DOWN := 2
const LEFT := 4
const RIGHT := 8
const ACTION := 16
const NAMES := {UP: "up", DOWN: "down", LEFT: "left", RIGHT: "right", ACTION: "action"}

var _held: Array[int] = [0, 0]
var _edges: Array[int] = [0, 0]
var _net_held := 0
var _net_edges := 0
var _sent_held := 0


func _ready() -> void:
	# Se lee antes que nada para que todos vean la misma entrada en cada paso.
	process_physics_priority = -100


func held(slot: int, button: int) -> bool:
	return (_held[slot] & button) != 0


func just_pressed(slot: int, button: int) -> bool:
	return (_edges[slot] & button) != 0


func vector(slot: int) -> Vector2:
	return Vector2(
		int(held(slot, RIGHT)) - int(held(slot, LEFT)),
		int(held(slot, DOWN)) - int(held(slot, UP))).normalized()


## Nombre de la tecla de acción de un jugador, para mostrarla en pantalla.
func action_key(slot: int) -> String:
	return "E" if slot == 0 or Game.mode != Game.Mode.LOCAL else "Intro"


func reset_remote() -> void:
	_net_held = 0
	_net_edges = 0
	_sent_held = 0


func _physics_process(_delta: float) -> void:
	match Game.mode:
		Game.Mode.LOCAL:
			_sample(0, ["p1"])
			_sample(1, ["p2"])
		Game.Mode.HOST:
			_sample(0, ["p1", "p2"])
			_held[1] = _net_held
			_edges[1] = _net_edges
			_net_edges = 0
		Game.Mode.CLIENT:
			_held[0] = 0
			_edges[0] = 0
			_sample(1, ["p1", "p2"])
			if Net.is_linked() and (_held[1] != _sent_held or _edges[1] != 0):
				_sent_held = _held[1]
				_receive_input.rpc_id(1, _held[1], _edges[1])


func _sample(slot: int, prefixes: Array) -> void:
	_held[slot] = 0
	_edges[slot] = 0
	for button: int in NAMES:
		for prefix: String in prefixes:
			var action := "%s_%s" % [prefix, NAMES[button]]
			if Input.is_action_pressed(action):
				_held[slot] |= button
			if Input.is_action_just_pressed(action):
				_edges[slot] |= button


@rpc("any_peer", "call_remote", "reliable")
func _receive_input(new_held: int, new_edges: int) -> void:
	if Game.mode != Game.Mode.HOST:
		return
	_net_held = new_held & 31
	_net_edges |= new_edges & 31
