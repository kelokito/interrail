class_name Kit
## Piezas 3D sencillas para construir edificios, barcos y decorados con código.

static var _materials := {}
static var _water: ShaderMaterial


## Material mate, con textura opcional de assets/textures teñida de `color`.
## La textura se proyecta según la posición, así que no hay que preparar UVs.
static func material(color: Color, texture := "") -> StandardMaterial3D:
	var key := color.to_html() + texture
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 1.0
		mat.metallic_specular = 0.0
		if texture != "":
			mat.albedo_texture = load("res://assets/textures/%s.png" % texture)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_triplanar_sharpness = 20.0
			mat.uv1_scale = Vector3.ONE * 0.5
		_materials[key] = mat
	return _materials[key]


static func mesh(parent: Node, shape: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


## Las piezas se colocan por el centro de su base (`at.y` es el suelo).
static func box(parent: Node, size: Vector3, at: Vector3, color: Color, texture := "") -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, at + Vector3(0, size.y / 2.0, 0), material(color, texture))


## Cilindro, o cono si `top` es 0. Con pocos `sides` sirve para torres y tejados.
static func tube(parent: Node, bottom: float, top: float, height: float, at: Vector3,
		color: Color, texture := "", sides := 8) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 1
	return mesh(parent, shape, at + Vector3(0, height / 2.0, 0), material(color, texture))


## Tejado a cuatro aguas sobre una planta de `size.x` x `size.z`.
static func hip_roof(parent: Node, size: Vector3, at: Vector3, color: Color, texture := "tejas") -> MeshInstance3D:
	var node := tube(parent, sqrt(0.5), 0.0, 1.0, Vector3.ZERO, color, texture, 4)
	# Un cono de 4 lados es una pirámide girada 45 grados: se gira y luego se escala.
	node.transform = Transform3D(
		Basis.from_scale(size) * Basis(Vector3.UP, PI / 4.0), at + Vector3(0, size.y / 2.0, 0))
	return node


## Tejado a dos aguas. Con `front` el triángulo mira a la cámara.
static func gable_roof(parent: Node, size: Vector3, at: Vector3, color: Color,
		texture := "tejas", front := true) -> MeshInstance3D:
	var shape := PrismMesh.new()
	shape.size = size if front else Vector3(size.z, size.y, size.x)
	var node := mesh(parent, shape, at + Vector3(0, size.y / 2.0, 0), material(color, texture))
	if not front:
		node.rotation_degrees.y = 90
	return node


static func ball(parent: Node, radius: float, center: Vector3, color: Color, texture := "") -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 10
	shape.rings = 6
	return mesh(parent, shape, center, material(color, texture))


## Barra redonda entre dos puntos.
static func rod(parent: Node, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var node := tube(parent, radius, radius, from.distance_to(to), Vector3.ZERO, color, "", 6)
	node.position = (from + to) / 2.0
	var up := (to - from).normalized()
	if absf(up.dot(Vector3.UP)) < 0.999:
		node.basis = Basis(Quaternion(Vector3.UP, up))


## Arco de medio punto mirando a la cámara, hecho con dovelas.
static func arch(parent: Node, radius: float, depth: float, at: Vector3, color: Color, thick := 0.25) -> void:
	for i in 7:
		var angle := PI * (i + 0.5) / 7.0
		var block := box(parent, Vector3(thick, radius * 0.5, depth), Vector3.ZERO, color)
		block.position = at + Vector3(cos(angle), sin(angle), 0) * radius
		block.rotation.z = angle


static func tree(parent: Node, at: Vector3, kind: String, variation := 0.5) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.scale = Vector3.ONE * (0.85 + variation * 0.35)
	parent.add_child(root)
	var trunk := Color("#7a5238")
	match kind:
		"pino":
			tube(root, 0.12, 0.1, 0.5, Vector3.ZERO, trunk)
			for i in 3:
				tube(root, 0.62 - i * 0.14, 0.0, 0.85, Vector3(0, 0.4 + i * 0.5, 0),
					Color("#2f7a55").lightened(i * 0.07), "cesped", 7)
		"palmera":
			tube(root, 0.14, 0.09, 1.9, Vector3.ZERO, Color("#a07a50"), "tablas", 6)
			for i in 7:
				var angle := TAU * i / 7.0
				var leaf := box(root, Vector3(0.85, 0.06, 0.24), Vector3.ZERO, Color("#4f9e4a"))
				leaf.position = Vector3(cos(angle) * 0.4, 1.88, -sin(angle) * 0.4)
				leaf.basis = Basis(Vector3.UP, angle) * Basis(Vector3.BACK, -0.45)
		"cipres":
			tube(root, 0.1, 0.1, 0.3, Vector3.ZERO, trunk)
			tube(root, 0.36, 0.0, 2.1, Vector3(0, 0.25, 0), Color("#3f7348"), "cesped", 7)
		_:
			tube(root, 0.13, 0.1, 0.7, Vector3.ZERO, trunk)
			ball(root, 0.58, Vector3(0, 1.1, 0), Color("#4c9a4f"), "cesped")
			ball(root, 0.4, Vector3(0.22, 1.5, 0.08), Color("#60ad57"), "cesped")
	return root


static func bush(parent: Node, at: Vector3, variation := 0.5) -> void:
	ball(parent, 0.36 + variation * 0.1, at + Vector3(-0.12, 0.15, 0), Color("#4c9a4f"), "cesped")
	ball(parent, 0.28, at + Vector3(0.28, 0.15, 0.05), Color("#60ad57"), "cesped")


static func boat(parent: Node, at: Vector3, color: Color) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	box(root, Vector3(1.3, 0.28, 0.6), Vector3.ZERO, color)
	# La proa es un prisma tumbado: su punta (Y) pasa a mirar hacia +X.
	var bow := gable_roof(root, Vector3(0.6, 0.5, 0.28), Vector3.ZERO, color, "")
	bow.transform = Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(0.9, 0.14, 0))
	box(root, Vector3(1.0, 0.06, 0.4), Vector3(0, 0.26, 0), Color("#c79a62"), "tablas")
	return root


static func water_material(color: Color) -> ShaderMaterial:
	if _water == null:
		_water = ShaderMaterial.new()
		_water.shader = load("res://scripts/world/water.gdshader")
	var mat: ShaderMaterial = _water.duplicate()
	mat.set_shader_parameter("base_color", color)
	return mat


static func water(parent: Node, size: Vector2, at: Vector3, color: Color) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	return mesh(parent, plane, at, water_material(color))


## Cuerpo sólido invisible para que los jugadores no atraviesen algo.
static func solid(parent: Node, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.position = at + Vector3(0, size.y / 2.0, 0)
	body.add_child(collider)
	parent.add_child(body)
