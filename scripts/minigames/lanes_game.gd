extends Minigame
## "carriles": avance continuo cambiando de carril, con estrellas y obstáculos.
## Configuración: "estilo" puede ser "bici", "nado" o "kayak".

const LANES := 5
const LANE_WIDTH := 1.7
const MAX_ITEMS := 18
const START_Z := -34.0
const END_Z := 5.0
const STUN := 1.1
const DECOR_SPAN := 48.0

enum { FREE = -1, STAR, OBSTACLE_A, OBSTACLE_B }

var _lane: Array[int] = [1, 3]
var _stun: Array[float] = [0.0, 0.0]
var _items: Array[Vector3] = []  # carril, z, tipo
var _spawn := 0.5
var _distance := 0.0

var _riders: Array[Node3D] = []
var _people: Array[Sprite3D] = []
var _item_nodes: Array[Array] = []  # por hueco: un nodo por tipo
var _decor: Array[Node3D] = []
var _water: ShaderMaterial
var _road: StandardMaterial3D
var _clock := 0.0


func star_goals() -> Array[int]:
	return [22, 40]


func _is_bike() -> bool:
	return config.get("estilo", "bici") == "bici"


func build(_hud: Control) -> void:
	var width := LANES * LANE_WIDTH + 0.6
	if _is_bike():
		var road := Kit.box(self, Vector3(width, 0.2, 70), Vector3(0, -0.2, -20), Color.WHITE)
		_road = Kit.material(theme_color("adoquin"), "adoquin").duplicate()
		road.material_override = _road
		var canal := Kit.water(self, Vector2(60, 90), Vector3(0, -0.5, -20), theme_color("agua"))
		_water = canal.material_override
	else:
		var river := Kit.water(self, Vector2(60, 90), Vector3(0, 0, -20), theme_color("agua"))
		_water = river.material_override
	for side: float in [-1.0, 1.0]:
		Kit.box(self, Vector3(16, 0.6, 70), Vector3(side * (width / 2.0 + 10.5), -0.5, -20), theme_color("cesped"), "cesped")

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(stop.id)
	for i in 16:
		var side := -1.0 if i % 2 == 0 else 1.0
		var node := Node3D.new()
		if i % 4 < 2:
			node.add_child(Landmarks.house(Vector2(3, 3), stop.tema, rng))
		else:
			Kit.tree(node, Vector3(-side * 1.5, 0, 0), stop.tema.arboles, rng.randf())
			Kit.tree(node, Vector3(side, 0, 1.5), stop.tema.arboles, rng.randf())
		node.position = Vector3(side * (width / 2.0 + 5.2), 0.1, -float(i / 2) * DECOR_SPAN / 8.0)
		add_child(node)
		_decor.append(node)

	for slot in 2:
		_riders.append(_build_rider(slot))
	for i in MAX_ITEMS:
		_items.append(Vector3(0, 0, FREE))
		var star := Sprites.icon("estrella", 0.055)
		add_child(star)
		var nodes: Array = [star, _build_obstacle(false), _build_obstacle(true)]
		_item_nodes.append(nodes)
	view.camera.fov = 34.0  # aquí la fuga sí ayuda: da sensación de velocidad
	view.look(Vector3(0, 0.5, -3.6), 17.0, -36.0)


