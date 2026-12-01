extends Node
## Exploración de una ciudad: hablar, jugar, ver fotos, buscar postales y viajar.

const CAMERA_NEAR := 19.0
const CAMERA_FAR := 32.0
const PHOTO_SECONDS := 4.0

var _map: CityMap
var _view: PixelView
var _hud: Control
var _players: Array[Traveler] = []
var _spots: Array[Dictionary] = []  # {kind, at, radius, prompt}
var _postcards := {}  # índice -> Sprite3D
var _markers: Array[Sprite3D] = []
var _name_tags: Array[Label] = []
var _prompts: Array[PanelContainer] = []
var _modal: Control
var _status: Label
var _goal: Label
var _photo: MeshInstance3D
var _photo_index := 0
var _photo_clock := 0.0
var _clock := 0.0
var _camera_target := Vector3.ZERO
var _camera_distance := CAMERA_NEAR


func _ready() -> void:
	var stop := Game.stop()
	_map = CityMap.load_map(stop.mapa)
	_view = PixelView.new()
	add_child(_view)
	if stop.tema.has("cielo"):
		_view.environment.background_color = Color(stop.tema.cielo as String)
		_view.environment.ambient_light_color = Color(stop.tema.cielo as String)
	CityBuilder.build(_view.world, _map, stop)
	_build_hud()
	_build_people()
	for slot in 2:
		var player := Traveler.new()
		_view.world.add_child(player)
		player.setup(slot, CityMap.center(_map.find(str(slot + 1))))
		_players.append(player)
	Game.state_changed.connect(_refresh)
	Photos.changed.connect(func(_id: String) -> void: _show_photo(0))
	_refresh()
	_show_photo(0)
	_camera_target = _wanted_target()
	_update_camera(1.0)


# --- Construcción ---

func _build_people() -> void:
	var stop := Game.stop()
	_add_npc("N", "npc_local", "charla", "talk", "Hablar")
	if stop.has("minijuego"):
		_add_npc("J", "npc_juego", "exclamacion", "minigame", "Jugar")
	var station := _map.rectangles("E")[0]
	var door := Vector3(station.position.x + station.size.x / 2.0, 0, station.end.y + 0.4)
	_spots.append({"kind": "station", "at": door, "radius": 1.7, "prompt": "Estación"})
	_add_marker("billete", door + Vector3(0, 3.4, -0.6))

	var easel := CityMap.center(_map.find("O"))
	_spots.append({"kind": "album", "at": easel, "radius": 1.5, "prompt": "Álbum"})
	_build_easel(easel)

	var cards := _map.find_all("*")
	for i in mini(cards.size(), Game.POSTCARDS_PER_CITY):
		var sprite := Sprites.icon("postal", 0.04)
		sprite.position = CityMap.center(cards[i]) + Vector3(0, 0.6, 0)
		_view.world.add_child(sprite)
		Sprites.add_ghost(sprite)
		_postcards[i] = sprite


func _add_npc(symbol: String, sheet: String, icon: String, kind: String, prompt: String) -> void:
	var at := CityMap.center(_map.find(symbol))
	var sprite := Sprites.person(sheet)
	sprite.position = at
	_view.world.add_child(sprite)
	Sprites.add_ghost(sprite)
	Kit.solid(_view.world, Vector3(0.5, 1, 0.4), at)
	_add_marker(icon, at + Vector3(0, 2.7, 0))
	_spots.append({"kind": kind, "at": at, "radius": 1.5, "prompt": prompt})


func _add_marker(icon: String, at: Vector3) -> void:
	var marker := Sprites.icon(icon, 0.035)
	marker.position = at
	marker.set_meta("y", at.y)
	_view.world.add_child(marker)
	Sprites.add_ghost(marker)
	_markers.append(marker)


func _build_easel(at: Vector3) -> void:
	var wood := Color("#8a5a3a")
	Kit.solid(_view.world, Vector3(1.2, 1, 0.4), at)
	for side: float in [-0.5, 0.5]:
		Kit.rod(_view.world, at + Vector3(side, 0, 0.2), at + Vector3(side * 0.4, 2.1, -0.1), 0.05, wood)
	Kit.box(_view.world, Vector3(1.75, 1.4, 0.08), at + Vector3(0, 0.6, 0.15), wood, "tablas")
	var quad := QuadMesh.new()
	quad.size = Vector2(1.55, 1.2)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_photo = Kit.mesh(_view.world, quad, at + Vector3(0, 1.3, 0.2), mat)


