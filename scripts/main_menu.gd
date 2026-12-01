extends Node
## Menú principal: partida en este portátil, partida LAN y álbum.

const NAMES_PATH := "user://nombres.cfg"

var _root: Control
var _content: VBoxContainer
var _message: Label
var _names := ["Jugador 1", "Jugador 2"]
var _resume := false
var _address: LineEdit
var _code: LineEdit
var _host_list: VBoxContainer
var _join_port := Net.GAME_PORT


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(NAMES_PATH) == OK:
		for i in 2:
			_names[i] = Net.clean_name(str(config.get_value("names", str(i), _names[i])), _names[i])
	_root = UI.screen_root()
	add_child(_root)
	var map := EuropeMap.new().setup(-1)
	_root.add_child(map)
	map.show_route(Vector3(-6, 0, 0), 30.0, true)

	var panel := UI.panel()
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_left = 40
	panel.offset_right = 500
	panel.offset_top = 40
	panel.offset_bottom = -40
	_root.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(UI.label("Interrail", 46, UI.RED))
	column.add_child(UI.wrapped("Once ciudades, dos mochilas y vuelta a casa", 18))
	column.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_content)
	_message = UI.wrapped("", 18, UI.RED)
	column.add_child(_message)

	Net.partner_joined.connect(_on_partner_joined)
	Net.join_failed.connect(_on_join_failed)
	Net.session_lost.connect(_show_main)
	Net.discovery.hosts_changed.connect(_refresh_hosts)
	_show_main()
	_message.text = Game.menu_message
	Game.menu_message = ""


func _clear(title: String) -> void:
	UI.clear(_content)
	_message.text = ""
	if title != "":
		_content.add_child(UI.label(title, 26))


func _add_button(text: String, action: Callable) -> Button:
	var button := UI.button(text, action)
	_content.add_child(button)
	return button


func _name_field(slot: int, caption: String) -> void:
	_content.add_child(UI.label(caption, 16))
	var edit := LineEdit.new()
	edit.text = _names[slot]
	edit.max_length = 14
	edit.text_changed.connect(func(text: String) -> void:
		_names[slot] = Net.clean_name(text, "Jugador %d" % (slot + 1)))
	_content.add_child(edit)


func _save_names() -> void:
	var config := ConfigFile.new()
	for i in 2:
		config.set_value("names", str(i), _names[i])
	config.save(NAMES_PATH)


func _back() -> void:
	Net.leave()
	Game.mode = Game.Mode.LOCAL
	_show_main()


# --- Pantallas del menú ---

func _show_main() -> void:
	_clear("")
	_add_button("Jugar en este portátil", _show_local).grab_focus()
	_add_button("Crear partida en la red local", _show_host)
	_add_button("Unirse a una partida", _show_join)
	_add_button("Álbum de fotos", func() -> void: _root.add_child(AlbumPanel.new().setup(0)))
	_add_button("Salir", func() -> void: get_tree().quit())
	_content.add_child(UI.wrapped("Jugador 1: WASD y E\nJugador 2: flechas e Intro\nTambién podéis usar dos mandos.", 16))


func _show_local() -> void:
	_clear("En este portátil")
	_name_field(0, "Jugador 1 (WASD y E)")
	_name_field(1, "Jugador 2 (flechas e Intro)")
	if Game.has_save():
		_add_button("Continuar el viaje", _start_local.bind(true))
	_add_button("Empezar un viaje nuevo", func() -> void: _confirm_new(_start_local.bind(false)))
	_add_button("Volver", _back)


func _start_local(resume: bool) -> void:
	_save_names()
	Game.start(Game.Mode.LOCAL, _names, resume)


## Un viaje nuevo reemplaza el guardado, así que antes se pregunta.
func _confirm_new(action: Callable) -> void:
	if not Game.has_save():
		action.call()
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = "Viaje nuevo"
	dialog.dialog_text = "Se perderá el progreso del viaje guardado.\nLas fotos no se borran."
	dialog.ok_button_text = "Empezar de cero"
	dialog.cancel_button_text = "Cancelar"
	dialog.confirmed.connect(action)
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free())
	_root.add_child(dialog)
	dialog.popup_centered()


