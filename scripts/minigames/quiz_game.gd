extends Minigame
## "trivia": se responde caminando hasta una plataforma (A, B o C).
## Configuración: "preguntas", cada una con "texto", 3 "opciones" y "correcta"
## (0, 1 o 2). Es fácil añadir anécdotas de vuestro viaje.

const ASK_SECONDS := 12.0
const REVEAL_SECONDS := 3.0
const SPACING := 4.2
const PLATFORM := 3.2
const SPEED := 5.5
const POINTS := 2
const COLORS: Array[Color] = [Color("#14857e"), Color("#f4b942"), Color("#d0463a")]

var _question := 0
var _revealing := false
var _clock := 0.0
var _at: Array[Vector2] = [Vector2(-1, 2.6), Vector2(1, 2.6)]
var _locked: Array[bool] = [false, false]

var _people: Array[Sprite3D] = []
var _facing: Array[int] = [0, 0]
var _platforms: Array[MeshInstance3D] = []
var _answers: Array[PanelContainer] = []
var _prompt: Label
var _info: Label
var _anim := 0.0


func duration() -> float:
	return _questions().size() * (ASK_SECONDS + REVEAL_SECONDS) + 1.0


func star_goals() -> Array[int]:
	var maximum := _questions().size() * POINTS * 2
	return [int(maximum * 0.5), int(maximum * 0.8)]


func is_finished() -> bool:
	return _question >= _questions().size()


func _questions() -> Array:
	return config.get("preguntas", [])


func build(hud: Control) -> void:
	Kit.box(self, Vector3(50, 0.5, 30), Vector3(0, -0.5, -4), theme_color("cesped"), "cesped")
	Kit.box(self, Vector3(16, 0.52, 9), Vector3(0, -0.5, 1), theme_color("adoquin"), "adoquin")
	var landmark := Landmarks.build(stop.monumento, Vector2(8, 4))
	landmark.position = Vector3(0, 0, -7.5)
	add_child(landmark)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(stop.id)
	for x: float in [-12.0, -9.5, -7.0, 7.0, 9.5, 12.0]:
		Kit.tree(self, Vector3(x, 0, -5), stop.tema.arboles, rng.randf())
	for i in 3:
		_platforms.append(Kit.box(self, Vector3(PLATFORM, 0.25, 2.2), Vector3((i - 1) * SPACING, 0, 0), COLORS[i], "piedra"))
	for slot in 2:
		var person := Sprites.person("player%d" % (slot + 1))
		person.position = Vector3(_at[slot].x, 0, _at[slot].y)
		add_child(person)
		_people.append(person)
	view.look(Vector3(0, 0.9, -0.2), 18.0, -34.0)

	var panel := UI.panel()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = 92
	panel.custom_minimum_size.x = 860
	hud.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	_prompt = UI.wrapped("", 28)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_prompt)
	_info = UI.label("", 18, UI.TEAL)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_info)
	for i in 3:
		var answer := UI.panel()
		answer.add_child(UI.label("", 20))
		hud.add_child(answer)
		_answers.append(answer)
	render(0.0)


## Plataforma bajo un jugador, o -1.
func _answer_of(slot: int) -> int:
	for i in 3:
		if absf(_at[slot].x - (i - 1) * SPACING) < PLATFORM / 2.0 and absf(_at[slot].y) < 1.1:
			return i
	return -1


func simulate(delta: float) -> void:
	if is_finished():
		return
	_clock += delta
	if _revealing:
		if _clock >= REVEAL_SECONDS:
			_question += 1
			_revealing = false
			_clock = 0.0
			_locked = [false, false]
		return
	for slot in 2:
		if not _locked[slot]:
			_at[slot] += Controls.vector(slot) * SPEED * delta
			_at[slot] = _at[slot].clamp(Vector2(-6.5, -0.9), Vector2(6.5, 3.2))
			if Controls.just_pressed(slot, Controls.ACTION) and _answer_of(slot) >= 0:
				_locked[slot] = true
	if _clock >= ASK_SECONDS or (_locked[0] and _locked[1]):
		_revealing = true
		_clock = 0.0
		for slot in 2:
			if _answer_of(slot) == int(_questions()[_question].correcta):
				add_score(slot, POINTS)


func pack() -> PackedFloat32Array:
	return PackedFloat32Array([_question, int(_revealing), _clock,
		_at[0].x, _at[0].y, int(_locked[0]), _at[1].x, _at[1].y, int(_locked[1])])


func unpack(data: PackedFloat32Array) -> void:
	if data.size() != 9:
		return
	_question = int(data[0])
	_revealing = data[1] > 0.5
	_clock = data[2]
	for slot in 2:
		_at[slot] = Vector2(data[3 + slot * 3], data[4 + slot * 3])
		_locked[slot] = data[5 + slot * 3] > 0.5


func render(delta: float) -> void:
	_anim += delta
	var current: Dictionary = _questions()[mini(_question, _questions().size() - 1)]
	var correct := int(current.correcta)
	_prompt.text = current.texto
	if _revealing:
		_info.text = "Respuesta: %s" % current.opciones[correct]
	else:
		_info.text = "Pregunta %d de %d · quedan %d s · pulsad acción para fijar la respuesta" % [
			mini(_question + 1, _questions().size()), _questions().size(), ceili(ASK_SECONDS - _clock)]
	for i in 3:
		var lit := not _revealing or i == correct
		_platforms[i].position.y = move_toward(_platforms[i].position.y, 0.125 if lit else -0.1, delta)
		var label: Label = _answers[i].get_child(0)
		label.text = "%s · %s" % ["ABC"[i], current.opciones[i]]
		_answers[i].modulate.a = 1.0 if lit else 0.35
		_answers[i].reset_size()
		_answers[i].position = view.to_screen(Vector3((i - 1) * SPACING, 0, 4.0)) - Vector2(_answers[i].size.x / 2.0, 0)
	for slot in 2:
		var person := _people[slot]
		var before := Vector2(person.position.x, person.position.z)
		var now := Vector2(smooth(before.x, _at[slot].x, delta), smooth(before.y, _at[slot].y, delta))
		var step := now - before
		var moving := step.length() > 0.005
		_facing[slot] = Sprites.facing_from(step, _facing[slot]) if moving else Sprites.FACE_DOWN
		var height := 0.25 if _answer_of(slot) >= 0 else 0.0
		if _revealing and _answer_of(slot) == correct:
			height += absf(sin(_anim * 8.0)) * 0.5
		person.position = Vector3(now.x, height, now.y)
		person.frame = Sprites.walk_frame(_facing[slot], moving, _anim)
		person.modulate = Color(0.8, 0.8, 1.0) if _locked[slot] else Color.WHITE
