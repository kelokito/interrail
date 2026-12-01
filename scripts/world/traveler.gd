class_name Traveler
extends CharacterBody3D
## Uno de los dos protagonistas. Si es de este portátil se mueve con las
## teclas; si es del otro, sigue las posiciones que llegan por la red.

const SPEED := 4.8
const SEND_EVERY := 0.05

var slot := 0
var frozen := false

var _sprite: Sprite3D
var _ghost: Sprite3D
var _facing := Sprites.FACE_DOWN
var _moving := false
var _clock := 0.0
var _send_clock := 0.0
var _remote_target := Vector3.ZERO


func setup(new_slot: int, start: Vector3) -> void:
	slot = new_slot
	position = start
	_remote_target = start
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 2  # los jugadores no chocan entre sí
	collision_mask = 1
	var collider := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.28
	shape.height = 1.0
	collider.shape = shape
	collider.position.y = 0.55
	add_child(collider)
	_sprite = Sprites.person("player%d" % (slot + 1))
	add_child(_sprite)
	_ghost = Sprites.add_ghost(_sprite)
	if not Game.is_local(slot):
		Game.player_moved.connect(_on_player_moved)


func _physics_process(delta: float) -> void:
	_clock += delta
	if Game.is_local(slot):
		var direction := Vector2.ZERO if frozen else Controls.vector(slot)
		velocity = Vector3(direction.x, 0, direction.y) * SPEED
		move_and_slide()
		position.y = 0.0
		_moving = not direction.is_zero_approx()
		_facing = Sprites.facing_from(direction, _facing)
		_send_clock += delta
		if _send_clock >= SEND_EVERY:
			_send_clock = 0.0
			Game.send_player(slot, Vector2(position.x, position.z), _facing, _moving)
	elif position.distance_to(_remote_target) > 3.0:
		position = _remote_target
	else:
		position = position.lerp(_remote_target, 1.0 - exp(-14.0 * delta))
	_sprite.frame = Sprites.walk_frame(_facing, _moving, _clock)
	_ghost.frame = _sprite.frame


func _on_player_moved(moved_slot: int, at: Vector2, facing: int, moving: bool) -> void:
	if moved_slot == slot:
		_remote_target = Vector3(at.x, 0, at.y)
		_facing = facing
		_moving = moving
