class_name DialogBox
extends Control
## Cuadro de diálogo. Lo maneja con sus teclas quien ha iniciado la
## conversación, o cualquiera con el ratón.

## `choice` es el índice de la opción elegida, o -1 si no había opciones.
signal closed(choice: int)

var _slot := 0
var _lines: Array = []
var _choices: Array = []
var _index := 0
var _selected := 0
var _armed := false
var _text: Label
var _hint: Label
var _options: HBoxContainer


func setup(slot: int, speaker: String, lines: Array, choices: Array = []) -> DialogBox:
	_slot = slot
	_lines = lines
	_choices = choices
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var panel := UI.panel()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 120
	panel.offset_right = -120
	panel.offset_bottom = -24
	panel.custom_minimum_size.y = 168
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	column.add_child(UI.label(speaker, 20, UI.PLAYER_COLORS[slot]))
	_text = UI.wrapped("", 24)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_text)
	_options = HBoxContainer.new()
	_options.alignment = BoxContainer.ALIGNMENT_END
	_options.add_theme_constant_override("separation", 12)
	column.add_child(_options)
	_hint = UI.label("", 16, Color(UI.INK, 0.75))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_hint)
	_show_line()
	return self


func _show_line() -> void:
	_text.text = _lines[_index]
	_text.visible_ratio = 0.0
	UI.clear(_options)
	if _index == _lines.size() - 1 and not _choices.is_empty():
		for i in _choices.size():
			var button := UI.button(_choices[i], _close.bind(i))
			button.focus_mode = Control.FOCUS_NONE
			button.custom_minimum_size.x = 150
			_options.add_child(button)
		_hint.text = "Izquierda y derecha para elegir · %s para confirmar" % Controls.action_key(_slot)
		_highlight()
	else:
		_hint.text = "%s para continuar" % Controls.action_key(_slot)


func _process(delta: float) -> void:
	if _text.visible_ratio < 1.0:
		_text.visible_ratio += delta * 45.0 / maxf(1.0, _text.text.length())


func _physics_process(_delta: float) -> void:
	if not _armed:
		_armed = true  # ignora la misma pulsación que abrió el diálogo
		return
	if _options.get_child_count() > 0:
		var step := int(Controls.just_pressed(_slot, Controls.RIGHT)) - int(Controls.just_pressed(_slot, Controls.LEFT))
		if step != 0:
			_selected = posmod(_selected + step, _choices.size())
			_highlight()
	if Controls.just_pressed(_slot, Controls.ACTION):
		_advance()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and _options.get_child_count() == 0:
		_advance()


func _advance() -> void:
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0
	elif _index < _lines.size() - 1:
		_index += 1
		_show_line()
	else:
		_close(_selected if not _choices.is_empty() else -1)


func _highlight() -> void:
	for i in _options.get_child_count():
		(_options.get_child(i) as Button).modulate = Color.WHITE if i == _selected else Color(1, 1, 1, 0.5)


func _close(choice: int) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	closed.emit(choice)