func _build_hud() -> void:
	_hud = UI.screen_root()
	add_child(_hud)
	for slot in 2:
		var tag := UI.label("", 16, Color.WHITE)
		tag.add_theme_color_override("font_outline_color", UI.PLAYER_COLORS[slot])
		tag.add_theme_constant_override("outline_size", 8)
		_hud.add_child(tag)
		_name_tags.append(tag)
		var prompt := UI.panel()
		prompt.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.PLAYER_COLORS[slot], 8, 6))
		prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prompt.add_child(UI.label("", 18))
		prompt.hide()
		_hud.add_child(prompt)
		_prompts.append(prompt)

	var place := UI.panel()
	place.position = Vector2(16, 16)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(place)
	var column := VBoxContainer.new()
	place.add_child(column)
	column.add_child(UI.label(Game.stop().nombre, 28))
	column.add_child(UI.label("%s · parada %d de %d" % [Game.stop().pais, Game.state.stop + 1, Game.stops.size()], 16))

	var score := UI.panel()
	score.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	score.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	score.offset_right = -16
	score.offset_top = 16
	score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(score)
	_status = UI.label("", 18)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score.add_child(_status)

	var goal := UI.panel(UI.INK)
	goal.add_theme_stylebox_override("panel", UI.box(UI.INK, UI.INK, 8, 8))
	goal.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	goal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	goal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	goal.offset_bottom = -12
	goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(goal)
	_goal = UI.label("", 18, UI.PAPER)
	goal.add_child(_goal)


func _refresh() -> void:
	if Game.screen != "city":
		return
	var stop := Game.stop()
	var found := Game.postcards(stop.id)
	for i: int in _postcards:
		_postcards[i].visible = not i in found
	for slot in 2:
		_name_tags[slot].text = Game.state.names[slot]
	_status.text = "%s: %d   %s: %d\nPostales: %d/%d" % [
		Game.state.names[0], Game.state.points[0], Game.state.names[1], Game.state.points[1],
		found.size(), _postcards.size()]
	if stop.has("minijuego"):
		_status.text += "   Sello: " + UI.stars_text(Game.stars(stop.id))
	if Game.is_last_stop():
		_goal.text = "Id a la estación para cerrar el viaje"
	elif Game.can_travel():
		_goal.text = "Buscad postales o id a la estación: siguiente parada, %s" % Game.next_stop().nombre
	else:
		_goal.text = "Buscad a quien lleva la exclamación para conseguir el sello"
	_goal.text += "   ·   M: mapa   ·   Esc: menú"


# --- Cada fotograma ---

func _physics_process(_delta: float) -> void:
	for slot in 2:
		if not Game.is_local(slot):
			continue
		var player := _players[slot]
		var spot := _nearest_spot(player.position)
		_prompts[slot].visible = not spot.is_empty() and _modal == null
		if not spot.is_empty():
			(_prompts[slot].get_child(0) as Label).text = "%s · %s" % [Controls.action_key(slot), spot.prompt]
			if _modal == null and Controls.just_pressed(slot, Controls.ACTION):
				_interact(slot, spot.kind)
		for i: int in _postcards:
			var card: Sprite3D = _postcards[i]
			if card.visible and Vector2(card.position.x - player.position.x, card.position.z - player.position.z).length() < 0.7:
				card.hide()  # respuesta inmediata; el estado llega después
				Game.request("postcard", slot, i)
				Overlay.toast("¡Postal encontrada! +%d" % Game.POSTCARD_POINTS)


func _process(delta: float) -> void:
	_clock += delta
	_camera_target = _camera_target.lerp(_wanted_target(), 1.0 - exp(-5.0 * delta))
	_update_camera(1.0 - exp(-3.0 * delta))
	for marker in _markers:
		marker.position.y = marker.get_meta("y") + sin(_clock * 3.0) * 0.12
	for i: int in _postcards:
		_postcards[i].position.y = 0.6 + sin(_clock * 2.5 + i) * 0.1
	for node in get_tree().get_nodes_in_group("spin"):
		(node as Node3D).rotate_z(delta * 0.8)
	for slot in 2:
		var head := _view.to_screen(_players[slot].position + Vector3(0, 2.25, 0))
		var tag := _name_tags[slot]
		tag.position = head - Vector2(tag.size.x / 2.0, tag.size.y)
		_prompts[slot].reset_size()
		_prompts[slot].position = head - Vector2(_prompts[slot].size.x / 2.0, _prompts[slot].size.y + 28)
	_photo_clock += delta
	if _photo_clock > PHOTO_SECONDS:
		_show_photo(_photo_index + 1)


func _wanted_target() -> Vector3:
	var target := _players[1].position if Game.mode == Game.Mode.CLIENT else _players[0].position
	if Game.mode == Game.Mode.LOCAL:
		target = (_players[0].position + _players[1].position) / 2.0
	# Mira algo más al norte que los jugadores, para que se vean los monumentos.
	return Vector3(clampf(target.x, 8.0, CityMap.WIDTH - 8.0), 1.0, clampf(target.z - 1.8, 2.5, CityMap.HEIGHT - 5.5))


