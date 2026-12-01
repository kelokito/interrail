extends Node
## Estado de la partida y cambio de pantallas.
##
## Solo manda la "autoridad": este equipo en local o el host en LAN. Los demás
## piden acciones con request() y reciben el estado ya actualizado. Todas las
## RPC viven en autoloads para que existan aunque el otro equipo siga cargando
## una escena.

signal state_changed
signal player_moved(slot: int, position: Vector2, facing: int, moving: bool)
signal minigame_updated(data: Array)

enum Mode { LOCAL, HOST, CLIENT }

const TRIP_PATH := "res://data/viaje.json"
const SAVE_PATH := "user://partida.json"
const MENU := "res://scenes/main_menu.tscn"
const SCREENS := {
	"city": "res://scenes/city.tscn",
	"travel": "res://scenes/travel.tscn",
	"minigame": "res://scenes/minigame.tscn",
	"ending": "res://scenes/ending.tscn",
}
const POSTCARDS_PER_CITY := 3
const POSTCARD_POINTS := 5

var mode := Mode.LOCAL
var stops: Array = []
var state := {}
var screen := ""
## Mensaje pendiente para enseñar al volver al menú.
var menu_message := ""

## Cambia con cada pantalla; descarta paquetes que llegan tarde de la anterior.
var _round := 0


func _ready() -> void:
	stops = load_trip().get("paradas", [])
	state = new_state(["Jugador 1", "Jugador 2"])
	Net.partner_joined.connect(_on_partner_joined)
	Net.partner_left.connect(_on_partner_left)
	Net.session_lost.connect(func() -> void: quit_to_menu("Se ha perdido la conexión con el host."))


func load_trip() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TRIP_PATH))
	if parsed is Dictionary:
		return parsed
	push_error("No se puede leer %s: revisa que el JSON sea válido." % TRIP_PATH)
	return {}


# --- Consultas ---

func is_authority() -> bool:
	return mode != Mode.CLIENT


func is_local(slot: int) -> bool:
	return mode == Mode.LOCAL or (mode == Mode.HOST and slot == 0) or (mode == Mode.CLIENT and slot == 1)


func stop() -> Dictionary:
	return stops[state.stop]


func next_stop() -> Dictionary:
	return {} if is_last_stop() else stops[state.stop + 1]


func is_last_stop() -> bool:
	return state.stop >= stops.size() - 1


func stars(stop_id: String) -> int:
	return state.stamps.get(stop_id, 0)


func postcards(stop_id: String) -> Array:
	return state.postcards.get(stop_id, [])


func can_travel() -> bool:
	return not is_last_stop() and (not stop().has("minijuego") or stars(stop().id) > 0)


func leg_km(from_index: int) -> float:
	var a: Dictionary = stops[from_index]
	var b: Dictionary = stops[from_index + 1]
	var total := 0.0
	var from := a
	for section: Dictionary in a.get("salida", []):
		var to: Dictionary = section.get("hasta", b)
		total += _distance_km(from, to)
		from = to
	return total


## Distancia en línea recta sobre la esfera (haversine).
func _distance_km(a: Dictionary, b: Dictionary) -> float:
	var lat1 := deg_to_rad(a.lat)
	var lat2 := deg_to_rad(b.lat)
	var h := sin((lat2 - lat1) / 2.0) ** 2 \
		+ cos(lat1) * cos(lat2) * sin(deg_to_rad(b.lon - a.lon) / 2.0) ** 2
	return 6371.0 * 2.0 * asin(sqrt(h))


# --- Empezar, guardar y salir ---

func new_state(names: Array) -> Dictionary:
	return {"stop": 0, "names": names.duplicate(), "points": [0, 0], "stamps": {}, "postcards": {}}


func start(new_mode: Mode, names: Array, resume: bool) -> void:
	mode = new_mode
	var saved := load_save() if resume else {}
	state = new_state(names) if saved.is_empty() else saved
	state.names = names.duplicate()
	go_to("city")


func has_save() -> bool:
	return not load_save().is_empty()


func load_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(SAVE_PATH)) != OK:
		return {}
	return sanitize(json.data)


func save_game() -> void:
	if not is_authority():
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		Overlay.toast("No se ha podido guardar la partida.")
		return
	file.store_string(JSON.stringify(state))


## Valida una partida guardada. JSON convierte los enteros en decimales y la
## ruta puede haber cambiado desde que se guardó.
func sanitize(data: Variant) -> Dictionary:
	if not data is Dictionary or not data.get("stop") is float and not data.get("stop") is int:
		return {}
	var result := new_state(["Jugador 1", "Jugador 2"])
	result.stop = clampi(int(data.stop), 0, stops.size() - 1)
	for i in 2:
		if data.get("names") is Array and data.names.size() == 2:
			result.names[i] = Net.clean_name(str(data.names[i]), result.names[i])
		if data.get("points") is Array and data.points.size() == 2:
			result.points[i] = maxi(0, int(data.points[i]))
	for item: Dictionary in stops:
		if data.get("stamps") is Dictionary and data.stamps.has(item.id):
			result.stamps[item.id] = clampi(int(data.stamps[item.id]), 1, 3)
		if data.get("postcards") is Dictionary and data.postcards.get(item.id) is Array:
			var found := []
			for index: Variant in data.postcards[item.id]:
				if int(index) in range(POSTCARDS_PER_CITY) and not int(index) in found:
					found.append(int(index))
			result.postcards[item.id] = found
	return result


