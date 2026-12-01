extends CanvasLayer
## Capa siempre visible: fundido entre pantallas y avisos breves.

var _fade: ColorRect
var _toasts: VBoxContainer


func _ready() -> void:
	layer = 100
	_fade = ColorRect.new()
	_fade.color = UI.INK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)

	_toasts = VBoxContainer.new()
	_toasts.theme = UI.theme()
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toasts.offset_top = 84
	add_child(_toasts)


func fade_in() -> void:
	_fade.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(0.1)
	tween.tween_property(_fade, "modulate:a", 0.0, 0.4)


func toast(text: String, seconds := 3.0) -> void:
	var panel := UI.panel(UI.INK)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_child(UI.label(text, 20, UI.PAPER))
	_toasts.add_child(panel)
	var tween := panel.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(panel, "modulate:a", 0.0, 0.4)
	tween.tween_callback(panel.queue_free)
