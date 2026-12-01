class_name Landmarks
## Versiones en miniatura de los monumentos, hechas con piezas de Kit.
##
## Todas se centran en el origen, con la base en y = 0, y ocupan como mucho
## `size` (ancho x fondo). Para añadir una: escribe una función y apúntala en
## build(); después usa ese nombre en "monumento" dentro de data/viaje.json.

const STONE := Color("#d9c7a3")
const GLASS := Color("#4f6f8f")


static func build(kind: String, size: Vector2) -> Node3D:
	var root := Node3D.new()
	match kind:
		"sagrada": _sagrada(root, size)
		"molino": _windmill(root)
		"atomium": _atomium(root)
		"viaducto": _viaduct(root, size)
		"catedral": _cathedral(root, size)
		"munster": _munster(root, size)
		"fortaleza": _fortress(root, size, Color("#f3efe4"), Color("#5f7a66"))
		"isla": _island(root, size)
		"san_marcos": _san_marcos(root, size)
		"fuerte": _fortress(root, size, Color("#e6d6b0"), Color("#d97a4a"))
		"palacio": _palace(root, size)
		_: push_warning("Monumento desconocido: %s" % kind)
	return root


## Casa con puerta, ventanas y tejado según el tema de la ciudad.
static func house(size: Vector2, theme: Dictionary, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var walls: Array = theme.muros
	var roofs: Array = theme.tejados
	var wall := Color(walls[rng.randi() % walls.size()] as String)
	var roof := Color(roofs[rng.randi() % roofs.size()] as String)
	var floors: int = maxi(1, int(theme.pisos) - (rng.randi() % 2 if theme.pisos > 1 else 0))
	var height := 0.5 + floors * 0.95
	var w := size.x - 0.12
	var d := size.y - 0.2
	Kit.box(root, Vector3(w, height, d), Vector3.ZERO, wall, "yeso")
	var front := d / 2.0

	var columns := maxi(2, int(size.x))
	for level in floors:
		for column in columns:
			var x := (column + 0.5) / columns * w - w / 2.0
			if level == 0 and column == columns / 2:
				Kit.box(root, Vector3(0.46, 0.85, 0.1), Vector3(x, 0, front), Color("#6b4632"), "tablas")
				continue
			var y := 0.35 + level * 0.95
			Kit.box(root, Vector3(0.44, 0.56, 0.06), Vector3(x, y, front), Color("#fff6e0"))
			Kit.box(root, Vector3(0.32, 0.44, 0.1), Vector3(x, y + 0.06, front), GLASS)

	if theme.get("entramado", false):
		var beam := Color("#6b4632")
		for level in floors + 1:
			Kit.box(root, Vector3(w + 0.02, 0.1, 0.08), Vector3(0, minf(0.2 + level * 0.95, height - 0.1), front), beam)
		for side: float in [-1.0, 1.0]:
			Kit.box(root, Vector3(0.1, height, 0.08), Vector3(side * (w / 2.0 - 0.04), 0, front), beam)

	match theme.tejado:
		"plano":
			Kit.box(root, Vector3(w + 0.1, 0.18, d + 0.1), Vector3(0, height, 0), roof, "tejas")
			Kit.box(root, Vector3(w * 0.4, 0.45, d * 0.4), Vector3(0, height + 0.18, -d * 0.1), wall, "yeso")
			Kit.box(root, Vector3(w * 0.9, 0.08, 0.3), Vector3(0, 1.18, front + 0.1), Color("#4b4f5c"))
		"escalonado":
			Kit.gable_roof(root, Vector3(w, 0.9, d - 0.15), Vector3(0, height, -0.08), roof)
			for i in 4:
				Kit.box(root, Vector3(w * (1.0 - i * 0.24), 0.27, 0.2), Vector3(0, height + i * 0.27, front - 0.1),
					wall if i < 3 else wall.lightened(0.35))
		"cuatro_aguas":
			Kit.hip_roof(root, Vector3(w + 0.3, 1.1, d + 0.3), Vector3(0, height, 0), roof)
		_:
			var gable_front := size.x <= 3.0
			Kit.gable_roof(root, Vector3(w + 0.2, 1.15, d + 0.25), Vector3(0, height, 0), roof, "tejas", gable_front)
			if gable_front:
				Kit.gable_roof(root, Vector3(w - 0.15, 0.9, 0.1), Vector3(0, height, front + 0.12), wall, "yeso")
			Kit.box(root, Vector3(0.3, 0.75, 0.3), Vector3(w * 0.28, height + 0.45, -d * 0.2), Color("#8a5a48"))
	return root


static func station(size: Vector2) -> Node3D:
	var root := Node3D.new()
	var w := size.x - 0.2
	var d := size.y - 0.3
	var front := d / 2.0
	Kit.box(root, Vector3(w, 1.5, d), Vector3.ZERO, Color("#f4ead2"), "piedra")
	Kit.box(root, Vector3(w + 0.2, 0.16, d + 0.5), Vector3(0, 1.5, 0.15), UI.TEAL)
	Kit.gable_roof(root, Vector3(w * 0.5, 0.9, d * 0.9), Vector3(0, 1.66, 0), UI.RED)
	Kit.box(root, Vector3(1.0, 1.1, 0.1), Vector3(0, 0, front), UI.INK)
	for side: float in [-1.0, 1.0]:
		Kit.box(root, Vector3(0.8, 0.6, 0.1), Vector3(side * w * 0.33, 0.5, front), GLASS)
	var clock := Kit.tube(root, 0.28, 0.28, 0.08, Vector3.ZERO, Color.WHITE, "", 12)
	clock.rotation_degrees.x = 90
	clock.position = Vector3(0, 2.0, d * 0.45 + 0.04)
	Kit.box(root, Vector3(0.04, 0.18, 0.04), Vector3(0, 2.0, d * 0.45 + 0.1), UI.INK)
	Kit.box(root, Vector3(0.13, 0.04, 0.04), Vector3(0.05, 1.98, d * 0.45 + 0.1), UI.INK)
	return root


static func _spire(root: Node3D, at: Vector3, height: float, radius: float, color: Color, tip: Color) -> void:
	Kit.tube(root, radius, radius * 0.85, height * 0.45, at, color, "piedra")
	Kit.tube(root, radius * 0.85, radius * 0.2, height * 0.55, at + Vector3(0, height * 0.45, 0), color, "piedra")
	Kit.ball(root, radius * 0.4, at + Vector3(0, height + radius * 0.2, 0), tip)


static func _sagrada(root: Node3D, size: Vector2) -> void:
	var front := size.y / 2.0 - 0.3
	Kit.box(root, Vector3(size.x - 1.2, 2.0, size.y - 1.0), Vector3(0, 0, -0.2), STONE, "piedra")
	for i in 4:
		var x := -1.65 + i * 1.1
		_spire(root, Vector3(x, 0, front - 0.25), 5.0 if i in [1, 2] else 4.3, 0.44, STONE,
			[UI.RED, UI.MUSTARD, UI.TEAL, UI.MUSTARD][i])
	_spire(root, Vector3(0, 0, -0.5), 6.2, 0.6, STONE.lightened(0.12), UI.MUSTARD)
	for side: float in [-1.0, 1.0]:
		_spire(root, Vector3(side * 2.9, 0, -0.4), 3.4, 0.36, STONE.darkened(0.06), UI.RED)
	for i in 3:
		Kit.gable_roof(root, Vector3(0.95, 1.7 if i == 1 else 1.3, 0.4), Vector3((i - 1) * 1.1, 0, front + 0.05),
			STONE.darkened(0.18), "piedra")
	Kit.ball(root, 0.2, Vector3(0, 2.3, front + 0.2), UI.TEAL)


static func _windmill(root: Node3D) -> void:
	Kit.tube(root, 1.5, 1.35, 0.9, Vector3.ZERO, Color("#8c4a3c"), "piedra")
	Kit.tube(root, 1.75, 1.75, 0.12, Vector3(0, 0.9, 0), Color("#f4ead2"), "tablas")
	Kit.tube(root, 1.15, 0.75, 2.4, Vector3(0, 1.0, 0), Color("#4f6b4a"), "tejas")
	Kit.tube(root, 0.9, 0.25, 0.8, Vector3(0, 3.4, 0), Color("#6b4632"), "tejas")
	Kit.box(root, Vector3(0.5, 0.8, 0.1), Vector3(0, 0, 1.45), Color("#f4ead2"), "tablas")
	var hub := Node3D.new()
	hub.position = Vector3(0, 3.45, 1.25)
	hub.add_to_group("spin")
	root.add_child(hub)
	Kit.ball(hub, 0.18, Vector3.ZERO, UI.INK)
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.z = i * PI / 2.0
		hub.add_child(arm)
		Kit.box(arm, Vector3(0.1, 2.1, 0.08), Vector3.ZERO, Color("#6b4632"))
		Kit.box(arm, Vector3(0.46, 1.6, 0.04), Vector3(0.26, 0.45, 0), Color("#fff6e0"), "tablas")


## Cubo apoyado en un vértice: ocho esferas en las esquinas y una en el centro.
static func _atomium(root: Node3D) -> void:
	var steel := Color("#c9d3e0")
	var center := Vector3(0, 3.1, 0)
	var turn := Basis(Quaternion(Vector3.ONE.normalized(), Vector3.UP)).rotated(Vector3.UP, 0.3)
	var corners: Array[Vector3] = []
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				corners.append(turn * (Vector3(x, y, z) * 1.45))
	for i in corners.size():
		Kit.ball(root, 0.52, center + corners[i], steel)
		Kit.rod(root, center, center + corners[i], 0.09, steel.darkened(0.2))
		for j in range(i + 1, corners.size()):
			if absf(corners[i].distance_to(corners[j]) - 2.9) < 0.01:
				Kit.rod(root, center + corners[i], center + corners[j], 0.09, steel.darkened(0.2))
	Kit.ball(root, 0.56, center, steel.lightened(0.15))
	Kit.tube(root, 1.1, 0.9, 0.3, Vector3.ZERO, Color("#8f98a8"), "piedra", 12)
	for i in 3:
		var angle := TAU * i / 3.0 + 0.5
		Kit.rod(root, Vector3(cos(angle) * 1.8, 0, sin(angle) * 1.3), center + Vector3(0, -1.3, 0), 0.08, steel.darkened(0.3))


static func _viaduct(root: Node3D, size: Vector2) -> void:
	var stone := Color("#cdb88e")
	var spans := 5
	var step := (size.x - 0.8) / spans
	for i in spans + 1:
		var x := -size.x / 2.0 + 0.4 + i * step
		Kit.box(root, Vector3(0.65, 2.7, 1.2), Vector3(x, 0, 0.3), stone, "piedra")
	for i in spans:
		var x := -size.x / 2.0 + 0.4 + (i + 0.5) * step
		Kit.arch(root, (step - 0.5) / 2.0, 1.0, Vector3(x, 1.5, 0.3), stone.darkened(0.12), 0.3)
	Kit.box(root, Vector3(size.x, 0.45, 1.5), Vector3(0, 2.65, 0.3), stone, "piedra")
	for side: float in [-1.0, 1.0]:
		Kit.box(root, Vector3(size.x, 0.28, 0.12), Vector3(0, 3.1, 0.3 + side * 0.7), stone.lightened(0.15))
	# Torre de la muralla, al fondo.
	Kit.tube(root, 0.8, 0.75, 4.0, Vector3(size.x * 0.3, 0, -0.9), stone.darkened(0.08), "piedra", 10)
	Kit.tube(root, 0.95, 0.0, 1.5, Vector3(size.x * 0.3, 4.0, -0.9), Color("#3d4558"), "tejas", 10)


static func _church_body(root: Node3D, size: Vector3, at: Vector3, color: Color, roof: Color, texture: String) -> void:
	Kit.box(root, size, at, color, "piedra")
	Kit.gable_roof(root, Vector3(size.x + 0.15, size.x * 0.5, size.z), at + Vector3(0, size.y, 0), roof, texture)


## Catedral de Estrasburgo: dos cuerpos iguales, pero solo una aguja.
static func _cathedral(root: Node3D, size: Vector2) -> void:
	var stone := Color("#c98a72")
	var front := size.y / 2.0 - 0.5
	_church_body(root, Vector3(2.6, 2.6, size.y - 1.0), Vector3(0, 0, -0.3), stone, Color("#6f8f7a"), "tejas")
	for side: float in [-1.0, 1.0]:
		Kit.box(root, Vector3(1.4, 4.3, 1.4), Vector3(side * 1.3, 0, front - 0.4), stone, "piedra")
		Kit.box(root, Vector3(0.4, 1.3, 0.1), Vector3(side * 1.3, 2.6, front + 0.3), GLASS)
		Kit.gable_roof(root, Vector3(0.8, 1.1, 0.2), Vector3(side * 1.3, 0, front + 0.35), stone.darkened(0.25), "")
	Kit.box(root, Vector3(1.3, 3.6, 1.2), Vector3(0, 0, front - 0.4), stone.lightened(0.06), "piedra")
	var rose := Kit.tube(root, 0.48, 0.48, 0.1, Vector3.ZERO, Color("#5b5fa8"), "", 12)
	rose.rotation_degrees.x = 90
	rose.position = Vector3(0, 2.4, front + 0.24)
	Kit.gable_roof(root, Vector3(1.1, 1.5, 0.2), Vector3(0, 0, front + 0.3), stone.darkened(0.3), "")
	Kit.tube(root, 0.6, 0.5, 1.0, Vector3(-1.3, 4.3, front - 0.4), stone.lightened(0.1), "piedra")
	Kit.tube(root, 0.5, 0.0, 2.2, Vector3(-1.3, 5.3, front - 0.4), stone.lightened(0.1), "piedra")


## Catedral de Basilea: arenisca roja, dos torres finas y tejas de colores.
static func _munster(root: Node3D, size: Vector2) -> void:
	var stone := Color("#b5564a")
	var front := size.y / 2.0 - 0.4
	Kit.box(root, Vector3(size.x - 1.6, 1.9, size.y - 1.2), Vector3(0.4, 0, -0.2), stone, "piedra")
	Kit.gable_roof(root, Vector3(size.x - 1.4, 1.5, size.y - 1.0), Vector3(0.4, 1.9, -0.2), Color.WHITE, "rombos", false)
	for side: float in [-1.0, 1.0]:
		var x := -1.2 + side * 1.1
		Kit.box(root, Vector3(1.0, 3.6, 1.0), Vector3(x, 0, front - 0.4), stone.lightened(0.05), "piedra")
		Kit.box(root, Vector3(0.3, 0.8, 0.1), Vector3(x, 2.4, front + 0.1), GLASS)
		Kit.tube(root, 0.6, 0.0, 2.2, Vector3(x, 3.6, front - 0.4), stone.darkened(0.1), "piedra", 6)
	Kit.box(root, Vector3(1.2, 2.6, 0.8), Vector3(-1.2, 0, front - 0.4), stone, "piedra")
	Kit.gable_roof(root, Vector3(0.9, 1.4, 0.2), Vector3(-1.2, 0, front + 0.05), Color("#6b3029"), "")
	for i in 3:
		Kit.box(root, Vector3(0.36, 0.9, 0.1), Vector3(0.6 + i * 0.85, 0.5, size.y / 2.0 - 0.8), GLASS)


## Fortaleza sobre una colina (Salzburgo y Hvar).
static func _fortress(root: Node3D, size: Vector2, wall: Color, roof: Color) -> void:
	for i in 3:
		var hill := Kit.tube(root, 0.5, 0.42, 1.0, Vector3.ZERO, Color("#6f9e58").lightened(i * 0.06), "cesped", 10)
		hill.scale = Vector3(size.x * (1.0 - i * 0.18), 0.75, size.y * (1.0 - i * 0.16))
		hill.position.y = 0.375 + i * 0.75
	var top := 2.2
	Kit.box(root, Vector3(size.x * 0.5, 1.0, size.y * 0.42), Vector3(0, top, 0), wall, "piedra")
	for i in 7:
		Kit.box(root, Vector3(0.28, 0.25, 0.2),
			Vector3((i - 3) * size.x * 0.078, top + 1.0, size.y * 0.21 - 0.1), wall)
	Kit.box(root, Vector3(size.x * 0.22, 1.9, 1.0), Vector3(0, top, -0.2), wall.lightened(0.1), "piedra")
	Kit.hip_roof(root, Vector3(size.x * 0.22 + 0.3, 0.8, 1.3), Vector3(0, top + 1.9, -0.2), roof)
	for side: float in [-1.0, 1.0]:
		Kit.tube(root, 0.55, 0.5, 1.7, Vector3(side * size.x * 0.25, top, 0.1), wall, "piedra", 8)
		Kit.tube(root, 0.65, 0.0, 0.85, Vector3(side * size.x * 0.25, top + 1.7, 0.1), roof, "tejas", 8)
		Kit.box(root, Vector3(0.25, 0.35, 0.1), Vector3(side * 0.6, top + 1.15, 0.28), GLASS)


## Isla del lago de Bled con su iglesia.
static func _island(root: Node3D, size: Vector2) -> void:
	var ground := Kit.tube(root, 0.5, 0.4, 1.0, Vector3.ZERO, Color("#63a85a"), "cesped", 12)
	ground.scale = Vector3(size.x * 0.95, 0.9, size.y * 0.95)
	ground.position.y = 0.1
	var top := 0.55
	_church_body(root, Vector3(1.4, 1.2, 1.7), Vector3(0.5, top, -0.2), Color("#fbf6ea"), Color("#8a5a3f"), "tejas")
	Kit.box(root, Vector3(0.75, 2.6, 0.75), Vector3(-0.8, top, -0.2), Color("#fbf6ea"), "piedra")
	Kit.box(root, Vector3(0.25, 0.4, 0.1), Vector3(-0.8, top + 1.9, 0.18), GLASS)
	Kit.hip_roof(root, Vector3(0.95, 0.5, 0.95), Vector3(-0.8, top + 2.6, -0.2), Color("#5a4038"))
	Kit.tube(root, 0.14, 0.0, 0.9, Vector3(-0.8, top + 3.0, -0.2), Color("#5a4038"), "", 6)
	for i in 5:  # la escalinata
		Kit.box(root, Vector3(0.8, 0.14, 0.3), Vector3(0, 0.45 - i * 0.11, 0.95 + i * 0.22), Color("#e6dcc4"))
	for spot: Vector2 in [Vector2(-2.1, -0.4), Vector2(-1.6, 0.6), Vector2(1.9, -0.5), Vector2(1.8, 0.5), Vector2(0.2, -1.1)]:
		Kit.tree(root, Vector3(spot.x, 0.4, spot.y), "redondo", 0.0).scale *= 0.75


static func _san_marcos(root: Node3D, size: Vector2) -> void:
	var wall := Color("#f3ead6")
	var front := size.y / 2.0 - 0.5
	Kit.box(root, Vector3(size.x - 2.2, 1.9, size.y - 1.2), Vector3(0.5, 0, -0.1), wall, "yeso")
	Kit.gable_roof(root, Vector3(size.x - 1.9, 2.0, size.y - 0.9), Vector3(0.5, 1.9, -0.1), Color.WHITE, "rombos", false)
	# Los dos escudos, simplificados, sobre la vertiente que mira a la cámara.
	for side: float in [-1.0, 1.0]:
		var shield := Node3D.new()
		shield.position = Vector3(0.5 + side * 1.0, 2.85, -0.1 + (size.y - 0.9) * 0.25 + 0.06)
		shield.rotation.x = -atan2((size.y - 0.9) / 2.0, 2.0)
		root.add_child(shield)
		Kit.box(shield, Vector3(0.95, 1.0, 0.1), Vector3(0, -0.5, 0), UI.RED if side < 0 else Color("#3f6fb5"))
		Kit.box(shield, Vector3(0.4, 0.45, 0.14), Vector3(0, -0.2, 0), Color.WHITE)
	var tower := -size.x / 2.0 + 1.0
	Kit.box(root, Vector3(1.1, 3.8, 1.1), Vector3(tower, 0, front - 0.4), wall, "yeso")
	Kit.box(root, Vector3(0.35, 0.7, 0.1), Vector3(tower, 2.7, front + 0.15), GLASS)
	Kit.ball(root, 0.55, Vector3(tower, 3.95, front - 0.4), Color("#5f8f84"))
	Kit.tube(root, 0.2, 0.0, 1.1, Vector3(tower, 4.3, front - 0.4), Color("#5f8f84"), "", 6)
	Kit.box(root, Vector3(0.8, 1.2, 0.1), Vector3(0.5, 0, size.y / 2.0 - 0.7), Color("#6b4632"), "tablas")
	for side: float in [-1.0, 1.0]:
		Kit.box(root, Vector3(0.4, 1.0, 0.1), Vector3(0.5 + side * 1.4, 0.5, size.y / 2.0 - 0.7), GLASS)


## Palacio de Diocleciano: muralla, peristilo con columnas y campanario.
static func _palace(root: Node3D, size: Vector2) -> void:
	var stone := Color("#eee0bf")
	var front := size.y / 2.0 - 0.6
	Kit.box(root, Vector3(size.x - 0.6, 2.1, size.y - 1.6), Vector3(0, 0, -0.5), stone.darkened(0.08), "piedra")
	for side: float in [-1.0, 1.0]:
		var x := side * (size.x / 2.0 - 0.8)
		Kit.box(root, Vector3(1.4, 3.0, 1.8), Vector3(x, 0, -0.3), stone, "piedra")
		Kit.hip_roof(root, Vector3(1.7, 0.7, 2.1), Vector3(x, 3.0, -0.3), Color("#cf7145"))
	for i in 8:
		var x := (i - 3.5) * 1.45
		Kit.tube(root, 0.17, 0.15, 1.7, Vector3(x, 0, front), stone.lightened(0.3), "", 8)
		Kit.box(root, Vector3(0.45, 0.16, 0.45), Vector3(x, 1.7, front), stone.lightened(0.2))
		if i < 7:
			Kit.arch(root, 0.6, 0.3, Vector3(x + 0.72, 1.8, front), stone.lightened(0.15), 0.2)
	Kit.gable_roof(root, Vector3(3.2, 0.9, 0.5), Vector3(0, 2.6, front), stone.lightened(0.15), "piedra")
	for i in 4:  # campanario de San Domnius
		var width := 1.6 - i * 0.2
		Kit.box(root, Vector3(width, 1.25, width), Vector3(3.2, 1.6 + i * 1.25, -0.9), stone.lightened(0.05 * i), "piedra")
		for side: float in [-1.0, 1.0]:
			Kit.box(root, Vector3(0.28, 0.75, 0.1), Vector3(3.2 + side * 0.28, 1.85 + i * 1.25, -0.9 + width / 2.0), GLASS)
	Kit.hip_roof(root, Vector3(1.2, 1.2, 1.2), Vector3(3.2, 6.6, -0.9), Color("#cf7145"))