func _build_rider(slot: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var person := Sprites.person("player%d" % (slot + 1))
	person.frame = Sprites.FACE_UP * 4
	root.add_child(person)
	_people.append(person)
	var color := UI.PLAYER_COLORS[slot]
	match config.get("estilo", "bici"):
		"nado":
			person.position.y = -0.75  # solo asoma medio cuerpo
			Kit.ball(root, 0.28, Vector3(0.6, 0.1, 0.2), color.lightened(0.2))  # la bolsa estanca
		"kayak":
			var kayak := Kit.boat(root, Vector3.ZERO, color)
			kayak.rotation.y = PI / 2.0
			kayak.scale = Vector3(1.3, 1, 1)
			Kit.rod(root, Vector3(-0.95, 0.7, 0.15), Vector3(0.95, 0.95, 0.15), 0.04, Color("#6b4632"))
			person.position.y = -0.1
		_:
			for z: float in [-0.55, 0.55]:
				var wheel := Kit.tube(root, 0.34, 0.34, 0.08, Vector3.ZERO, UI.INK, "", 12)
				wheel.rotation.z = PI / 2.0
				wheel.position = Vector3(0, 0.34, z)
			Kit.box(root, Vector3(0.1, 0.12, 1.1), Vector3(0, 0.45, 0), color)
			Kit.box(root, Vector3(0.75, 0.08, 0.08), Vector3(0, 0.95, -0.45), UI.INK)
			person.position = Vector3(0, 0.35, 0.1)
	return root


func _build_obstacle(alternative: bool) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	if _is_bike():
		if alternative:
			for x: float in [-0.35, 0.35]:
				Kit.tube(root, 0.28, 0.08, 0.8, Vector3(x, 0, 0), Color("#f0863f"))
				Kit.tube(root, 0.2, 0.16, 0.2, Vector3(x, 0.28, 0), Color.WHITE)
		else:
			Kit.box(root, Vector3(1.2, 0.7, 0.7), Vector3.ZERO, Color("#8a5a3a"), "tablas")
			for i in 3:
				Kit.ball(root, 0.26, Vector3(-0.38 + i * 0.38, 0.85, 0), [UI.RED, UI.MUSTARD, Color("#d88ac0")][i])
	elif alternative:
		Kit.tube(root, 0.75, 0.35, 0.8, Vector3(0, -0.1, 0), Color("#8b8799"), "piedra", 7)
	else:
		Kit.tube(root, 0.42, 0.3, 0.6, Vector3.ZERO, UI.RED)
		Kit.tube(root, 0.32, 0.22, 0.3, Vector3(0, 0.6, 0), Color.WHITE)
		Kit.ball(root, 0.16, Vector3(0, 1.0, 0), UI.MUSTARD)
	return root


func _speed() -> float:
	return lerpf(9.0, 16.0, progress())


func simulate(delta: float) -> void:
	for slot in 2:
		_stun[slot] = maxf(0.0, _stun[slot] - delta)
		var step := int(Controls.just_pressed(slot, Controls.RIGHT)) - int(Controls.just_pressed(slot, Controls.LEFT))
		_lane[slot] = clampi(_lane[slot] + step, 0, LANES - 1)
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = lerpf(0.95, 0.6, progress())
		_spawn_row()
	for i in MAX_ITEMS:
		if _items[i].z == FREE:
			continue
		var before := _items[i].y
		_items[i].y += _speed() * delta
		# Se comprueba el cruce entre fotogramas para que nada se cuele a gran velocidad.
		if before < 0.0 and _items[i].y >= 0.0:
			_cross(i)
		if _items[i].y > END_Z:
			_items[i].z = FREE


func _cross(index: int) -> void:
	var taken := false
	for slot in 2:
		if _lane[slot] != int(_items[index].x):
			continue
		if _items[index].z == STAR:
			# Si van por el mismo carril, la estrella cuenta para los dos.
			add_score(slot, 1)
			taken = true
		elif _stun[slot] <= 0.0:
			add_score(slot, -2)
			_stun[slot] = STUN
	if taken:
		_items[index].z = FREE


## Cada fila deja siempre al menos dos carriles sin obstáculo.
func _spawn_row() -> void:
	var lanes := range(LANES)
	lanes.shuffle()
	var obstacles := randi_range(1, 2 if progress() < 0.4 else 3)
	for i in obstacles:
		_place(lanes[i], randi_range(OBSTACLE_A, OBSTACLE_B))
	_place(lanes[obstacles], STAR)
	if randf() < 0.5:
		_place(lanes[obstacles + 1], STAR)


func _place(lane: int, kind: int) -> void:
	for i in MAX_ITEMS:
		if _items[i].z == FREE:
			_items[i] = Vector3(lane, START_Z, kind)
			return


func pack() -> PackedFloat32Array:
	var data := PackedFloat32Array([_lane[0], _stun[0], _lane[1], _stun[1]])
	for item in _items:
		data.append_array([item.x, item.y, item.z])
	return data


func unpack(data: PackedFloat32Array) -> void:
	if data.size() != 4 + MAX_ITEMS * 3:
		return
	for slot in 2:
		_lane[slot] = int(data[slot * 2])
		_stun[slot] = data[slot * 2 + 1]
	for i in MAX_ITEMS:
		_items[i] = Vector3(data[4 + i * 3], data[5 + i * 3], data[6 + i * 3])


func _lane_x(lane: float) -> float:
	return (lane - (LANES - 1) / 2.0) * LANE_WIDTH


func render(delta: float) -> void:
	_clock += delta
	_distance += _speed() * delta if elapsed > 0.0 and not is_finished() else 0.0
	_water.set_shader_parameter("flow", Vector2(0, -_distance))
	if _road != null:
		_road.uv1_offset.z = -fmod(_distance * 0.5, 1.0)
	for i in _decor.size():
		_decor[i].position.z = fposmod(_distance - floorf(i / 2.0) * DECOR_SPAN / 8.0, DECOR_SPAN) - DECOR_SPAN + 8.0
	for slot in 2:
		var rider := _riders[slot]
		var apart := 0.0
		if _lane[0] == _lane[1]:
			apart = -0.4 if slot == 0 else 0.4
		rider.position.x = lerpf(rider.position.x, _lane_x(_lane[slot]) + apart, 1.0 - exp(-16.0 * delta))
		rider.position.y = sin(_clock * 7.0 + slot * 2.0) * 0.04
		rider.visible = _stun[slot] <= 0.0 or fmod(_clock, 0.2) < 0.12
		_people[slot].frame = Sprites.walk_frame(Sprites.FACE_UP, _is_bike(), _clock)
	for i in MAX_ITEMS:
		for kind in 3:
			var node: Node3D = _item_nodes[i][kind]
			var active := int(_items[i].z) == kind
			if active:
				node.position.x = _lane_x(_items[i].x)
				node.position.y = 0.7 if kind == STAR else 0.0
				node.position.z = smooth(node.position.z, _items[i].y, delta) if node.visible else _items[i].y
			node.visible = active
