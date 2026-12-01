class_name PixelView
extends SubViewportContainer
## Vista "2.5D": dibuja un mundo 3D a baja resolución y lo amplía sin suavizar.
## La interfaz va por encima, a resolución completa, para que se lea bien.

## Tamaño de cada píxel del mundo. 1 = sin efecto, 3 = más retro.
const PIXEL_SIZE := 2
const PITCH := -37.0
## Lente cerrada: casi sin fuga, para que nada se incline en los bordes.
const LENS := 18.0
## Las distancias de look() se expresan como si la lente fuera de 32 grados,
## así se puede cambiar `camera.fov` sin que cambie el encuadre.
const REFERENCE_LENS := 32.0

var world: Node3D
var camera: Camera3D
var environment: Environment

var _sun: DirectionalLight3D


func _init() -> void:
	stretch = true
	stretch_shrink = PIXEL_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.handle_input_locally = false
	viewport.positional_shadow_atlas_size = 0
	add_child(viewport)
	world = Node3D.new()
	viewport.add_child(world)

	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#a9dcef")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#c9d4f0")
	environment.ambient_light_energy = 0.42
	var holder := WorldEnvironment.new()
	holder.environment = environment
	world.add_child(holder)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, -38, 0)
	_sun.light_color = Color("#fff1d6")
	_sun.light_energy = 0.62
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	world.add_child(_sun)

	camera = Camera3D.new()
	camera.fov = LENS
	camera.far = 250.0
	world.add_child(camera)


## Coloca la cámara mirando a `target`. Más `distance`, más campo de visión.
func look(target: Vector3, distance: float, pitch := PITCH) -> void:
	camera.rotation_degrees = Vector3(pitch, 0, 0)
	var real := distance * tan(deg_to_rad(REFERENCE_LENS / 2.0)) / tan(deg_to_rad(camera.fov / 2.0))
	camera.position = target + camera.basis.z * real
	_sun.directional_shadow_max_distance = real + 22.0


## Convierte un punto del mundo en coordenadas de la interfaz.
func to_screen(point: Vector3) -> Vector2:
	return camera.unproject_position(point) * stretch_shrink


func is_visible_point(point: Vector3) -> bool:
	return not camera.is_position_behind(point)
