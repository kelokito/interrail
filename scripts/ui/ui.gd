class_name UI
## Estilo común de la interfaz: papel de billete de tren y tinta azul.

const INK := Color("#1f2a44")
const PAPER := Color("#fff6e0")
const PAPER_DARK := Color("#ead9b5")
const RED := Color("#e2513f")
const TEAL := Color("#14857e")
const MUSTARD := Color("#f4b942")
const PLAYER_COLORS: Array[Color] = [Color("#14857e"), Color("#d0463a")]

static var _theme: Theme


static func box(color: Color, border: Color, radius := 10, margin := 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 20
	_theme.set_stylebox("panel", "PanelContainer", box(PAPER, INK))
	_theme.set_color("font_color", "Label", INK)
	for type: String in ["Button", "CheckBox"]:
		for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			_theme.set_color(state, type, INK)
		_theme.set_color("font_disabled_color", type, Color(INK, 0.4))
	_theme.set_stylebox("normal", "Button", box(MUSTARD, INK, 8, 10))
	_theme.set_stylebox("hover", "Button", box(MUSTARD.lightened(0.25), INK, 8, 10))
	_theme.set_stylebox("pressed", "Button", box(MUSTARD.darkened(0.15), INK, 8, 10))
	_theme.set_stylebox("disabled", "Button", box(PAPER_DARK, Color(INK, 0.4), 8, 10))
	var focus := box(Color.TRANSPARENT, RED, 8, 10)
	focus.draw_center = false
	_theme.set_stylebox("focus", "Button", focus)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		_theme.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	_theme.set_stylebox("normal", "LineEdit", box(Color.WHITE, INK, 6, 8))
	var edit_focus := box(Color.TRANSPARENT, RED, 6, 8)
	edit_focus.draw_center = false
	_theme.set_stylebox("focus", "LineEdit", edit_focus)
	_theme.set_color("font_color", "LineEdit", INK)
	_theme.set_color("caret_color", "LineEdit", INK)
	_theme.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.55))
	return _theme


static func label(text: String, size := 20, color := INK) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func wrapped(text: String, size := 20, color := INK) -> Label:
	var node := label(text, size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node


static func button(text: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size.y = 48
	node.pressed.connect(action)
	return node


static func panel(color := PAPER) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", box(color, INK))
	return node


## Control a pantalla completa con el tema aplicado.
static func screen_root() -> Control:
	var root := Control.new()
	root.theme = theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root


static func dim() -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(INK, 0.6)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	return rect


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func stars_text(count: int) -> String:
	return "★".repeat(count) + "☆".repeat(3 - count)
