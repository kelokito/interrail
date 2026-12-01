extends Node
## Marco común de los minijuegos: instrucciones, cuenta atrás, partida y resultado.

enum Phase { INTRO, COUNTDOWN, PLAY, RESULT }

const SEND_EVERY := 1.0 / 30.0
const COUNTDOWN := 3.0

var _game: Minigame
var _phase := Phase.INTRO
var _clock := 0.0
var _ready_players: Array[bool] = [false, false]
var _send_clock := 0.0

var _top: Label
var _card: PanelContainer
var _card_title: Label
var _card_text: Label
var _card_hint: Label
var _count: Label


func _ready() -> void:
	var view := PixelView.new()
	add_child(view)
	var stop := Game.stop()
	_game = Minigame.create(stop.get("minijuego", {}))
	if _game == null:
		push_error("El minijuego de %s tiene un tipo desconocido." % stop.nombre)
		Game.go_to.call_deferred("city")
		set_physics_process(false)
		return
	var hud := UI.screen_root()
	add_child(hud)
	_game.stop = stop
	_game.view = view
	view.world.add_child(_game)
	var game_hud := UI.screen_root()
	hud.add_child(game_hud)
	_game.build(game_hud)
	_build_hud(hud)
	if not Game.is_authority():
		Game.minigame_updated.connect(_on_update)
	_update_hud()


func _build_hud(hud: Control) -> void:
	var bar := UI.panel(UI.INK)
	bar.add_theme_stylebox_override("panel", UI.box(UI.INK, UI.INK, 10, 12))
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.offset_top = 16
	hud.add_child(bar)
	_top = UI.label("", 24, UI.PAPER)
	bar.add_child(_top)

	_count = UI.label("", 140, UI.MUSTARD)
	_count.add_theme_color_override("font_outline_color", UI.INK)
	_count.add_theme_constant_override("outline_size", 24)
	_count.set_anchors_preset(Control.PRESET_FULL_RECT)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(_count)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(center)
	_card = UI.panel()
	center.add_child(_card)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 620
	column.add_theme_constant_override("separation", 14)
	_card.add_child(column)
	_card_title = UI.label("", 36, UI.RED)
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_card_title)
	_card_text = UI.wrapped("", 24)
	_card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_card_text)
	_card_hint = UI.label("", 20, UI.TEAL)
	_card_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_card_hint)


func _physics_process(delta: float) -> void:
	if Game.is_authority():
		_advance(delta)
		_send_clock += delta
		if _send_clock >= SEND_EVERY:
			_send_clock = 0.0
			Game.send_minigame([_phase, _clock, _ready_players[0], _ready_players[1],
				_game.elapsed, _game.scores[0], _game.scores[1], _game.pack()])
	else:
		_clock += delta
		if _phase == Phase.PLAY:
			_game.elapsed += delta  # se corrige con cada paquete del host
	_game.render(delta)
	_update_hud()


func _advance(delta: float) -> void:
	_clock += delta
	match _phase:
		Phase.INTRO:
			for slot in 2:
				_ready_players[slot] = _ready_players[slot] or Controls.just_pressed(slot, Controls.ACTION)
			if _ready_players[0] and _ready_players[1]:
				_set_phase(Phase.COUNTDOWN)
		Phase.COUNTDOWN:
			if _clock >= COUNTDOWN:
				_set_phase(Phase.PLAY)
		Phase.PLAY:
			_game.elapsed += delta
			_game.simulate(delta)
			if _game.is_finished():
				_set_phase(Phase.RESULT)
		Phase.RESULT:
			# La pausa evita cerrar los resultados con la última pulsación del juego.
			if _clock > 1.2 and (Controls.just_pressed(0, Controls.ACTION) or Controls.just_pressed(1, Controls.ACTION)):
				set_physics_process(false)
				Game.finish_minigame(_game.scores, _game.earned_stars())


func _set_phase(phase: Phase) -> void:
	_phase = phase
	_clock = 0.0


func _on_update(data: Array) -> void:
	if data.size() != 8 or not data[7] is PackedFloat32Array:
		return
	_phase = clampi(int(data[0]), 0, Phase.RESULT) as Phase
	_clock = data[1]
	_ready_players = [bool(data[2]), bool(data[3])]
	_game.elapsed = data[4]
	_game.scores = [int(data[5]), int(data[6])]
	_game.unpack(data[7])


func _update_hud() -> void:
	var names: Array = Game.state.names
	_top.text = "%s: %d     %d s     %s: %d" % [names[0], _game.scores[0],
		ceili(maxf(0.0, _game.duration() - _game.elapsed)), names[1], _game.scores[1]]
	_count.text = ""
	if _phase == Phase.COUNTDOWN:
		_count.text = str(ceili(maxf(0.01, COUNTDOWN - _clock)))
	elif _phase == Phase.PLAY and _game.elapsed < 0.7:
		_count.text = "¡Ya!"
	_card.visible = _phase in [Phase.INTRO, Phase.RESULT]
	if _phase == Phase.INTRO:
		_card_title.text = _game.config.titulo
		_card_text.text = _game.config.ayuda
		var status := PackedStringArray()
		for slot in 2:
			status.append("%s: %s" % [names[slot], "¡listo!" if _ready_players[slot] else _ready_hint(slot)])
		_card_hint.text = "\n".join(status)
	elif _phase == Phase.RESULT:
		_card_title.text = UI.stars_text(_game.earned_stars())
		var text := "¡Empate!"
		if _game.scores[0] != _game.scores[1]:
			text = "¡Gana %s!" % names[0 if _game.scores[0] > _game.scores[1] else 1]
		_card_text.text = "%s\n%s: %d · %s: %d\nSello de %s conseguido" % [text, names[0], _game.scores[0],
			names[1], _game.scores[1], Game.stop().nombre]
		_card_hint.text = "Pulsad acción para continuar"


func _ready_hint(slot: int) -> String:
	return "pulsa %s" % Controls.action_key(slot) if Game.is_local(slot) else "esperando…"