## En local la cámara se aleja para que quepan los dos.
func _update_camera(weight: float) -> void:
	var wanted := CAMERA_NEAR
	if Game.mode == Game.Mode.LOCAL:
		var gap := (_players[0].position - _players[1].position).abs()
		wanted = clampf(maxf(gap.x + 8.0, gap.z * 1.5 + 8.0), CAMERA_NEAR, CAMERA_FAR)
	_camera_distance = lerpf(_camera_distance, wanted, weight)
	_view.look(_camera_target, _camera_distance)


func _nearest_spot(at: Vector3) -> Dictionary:
	var best := {}
	var best_distance := INF
	for spot in _spots:
		var distance: float = at.distance_to(spot.at)
		if distance < spot.radius and distance < best_distance:
			best = spot
			best_distance = distance
	return best


func _show_photo(index: int) -> void:
	_photo_clock = 0.0
	var photos := Photos.list(Game.stop().id)
	var mat: StandardMaterial3D = _photo.material_override
	var texture: Texture2D = null
	if not photos.is_empty():
		_photo_index = index % photos.size()
		texture = Photos.texture(photos[_photo_index])
	mat.albedo_texture = texture
	mat.albedo_color = Color.WHITE if texture != null else Color("#8fb7d9")
	# La foto conserva su proporción dentro del marco.
	var ratio := 1.55 / 1.2
	if texture != null:
		ratio = float(texture.get_width()) / texture.get_height()
	(_photo.mesh as QuadMesh).size = Vector2(minf(1.55, 1.2 * ratio), minf(1.2, 1.55 / ratio))


# --- Interacciones y ventanas ---

func _open(modal: Control) -> void:
	_modal = modal
	for player in _players:
		player.frozen = true
	modal.tree_exited.connect(_on_modal_closed.bind(modal))
	_hud.add_child(modal)


func _on_modal_closed(modal: Control) -> void:
	# Puede que otra ventana ya haya ocupado su lugar.
	if _modal != modal:
		return
	_modal = null
	for player in _players:
		player.frozen = false


func _say(slot: int, speaker: String, lines: Array, choices: Array = [], on_yes := Callable()) -> void:
	var dialog := DialogBox.new().setup(slot, speaker, lines, choices)
	if on_yes.is_valid():
		dialog.closed.connect(func(choice: int) -> void:
			if choice == 0:
				on_yes.call())
	_open(dialog)


func _interact(slot: int, kind: String) -> void:
	var stop := Game.stop()
	match kind:
		"talk":
			_say(slot, stop.personaje.nombre, stop.personaje.frases)
		"minigame":
			_say(slot, stop.minijuego.titulo, [stop.minijuego.ayuda, "¿Os animáis?"],
				["¡Vamos!", "Ahora no"], Game.request.bind("minigame", slot))
		"album":
			_open(AlbumPanel.new().setup(Game.state.stop))
		"station":
			if Game.is_last_stop():
				_say(slot, "Estación de %s" % stop.nombre, ["Fin del trayecto. ¿Vemos el resumen del viaje?"],
					["Sí", "Todavía no"], Game.request.bind("ending", slot))
			elif Game.can_travel():
				_say(slot, "Estación de %s" % stop.nombre, ["Siguiente parada: %s, a unos %d km. ¿Nos vamos?" % [
					Game.next_stop().nombre, roundi(Game.leg_km(Game.state.stop))]],
					["¡Nos vamos!", "Todavía no"], Game.request.bind("travel", slot))
			else:
				_say(slot, "Estación de %s" % stop.nombre, [
					"Para viajar os falta el sello de %s. Se consigue con el minijuego, ganéis o no." % stop.nombre])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _modal == null:
			_open(_pause_menu())
		elif not _modal is DialogBox:
			_modal.queue_free()
	elif event.is_action_pressed("map"):
		if _modal == null:
			_open(_map_window())
		elif _modal.has_meta("map"):
			_modal.queue_free()


func _pause_menu() -> Control:
	var root := UI.screen_root()
	root.add_child(UI.dim())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := UI.panel()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 320
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	column.add_child(UI.label("Pausa", 28))
	var resume := UI.button("Seguir", root.queue_free)
	column.add_child(resume)
	column.add_child(UI.button("Mapa de la ruta", func() -> void: _replace(root, _map_window())))
	column.add_child(UI.button("Álbum", func() -> void: _replace(root, AlbumPanel.new().setup(Game.state.stop))))
	column.add_child(UI.button("Guardar y salir" if Game.is_authority() else "Desconectarse",
		func() -> void: Game.quit_to_menu()))
	resume.grab_focus.call_deferred()
	return root


func _replace(old: Control, modal: Control) -> void:
	old.queue_free()
	_open(modal)


func _map_window() -> Control:
	var root := UI.screen_root()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_meta("map", true)
	var map := EuropeMap.new().setup(Game.state.stop)
	root.add_child(map)
	map.show_route()
	var close := UI.button("Cerrar mapa (M)", root.queue_free)
	close.focus_mode = Control.FOCUS_NONE
	close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	close.offset_right = -20
	close.offset_top = 20
	root.add_child(close)
	return root
