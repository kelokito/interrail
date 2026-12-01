class_name Sprites
## Sprites pixelados que viven de pie dentro del mundo 3D.

const ICONS := {
	"gofre": 0, "chocolate": 1, "gota": 2, "camiseta": 3, "pasaporte": 4, "piedra": 5,
	"nota": 6, "trueno": 7, "lavanda": 8, "abeja": 9, "postal": 10, "camara": 11,
	"estrella": 12, "billete": 13, "exclamacion": 14, "charla": 15,
}
## Filas de la hoja de personaje.
const FACE_DOWN := 0
const FACE_LEFT := 1
const FACE_RIGHT := 2
const FACE_UP := 3

const PERSON_PIXEL := 0.05


## La cámara mira desde arriba y acorta lo vertical; esto lo compensa sin tener
## que inclinar el sprite, que así no atraviesa las paredes.
static func upright_scale() -> float:
	return 1.0 / cos(deg_to_rad(PixelView.PITCH))


static func person(sheet: String) -> Sprite3D:
	var sprite := _base("res://assets/sprites/%s.png" % sheet, PERSON_PIXEL)
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.offset = Vector2(0, 14)  # los pies quedan en el origen
	sprite.scale.y = upright_scale()
	return sprite


static func icon(icon_name: String, pixel := 0.05) -> Sprite3D:
	var sprite := _base("res://assets/sprites/iconos.png", pixel)
	sprite.hframes = 8
	sprite.vframes = 2
	sprite.frame = ICONS.get(icon_name, 0)
	sprite.scale.y = upright_scale()
	return sprite


## Deja ver el sprite, medio transparente, cuando un edificio lo tapa. La copia
## ignora la profundidad y se dibuja antes, así que el original la cubre.
static func add_ghost(sprite: Sprite3D) -> Sprite3D:
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.render_priority = 1
	var ghost: Sprite3D = sprite.duplicate()
	ghost.transform = Transform3D.IDENTITY
	ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	ghost.render_priority = 0
	ghost.no_depth_test = true
	ghost.modulate = Color(1, 1, 1, 0.45)
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.add_child(ghost)
	return ghost


static func _base(path: String, pixel: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load(path)
	sprite.pixel_size = pixel
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	return sprite


## Fotograma de una hoja de personaje según hacia dónde mira y si anda.
static func walk_frame(facing: int, moving: bool, clock: float) -> int:
	return facing * 4 + (int(clock * 8.0) % 4 if moving else 0)


static func facing_from(direction: Vector2, current: int) -> int:
	if direction.is_zero_approx():
		return current
	if absf(direction.x) > absf(direction.y):
		return FACE_RIGHT if direction.x > 0.0 else FACE_LEFT
	return FACE_DOWN if direction.y > 0.0 else FACE_UP