func quit_to_menu(message := "") -> void:
	if screen != "":
		save_game()
	menu_message = message
	screen = ""
	Net.leave.call_deferred()
	mode = Mode.LOCAL
	_change_scene(MENU)


# --- Pantallas ---

func go_to(target: String) -> void:
	if not is_authority():
		return
	_enter_screen.rpc(target, _round + 1, state)


@rpc("authority", "call_local", "reliable")
func _enter_screen(target: String, round_id: int, new_state_data: Dictionary) -> void:
	if not SCREENS.has(target):
		return
	_round = round_id
	screen = target
	state = new_state_data
	state_changed.emit()
	_change_scene(SCREENS[target])


## En diferido: Godot retira la escena actual al momento, y quien ha pedido el
## cambio suele estar a mitad de su propio _process.
func _change_scene(path: String) -> void:
	Overlay.fade_in()
	get_tree().change_scene_to_file.call_deferred(path)


func _publish_state() -> void:
	_receive_state.rpc(state)


@rpc("authority", "call_local", "reliable")
func _receive_state(new_state_data: Dictionary) -> void:
	state = new_state_data
	state_changed.emit()


# --- Acciones que piden los jugadores ---

func request(action: String, slot: int, value := 0) -> void:
	_handle_request.rpc_id(1, action, slot, value)


@rpc("any_peer", "call_local", "reliable")
func _handle_request(action: String, slot: int, value: int) -> void:
	if not is_authority() or screen != "city" or not slot in [0, 1]:
		return
	# El otro portátil solo puede actuar como jugador 2.
	if multiplayer.get_remote_sender_id() > 1:
		slot = 1
	match action:
		"postcard":
			_collect_postcard(slot, value)
		"minigame":
			if stop().has("minijuego"):
				go_to("minigame")
		"travel":
			if can_travel():
				go_to("travel")
		"ending":
			if is_last_stop():
				go_to("ending")


func _collect_postcard(slot: int, index: int) -> void:
	var found: Array = state.postcards.get_or_add(stop().id, [])
	if index in found or not index in range(POSTCARDS_PER_CITY):
		return
	found.append(index)
	state.points[slot] += POSTCARD_POINTS
	save_game()
	_publish_state()


## La pantalla de viaje llama aquí al terminar la animación.
func arrive() -> void:
	if is_authority() and screen == "travel" and not is_last_stop():
		state.stop += 1
		save_game()
		go_to("city")


## El minijuego llama aquí al cerrar los resultados. Se conserva la mejor
## puntuación en estrellas; los puntos se suman siempre.
func finish_minigame(scores: Array, earned_stars: int) -> void:
	if not is_authority() or screen != "minigame":
		return
	for i in 2:
		state.points[i] += maxi(0, scores[i])
	state.stamps[stop().id] = maxi(stars(stop().id), clampi(earned_stars, 1, 3))
	save_game()
	go_to("city")


# --- Sincronización rápida (posición y minijuegos) ---

func send_player(slot: int, position: Vector2, facing: int, moving: bool) -> void:
	if Net.is_linked():
		_receive_player.rpc(_round, slot, position, facing, moving)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _receive_player(round_id: int, slot: int, position: Vector2, facing: int, moving: bool) -> void:
	var sender_slot := 0 if multiplayer.get_remote_sender_id() == 1 else 1
	if round_id == _round and slot == sender_slot and position.is_finite():
		player_moved.emit(slot, position, clampi(facing, 0, 3), moving)


func send_minigame(data: Array) -> void:
	if Net.is_linked():
		_receive_minigame.rpc(_round, data)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _receive_minigame(round_id: int, data: Array) -> void:
	if round_id == _round and screen == "minigame":
		minigame_updated.emit(data)


# --- Entradas y salidas del otro portátil ---

func _on_partner_joined() -> void:
	if mode != Mode.HOST or screen == "":
		return  # en el menú, la propia pantalla decide qué hacer
	state.names[1] = Net.partner_name
	Overlay.toast("%s ha vuelto a la partida" % Net.partner_name)
	go_to("ending" if screen == "ending" else "city")


func _on_partner_left() -> void:
	if mode != Mode.HOST or screen == "":
		return
	Overlay.toast("%s se ha desconectado. Puede volver con el mismo código." % state.names[1], 6.0)
	# Un minijuego o un viaje a medias no puede seguir sin la otra persona.
	if screen in ["minigame", "travel"]:
		go_to("city")
