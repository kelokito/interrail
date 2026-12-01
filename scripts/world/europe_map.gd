class_name EuropeMap
extends Control
## Mapa general de la ruta: Europa en relieve, con las paradas y los trayectos.

signal travel_finished

const SCALE := 1.6
const LAND := 0.35
const DASH := 0.34

var view: PixelView

var _labels := {}  # índice de parada -> Label
var _vehicle: Node3D
var _vehicle_kind := ""
var _path: Array[Dictionary] = []
var _path_length := 0.0
var _time := -1.0
var _duration := 1.0
var _focus := Vector3.ZERO
var _distance := 30.0
var _drift := false


## `current` es la parada actual; con -1 no se marca ninguna.
func setup(current: int) -> EuropeMap:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view = PixelView.new()
	add_child(view)
	view.environment.background_color = Color("#4796bd")
	Kit.water(view.world, Vector2(150, 110), Vector3.ZERO, Color("#4796bd"))
	_land(EuropeShapes.MAINLAND)
	for island in EuropeShapes.ISLANDS:
		_land(island)
	_draw_route(current)
	return self


static func project(lat: float, lon: float) -> Vector3:
	return Vector3((lon - 8.0) * 0.68, 0, 47.0 - lat) * SCALE + Vector3(0, LAND, 0)


## Punto del mapa de una parada. "dibujo" lo separa de otra demasiado cercana.
static func place(point: Dictionary) -> Vector3:
	var shown: Dictionary = point.get("dibujo", point)
	return project(shown.lat, shown.lon)


## Encuadra toda la ruta. Con `drift` la cámara se mueve despacio (menú).
func show_route(offset := Vector3.ZERO, distance := 33.0, drift := false) -> void:
	_focus = project(46.6, 9.8) + offset
	_distance = distance
	_drift = drift
	view.look(_focus, _distance, -55.0)


func travel(from_index: int, seconds: float) -> void:
	_path = leg(from_index)
	_path_length = 0.0
	for section in _path:
		_path_length += section.length
	_duration = seconds
	_time = 0.0
	_move_vehicle(0.0)
	view.look(_focus, _distance)


## Tramos dibujables de un trayecto: [{kind, points, length}]
static func leg(from_index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var from: Dictionary = Game.stops[from_index]
	var destination: Dictionary = Game.stops[from_index + 1]
	for section: Dictionary in Game.stops[from_index].get("salida", [{"medio": "tren"}]):
		var to: Dictionary = section.get("hasta", destination)
		var a := place(from)
		var b := place(to)
		var bend := (b - a).cross(Vector3.UP) * 0.1
		var flying: bool = section.medio == "avion"
		var points := PackedVector3Array()
		var length := 0.0
		for i in 33:
			var t := i / 32.0
			var point := a.lerp(b, t) + bend * sin(PI * t)
			point.y += (2.4 * sin(PI * t)) if flying else 0.06
			if i > 0:
				length += points[i - 1].distance_to(point)
			points.append(point)
		result.append({"kind": section.medio, "points": points, "length": maxf(length, 0.01)})
		from = to
	return result


func _process(delta: float) -> void:
	if _time >= 0.0:
		_time += delta
		_move_vehicle(clampf(_time / _duration, 0.0, 1.0))
		view.look(_focus, _distance)
		if _time >= _duration:
			_time = -1.0
			travel_finished.emit()
	elif _drift:
		var clock := Time.get_ticks_msec() / 1000.0
		view.look(_focus + Vector3(sin(clock * 0.12) * 1.5, 0, cos(clock * 0.09)), _distance, -50.0)
	for index: int in _labels:
		var label: Label = _labels[index]
		var point := place(Game.stops[index]) + Vector3(0, 0.95, 0)
		label.visible = view.is_visible_point(point)
		label.position = view.to_screen(point) - Vector2(label.size.x / 2.0, label.size.y)


func _land(flat: Array) -> void:
	var outline := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		var point := project(flat[i + 1], flat[i])
		outline.append(Vector2(point.x, point.z))
	var triangles := Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty():
		push_warning("No se puede dibujar un trozo del mapa: las líneas de su costa se cruzan.")
		return
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in triangles:
		top.set_normal(Vector3.UP)
		top.add_vertex(Vector3(outline[index].x, LAND, outline[index].y))
	var cliff := SurfaceTool.new()
	cliff.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var side := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
		for corner: Vector3 in [Vector3(a.x, LAND, a.y), Vector3(b.x, LAND, b.y), Vector3(b.x, 0, b.y),
				Vector3(a.x, LAND, a.y), Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y)]:
			cliff.set_normal(side)
			cliff.add_vertex(corner)
	# Los contornos pueden ir en cualquier sentido, así que se dibujan las dos
	# caras. El borde no lleva luz: hace de línea de costa.
	var grass: StandardMaterial3D = Kit.material(Color("#8cbf6c"), "cesped").duplicate()
	grass.cull_mode = BaseMaterial3D.CULL_DISABLED
	Kit.mesh(view.world, top.commit(), Vector3.ZERO, grass)
	var sand: StandardMaterial3D = Kit.material(Color("#d8c08a")).duplicate()
	sand.cull_mode = BaseMaterial3D.CULL_DISABLED
	sand.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Kit.mesh(view.world, cliff.commit(), Vector3.ZERO, sand)


