extends Node
## Trayecto animado entre dos paradas.

const SECONDS := 6.5
const NAMES := {"tren": "en tren", "ferry": "en ferry", "avion": "en avión", "bus": "en autobús"}


func _ready() -> void:
	var root := UI.screen_root()
	add_child(root)
	var from: int = Game.state.stop
	var map := EuropeMap.new().setup(from)
	root.add_child(map)

	var kinds := PackedStringArray()
	for section: Dictionary in Game.stop().get("salida", []):
		kinds.append(NAMES.get(section.medio, section.medio))
	var panel := UI.panel()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -32
	root.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := UI.label("%s → %s" % [Game.stop().nombre, Game.next_stop().nombre], 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var detail := UI.label("Viajáis %s · unos %d km en línea recta" % [" y ".join(kinds), roundi(Game.leg_km(from))], 20)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(detail)

	# Cada portátil ve su animación; solo la autoridad cambia de pantalla.
	map.travel_finished.connect(Game.arrive)
	map.travel(from, SECONDS)