func _show_host() -> void:
	_clear("Crear partida")
	_name_field(0, "Tu nombre")
	_content.add_child(UI.label("Código (compártelo con la otra persona)", 16))
	var code := LineEdit.new()
	code.text = Net.new_code()
	code.max_length = 32
	_content.add_child(code)
	var only := CheckBox.new()
	only.text = "Aceptar solo el portátil emparejado"
	only.button_pressed = true
	_content.add_child(only)
	var paired := Net.paired_name()
	if paired == "":
		_content.add_child(UI.wrapped("Se emparejará el primero que entre con el código.", 16))
	else:
		_add_button("Olvidar el portátil de %s" % paired, func() -> void:
			Net.forget_paired()
			_show_host())
	if Game.has_save():
		_add_button("Continuar el viaje", func() -> void: _open_host(code.text, only.button_pressed, true))
	_add_button("Empezar un viaje nuevo", func() -> void:
		_confirm_new(func() -> void: _open_host(code.text, only.button_pressed, false)))
	_add_button("Volver", _back)


func _open_host(code: String, only_paired: bool, resume: bool) -> void:
	_save_names()
	var error := Net.host(code, _names[0], only_paired)
	if error != "":
		_message.text = error
		return
	Game.mode = Game.Mode.HOST
	_resume = resume
	_clear("Esperando al otro portátil…")
	_content.add_child(UI.label("Código", 16))
	_content.add_child(UI.label(code.strip_edges().to_upper(), 44, UI.TEAL))
	var addresses := Net.local_addresses()
	_content.add_child(UI.wrapped("En el otro portátil, elige «Unirse a una partida». Si no aparece en la lista, escribe esta IP:", 18))
	_content.add_child(UI.wrapped("No hay ninguna red conectada" if addresses.is_empty() else "\n".join(addresses), 22))
	_add_button("Cancelar", _back)


func _show_join() -> void:
	_clear("Unirse a una partida")
	_name_field(1, "Tu nombre")
	_content.add_child(UI.label("Código", 16))
	_code = LineEdit.new()
	_code.placeholder_text = "El que aparece en el otro portátil"
	_code.max_length = 32
	_content.add_child(_code)
	_content.add_child(UI.label("Partidas encontradas", 16))
	_host_list = VBoxContainer.new()
	_content.add_child(_host_list)
	_content.add_child(UI.label("IP del host", 16))
	_address = LineEdit.new()
	_address.placeholder_text = "Se rellena al elegir una partida"
	_address.text_changed.connect(func(_text: String) -> void: _join_port = Net.GAME_PORT)
	_content.add_child(_address)
	_join_port = Net.GAME_PORT
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_content.add_child(row)
	for button: Button in [UI.button("Entrar", _join), UI.button("Volver", _back)]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	if not Net.discovery.listen():
		_message.text = "La búsqueda automática no está disponible. Escribe la IP del host."
	_refresh_hosts()


func _refresh_hosts() -> void:
	if not is_instance_valid(_host_list) or not _host_list.is_inside_tree():
		return
	UI.clear(_host_list)
	for host: Dictionary in Net.discovery.hosts.values():
		_host_list.add_child(UI.button("Partida de %s (%s)" % [host.name, host.ip], _pick_host.bind(host)))
	if _host_list.get_child_count() == 0:
		_host_list.add_child(UI.label("Buscando en la red…", 18))


func _pick_host(host: Dictionary) -> void:
	_address.text = host.ip
	_join_port = host.port


func _join() -> void:
	_save_names()
	var address := _address.text
	# Si solo hay una partida en la red, no hace falta elegirla.
	if address.strip_edges() == "" and Net.discovery.hosts.size() == 1:
		_pick_host(Net.discovery.hosts.values()[0])
		address = _address.text
	var error := Net.join(address, _join_port, _code.text, _names[1])
	if error != "":
		_message.text = error
		return
	Game.mode = Game.Mode.CLIENT
	_clear("Conectando…")
	_add_button("Cancelar", _back)


func _on_join_failed(reason: String) -> void:
	Game.mode = Game.Mode.LOCAL
	# En diferido, para que la conexión anterior se cierre antes de volver a buscar.
	(func() -> void:
		_show_join()
		_message.text = reason).call_deferred()


func _on_partner_joined() -> void:
	if Game.mode == Game.Mode.HOST:
		Game.start(Game.Mode.HOST, [_names[0], Net.partner_name], _resume)
	else:
		_clear("¡Conectados! Cargando…")
