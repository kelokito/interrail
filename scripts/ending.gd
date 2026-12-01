extends Node
## Resumen final del viaje, con las fotos importadas.


func _ready() -> void:
	var root := UI.screen_root()
	add_child(root)
	root.add_child(EuropeMap.new().setup(Game.stops.size() - 1))
	(root.get_child(0) as EuropeMap).show_route(Vector3(0, 0, 2), 34.0, true)
	root.add_child(UI.dim())

	var panel := UI.panel()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 90
	panel.offset_right = -90
	panel.offset_top = 48
	panel.offset_bottom = -48
	root.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var title := UI.label("¡Interrail completado!", 40, UI.RED)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var names: Array = Game.state.names
	var summary := UI.label("%s y %s" % [names[0], names[1]], 26)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(summary)

	var km := 0.0
	var stars := 0
	var games := 0
	var cards := 0
	for i in Game.stops.size():
		var id: String = Game.stops[i].id
		stars += Game.stars(id)
		cards += Game.postcards(id).size()
		games += int(Game.stops[i].has("minijuego"))
		if i < Game.stops.size() - 1:
			km += Game.leg_km(i)
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 36)
	column.add_child(stats)
	for item: Array in [
		["Kilómetros", "%d" % roundi(km)],
		["Estrellas", "%d de %d" % [stars, games * 3]],
		["Postales", "%d de %d" % [cards, Game.stops.size() * Game.POSTCARDS_PER_CITY]],
		[names[0], "%d puntos" % Game.state.points[0]],
		[names[1], "%d puntos" % Game.state.points[1]],
	]:
		var cell := VBoxContainer.new()
		cell.add_child(UI.label(item[0], 18, UI.TEAL))
		cell.add_child(UI.label(item[1], 26))
		stats.add_child(cell)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for item: Dictionary in Game.stops:
		for path in Photos.list(item.id):
			var frame := VBoxContainer.new()
			var picture := TextureRect.new()
			picture.texture = Photos.texture(path)
			picture.custom_minimum_size = Vector2(200, 150)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			frame.add_child(picture)
			frame.add_child(UI.label(item.nombre, 16))
			grid.add_child(frame)
	if grid.get_child_count() == 0:
		grid.add_child(UI.label("Añadid fotos en los álbumes y aparecerán aquí.", 20))

	var button := UI.button("Volver al menú", func() -> void: Game.quit_to_menu())
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(button)
	button.grab_focus()
