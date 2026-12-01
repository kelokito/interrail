class_name CityBuilder
## Convierte un CityMap en un mundo 3D: suelo, agua, casas, árboles y colisiones.

const BORDER := 9  # casillas de decorado alrededor del mapa
const WATER_LEVEL := -0.28
const TEXTURES := {".": "cesped", ",": "adoquin", "s": "arena", "=": "tablas"}


static func build(world: Node3D, map: CityMap, stop: Dictionary) -> void:
	var theme: Dictionary = stop.tema
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(stop.id)
	_ground(world, map, theme)
	Kit.water(world, Vector2(CityMap.WIDTH + BORDER * 2 + 30, CityMap.HEIGHT + BORDER * 2 + 30),
		Vector3(CityMap.WIDTH / 2.0, WATER_LEVEL, CityMap.HEIGHT / 2.0), Color(theme.agua as String))
	_objects(world, map, theme, rng)
	for letter: String in ["A", "B", "C", "D"]:
		for rect in map.rectangles(letter):
			_place(world, Landmarks.house(Vector2(rect.size), theme, rng), rect)
	for rect in map.rectangles("M"):
		_place(world, Landmarks.build(stop.monumento, Vector2(rect.size)), rect)
	for rect in map.rectangles("E"):
		_place(world, Landmarks.station(Vector2(rect.size)), rect)
	_limits(world)


static func _place(world: Node3D, node: Node3D, rect: Rect2i) -> void:
	node.position = CityMap.rect_center(rect)
	world.add_child(node)
	Kit.solid(world, Vector3(rect.size.x, 3, rect.size.y), CityMap.rect_center(rect))


static func _ground(world: Node3D, map: CityMap, theme: Dictionary) -> void:
	var colors := {
		".": Color(theme.cesped as String), ",": Color(theme.adoquin as String),
		"s": Color("#f2dfa8"), "=": Color("#b98a5a"),
	}
	var surfaces := {}
	for symbol: String in colors:
		surfaces[symbol] = SurfaceTool.new()
		surfaces[symbol].begin(Mesh.PRIMITIVE_TRIANGLES)
	var bank := SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)

	for y in range(-BORDER, CityMap.HEIGHT + BORDER):
		for x in range(-BORDER, CityMap.WIDTH + BORDER):
			var symbol := map.ground(x, y)
			if symbol == "~":
				continue
			_quad(surfaces[symbol], Vector3(x, 0, y), Vector3.RIGHT, Vector3.BACK, Vector3.UP)
			# Orilla visible cuando hay agua al sur, al este o al oeste.
			if map.ground(x, y + 1) == "~":
				_quad(bank, Vector3(x, 0, y + 1), Vector3.RIGHT, Vector3.DOWN * 0.5, Vector3.BACK)
			if map.ground(x + 1, y) == "~":
				_quad(bank, Vector3(x + 1, 0, y + 1), Vector3.FORWARD, Vector3.DOWN * 0.5, Vector3.RIGHT)
			if map.ground(x - 1, y) == "~":
				_quad(bank, Vector3(x, 0, y), Vector3.BACK, Vector3.DOWN * 0.5, Vector3.LEFT)
	for symbol: String in colors:
		Kit.mesh(world, surfaces[symbol].commit(), Vector3.ZERO, Kit.material(colors[symbol], TEXTURES[symbol]))
	Kit.mesh(world, bank.commit(), Vector3.ZERO, Kit.material(Color("#9a8a74"), "piedra"))


static func _quad(tool: SurfaceTool, origin: Vector3, right: Vector3, down: Vector3, normal: Vector3) -> void:
	for corner: Vector3 in [origin, origin + right, origin + right + down, origin, origin + right + down, origin + down]:
		tool.set_normal(normal)
		tool.add_vertex(corner)


static func _objects(world: Node3D, map: CityMap, theme: Dictionary, rng: RandomNumberGenerator) -> void:
	for y in range(-BORDER, CityMap.HEIGHT + BORDER):
		for x in range(-BORDER, CityMap.WIDTH + BORDER):
			var at := CityMap.center(Vector2i(x, y))
			var inside := x >= 0 and y >= 0 and x < CityMap.WIDTH and y < CityMap.HEIGHT
			if not inside:
				# Bosque alrededor, salvo al sur: taparía la vista.
				if map.ground(x, y) == "." and y < CityMap.HEIGHT and rng.randf() < 0.4:
					Kit.tree(world, at, theme.arboles, rng.randf())
				continue
			match map.at(x, y):
				"T":
					# En la fila más cercana a la cámara, un árbol taparía a los jugadores.
					if y == CityMap.HEIGHT - 1:
						Kit.bush(world, at, rng.randf())
					else:
						Kit.tree(world, at, theme.arboles, rng.randf())
					Kit.solid(world, Vector3(0.7, 2, 0.7), at)
				"f":
					for i in 4:
						var spot := at + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
						var petals: Color = [UI.RED, UI.MUSTARD, Color.WHITE][rng.randi() % 3]
						if theme.arboles == "cipres":
							petals = Color("#9a72d8")  # campos de lavanda
						Kit.box(world, Vector3(0.05, 0.22, 0.05), spot, Color("#4f8a4a"))
						Kit.box(world, Vector3(0.18, 0.14, 0.18), spot + Vector3(0, 0.2, 0), petals)
				"l":
					Kit.tube(world, 0.08, 0.06, 1.7, at, UI.INK, "", 6)
					Kit.ball(world, 0.18, at + Vector3(0, 1.8, 0), Color("#ffe9a3"))
					Kit.solid(world, Vector3(0.3, 2, 0.3), at)
				"b":
					Kit.box(world, Vector3(0.95, 0.12, 0.4), at + Vector3(0, 0.28, 0), Color("#a8703f"), "tablas")
					Kit.box(world, Vector3(0.95, 0.3, 0.08), at + Vector3(0, 0.45, -0.2), Color("#a8703f"), "tablas")
					for side: float in [-0.35, 0.35]:
						Kit.box(world, Vector3(0.1, 0.28, 0.35), at + Vector3(side, 0, 0), UI.INK)
					Kit.solid(world, Vector3(0.95, 1, 0.45), at)
				"v":
					var colors: Array[Color] = [UI.RED, UI.TEAL, UI.MUSTARD, Color.WHITE]
					var boat := Kit.boat(world, at + Vector3(0, WATER_LEVEL - 0.08, 0), colors[rng.randi() % 4])
					boat.rotation.y = rng.randf_range(-0.4, 0.4)
			if map.ground(x, y) == "~":
				Kit.solid(world, Vector3(1, 1, 1), at)


static func _limits(world: Node3D) -> void:
	var w := float(CityMap.WIDTH)
	var h := float(CityMap.HEIGHT)
	Kit.solid(world, Vector3(w + 2, 3, 1), Vector3(w / 2.0, 0, -0.5))
	Kit.solid(world, Vector3(w + 2, 3, 1), Vector3(w / 2.0, 0, h + 0.5))
	Kit.solid(world, Vector3(1, 3, h + 2), Vector3(-0.5, 0, h / 2.0))
	Kit.solid(world, Vector3(1, 3, h + 2), Vector3(w + 0.5, 0, h / 2.0))
