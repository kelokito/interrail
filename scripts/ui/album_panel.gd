class_name AlbumPanel
extends Control
## Álbum de fotos por ciudad: ver, añadir desde el ordenador y quitar.
## También acepta fotos arrastradas a la ventana.

signal closed

var _index := 0
var _selected := ""
var _title: Label
var _grid: HFlowContainer
var _large: TextureRect
var _empty: Label
var _remove: Button
var _picker: FileDialog
var _confirm: ConfirmationDialog


func setup(stop_index: int) -> AlbumPanel:
	_index = stop_index
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UI.dim())
	var panel := UI.panel()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["offset_left", "offset_top"]:
		panel.set(side, 48)
	for side: String in ["offset_right", "offset_bottom"]:
		panel.set(side, -48)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	column.add_child(header)
	header.add_child(UI.button("‹", _change_stop.bind(-1)))
	header.add_child(UI.button("›", _change_stop.bind(1)))
	_title = UI.label("", 28)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	header.add_child(UI.button("Añadir fotos", func() -> void: _picker.popup_centered(Vector2i(900, 600))))
	header.add_child(UI.button("Cerrar", close))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 400
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_grid = HFlowContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)

	var side_column := VBoxContainer.new()
	side_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(side_column)
	_empty = UI.wrapped("Aquí todavía no hay fotos.\nPulsa «Añadir fotos» o arrástralas a esta ventana.\n\nFormatos: JPG, PNG y WebP. Se guarda una copia en este ordenador, sin la ubicación GPS.", 22)
	_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side_column.add_child(_empty)
	_large = TextureRect.new()
	_large.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_large.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_large.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	side_column.add_child(_large)
	_remove = UI.button("Quitar esta foto", func() -> void: _confirm.popup_centered())
	_remove.size_flags_horizontal = Control.SIZE_SHRINK_END
	side_column.add_child(_remove)

	_picker = FileDialog.new()
	_picker.use_native_dialog = true
	_picker.access = FileDialog.ACCESS_FILESYSTEM
	_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	_picker.title = "Elige las fotos"
	_picker.filters = PackedStringArray(["*.jpg,*.jpeg,*.png,*.webp;Fotos"])
	_picker.files_selected.connect(_import)
	add_child(_picker)
	_confirm = ConfirmationDialog.new()
	_confirm.title = "Quitar foto"
	_confirm.dialog_text = "Se quitará del juego. El archivo original no se toca."
	_confirm.ok_button_text = "Quitar"
	_confirm.cancel_button_text = "Cancelar"
	_confirm.confirmed.connect(func() -> void: Photos.remove(_stop_id(), _selected))
	add_child(_confirm)
	return self


func _ready() -> void:
	Photos.changed.connect(func(_id: String) -> void: _refresh())
	get_window().files_dropped.connect(_import)
	_refresh()


func _exit_tree() -> void:
	get_window().files_dropped.disconnect(_import)


func close() -> void:
	queue_free()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _stop_id() -> String:
	return Game.stops[_index].id


func _import(files: PackedStringArray) -> void:
	Photos.import_many(_stop_id(), files)


func _change_stop(step: int) -> void:
	_index = posmod(_index + step, Game.stops.size())
	_selected = ""
	_refresh()


func _refresh() -> void:
	var photos := Photos.list(_stop_id())
	var suffix := " (vuelta)" if _index == Game.stops.size() - 1 else ""
	_title.text = "Álbum · %s%s" % [Game.stops[_index].nombre, suffix]
	UI.clear(_grid)
	for path in photos:
		var thumb := TextureButton.new()
		thumb.texture_normal = Photos.texture(path)
		thumb.ignore_texture_size = true
		thumb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
		thumb.custom_minimum_size = Vector2(124, 124)
		thumb.focus_mode = Control.FOCUS_NONE
		thumb.pressed.connect(_select.bind(path))
		_grid.add_child(thumb)
	if not _selected in photos:
		_selected = photos[0] if not photos.is_empty() else ""
	_select(_selected)


func _select(path: String) -> void:
	_selected = path
	_large.texture = Photos.texture(path) if path != "" else null
	_large.visible = path != ""
	_remove.visible = path != ""
	_empty.visible = path == ""