func _draw_route(current: int) -> void:
	var last := Game.stops.size() - 1
	for i in last:
		var color := UI.RED if i < current else Color("#fff6e0")
		for section in leg(i):
			var points: PackedVector3Array = section.points
			var walked := 0.0
			for p in range(1, points.size()):
				walked += points[p - 1].distance_to(points[p])
				if walked >= DASH:
					walked = 0.0
					var dash := Kit.box(view.world, Vector3(0.09, 0.05, 0.2), Vector3.ZERO, color)
					dash.look_at_from_position(points[p], points[p] + (points[p] - points[p - 1]))
	for i in Game.stops.size():
		# La vuelta comparte chincheta con la salida.
		if i == last and Game.stops[i].nombre == Game.stops[0].nombre:
			continue
		var here := i == current or (current == last and i == 0)
		var color := UI.MUSTARD if here else (UI.RED if i < current else Color("#fff6e0"))
		var at := place(Game.stops[i])
		Kit.tube(view.world, 0.05, 0.05, 0.5, at, UI.INK, "", 6)
		Kit.ball(view.world, 0.27 if here else 0.19, at + Vector3(0, 0.6, 0), color)
		var label := UI.label(Game.stops[i].nombre, 18, UI.INK)
		label.add_theme_color_override("font_outline_color", UI.PAPER)
		label.add_theme_constant_override("outline_size", 8)
		add_child(label)
		_labels[i] = label


func _move_vehicle(progress: float) -> void:
	var eased := smoothstep(0.0, 1.0, progress)
	var remaining := eased * _path_length
	var section := _path[0]
	for candidate in _path:
		section = candidate
		if remaining <= candidate.length:
			break
		remaining -= candidate.length
	var points: PackedVector3Array = section.points
	var exact := clampf(remaining / section.length, 0.0, 1.0) * (points.size() - 1)
	var index := mini(int(exact), points.size() - 2)
	var at := points[index].lerp(points[index + 1], exact - index)
	if _vehicle_kind != section.kind:
		_vehicle_kind = section.kind
		if _vehicle != null:
			_vehicle.queue_free()
		_vehicle = build_vehicle(_vehicle_kind)
		view.world.add_child(_vehicle)
	_vehicle.look_at_from_position(at, at + (points[index + 1] - points[index]))
	_focus = at
	_distance = lerpf(9.0, 15.0, sin(PI * progress))


## Vehículo en miniatura que avanza hacia -Z.
static func build_vehicle(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"ferry":
			Kit.box(root, Vector3(0.42, 0.2, 1.1), Vector3.ZERO, Color.WHITE)
			Kit.box(root, Vector3(0.44, 0.08, 1.12), Vector3.ZERO, Color("#3f6fb5"))
			Kit.box(root, Vector3(0.32, 0.2, 0.6), Vector3(0, 0.2, 0.1), Color("#f4ead2"))
			Kit.tube(root, 0.07, 0.07, 0.25, Vector3(0, 0.4, 0.2), UI.RED)
		"avion":
			Kit.box(root, Vector3(0.2, 0.2, 1.1), Vector3.ZERO, Color.WHITE)
			Kit.box(root, Vector3(1.2, 0.05, 0.28), Vector3(0, 0.08, 0), Color("#d7e3f0"))
			Kit.box(root, Vector3(0.5, 0.05, 0.16), Vector3(0, 0.14, 0.5), Color("#d7e3f0"))
			Kit.box(root, Vector3(0.05, 0.28, 0.2), Vector3(0, 0.18, 0.48), UI.RED)
		"bus":
			Kit.box(root, Vector3(0.34, 0.36, 0.9), Vector3(0, 0.06, 0), UI.MUSTARD)
			Kit.box(root, Vector3(0.36, 0.13, 0.75), Vector3(0, 0.24, 0), Landmarks.GLASS)
		_:
			for i in 3:
				var z := i * 0.56
				Kit.box(root, Vector3(0.3, 0.32, 0.5), Vector3(0, 0.07, z), UI.TEAL if i > 0 else UI.RED)
				Kit.box(root, Vector3(0.32, 0.12, 0.36), Vector3(0, 0.21, z), Color("#e6f4ff"))
				Kit.box(root, Vector3(0.24, 0.08, 0.4), Vector3(0, 0, z), UI.INK)
	return root
