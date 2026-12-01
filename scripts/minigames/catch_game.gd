extends Minigame
## "atrapa": caen objetos; hay que coger los buenos y esquivar los malos.
## Configuración: "buenos" y "malos" son listas de iconos (ver Sprites.ICONS).

const HALF_WIDTH := 6.5
const SPEED := 7.0
const REACH := 0.85
const TOP := 8.0
const MAX_ITEMS := 14
const STUN := 0.8
const BAD_CHANCE := 0.32

var _x: Array[float] = [-2.0, 2.0]
var _stun: Array[float] = [0.0, 0.0]
var _items: Array[Vector3] = []  # x, altura, tipo (-1 = libre)
var _spawn := 0.6
var _kinds: Array = []
var _good := 0

var _people: Array[Sprite3D] = []
var _item_sprites: Array[Sprite3D] = []
var _shadows: Array[MeshInstance3D] = []
var _facing: Array[int] = [0, 0]
var _clock := 0.0


func star_goals() -> Array[int]:
	return [18, 32]


func build(_hud: Control) -> void:
	_good = config.buenos.size()
	_kinds = config.buenos + config.malos
	Kit.box(self, Vector3(44, 0.5, 26), Vector3(0, -0.5, -4), theme_color("adoquin"), "adoquin")
	Kit.box(self, Vector3(44, 0.52, 6), Vector3(0, -0.5, 5.5), theme_color("cesped"), "cesped")
	var landmark := Landmarks.build(stop.monumento, Vector2(8, 4))
	landmark.position = Vector3(0, 0, -6.5)
	add_child(landmark)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(stop.id)
	for x: float in [-13.0, -9.0, 9.0, 13.0]:
		var house := Landmarks.house(Vector2(3, 3), stop.tema, rng)
		house.position = Vector3(x, 0, -6)
		add_child(house)
	for x: float in [-9.0, -7.5, 7.5, 9.0]:
		Kit.tree(self, Vector3(x, 0, -2.5), stop.tema.arboles, rng.randf())

	for slot in 2:
		var person := Sprites.person("player%d" % (slot + 1))
		person.position.z = slot * 0.5
		add_child(person)
		_people.append(person)
	for i in MAX_ITEMS:
		_items.append(Vector3(0, 0, -1))
		var sprite := Sprites.icon("estrella", 0.055)
		add_child(sprite)
		_item_sprites.append(sprite)
		_shadows.append(add_shadow())
	view.look(Vector3(0, 2.6, -0.5), 17.5, -24.0)


func simulate(delta: float) -> void:
	for slot in 2:
		_stun[slot] = maxf(0.0, _stun[slot] - delta)
		if _stun[slot] <= 0.0:
			var direction := int(Controls.held(slot, Controls.RIGHT)) - int(Controls.held(slot, Controls.LEFT))
			_x[slot] = clampf(_x[slot] + direction * SPEED * delta, -HALF_WIDTH, HALF_WIDTH)
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = lerpf(0.75, 0.42, progress())
		_drop_item()
	var fall := lerpf(3.2, 5.6, progress()) * delta
	for i in MAX_ITEMS:
		if _items[i].z < 0:
			continue
		_items[i].y -= fall
		var catcher := _catcher(_items[i])
		if catcher >= 0:
			if int(_items[i].z) < _good:
				add_score(catcher, 1)
			else:
				add_score(catcher, -1)
				_stun[catcher] = STUN
			_items[i].z = -1
		elif _items[i].y < 0.0:
			_items[i].z = -1


func _drop_item() -> void:
	for i in MAX_ITEMS:
		if _items[i].z < 0:
			var kind := randi_range(_good, _kinds.size() - 1) if randf() < BAD_CHANCE else randi_range(0, _good - 1)
			_items[i] = Vector3(randf_range(-HALF_WIDTH, HALF_WIDTH), TOP, kind)
			return


## Jugador más cercano que alcanza el objeto, o -1.
func _catcher(item: Vector3) -> int:
	if item.y > 1.5 or item.y < 0.2:
		return -1
	var best := -1
	var best_distance := REACH
	for slot in 2:
		var distance := absf(item.x - _x[slot])
		if _stun[slot] <= 0.0 and distance < best_distance:
			best = slot
			best_distance = distance
	return best


func pack() -> PackedFloat32Array:
	var data := PackedFloat32Array([_x[0], _stun[0], _x[1], _stun[1]])
	for item in _items:
		data.append_array([item.x, item.y, item.z])
	return data


func unpack(data: PackedFloat32Array) -> void:
	if data.size() != 4 + MAX_ITEMS * 3:
		return
	for slot in 2:
		_x[slot] = data[slot * 2]
		_stun[slot] = data[slot * 2 + 1]
	for i in MAX_ITEMS:
		_items[i] = Vector3(data[4 + i * 3], data[5 + i * 3], data[6 + i * 3])


func render(delta: float) -> void:
	_clock += delta
	for slot in 2:
		var person := _people[slot]
		var before := person.position.x
		person.position.x = smooth(before, _x[slot], delta)
		var step := person.position.x - before
		var moving := absf(step) > 0.005
		_facing[slot] = Sprites.facing_from(Vector2(step, 0), _facing[slot]) if moving else Sprites.FACE_DOWN
		person.frame = Sprites.walk_frame(_facing[slot], moving, _clock)
		person.modulate = Color(1, 0.55, 0.55) if _stun[slot] > 0.0 and fmod(_clock, 0.2) < 0.1 else Color.WHITE
	for i in MAX_ITEMS:
		var active := _items[i].z >= 0
		var sprite := _item_sprites[i]
		if active:
			sprite.frame = Sprites.ICONS.get(_kinds[int(_items[i].z)], 0)
			sprite.position.x = _items[i].x
			# Un objeto nuevo aparece arriba sin deslizarse desde el anterior.
			sprite.position.y = smooth(sprite.position.y, _items[i].y, delta) if sprite.visible else _items[i].y
			sprite.position.z = 0.25
			_shadows[i].position = Vector3(_items[i].x, 0.02, 0.25)
			_shadows[i].scale = Vector3.ONE * lerpf(1.2, 0.4, _items[i].y / TOP)
		sprite.visible = active
		_shadows[i].visible = active
