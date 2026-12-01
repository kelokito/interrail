extends Minigame
## "remo": cooperativo. Hay que remar al ritmo, los dos hacia el mismo lado.

const BEAT := 0.85
const FIRST := 2.5
const BEATS := 36
const WINDOW := 0.26
const GOAL := 66  # avance necesario para llegar, de un máximo de 108
const COURSE := 24.0
## Lado de cada remada (0 = izquierda, 1 = derecha); el patrón se repite.
const PATTERN: Array[int] = [0, 1, 0, 1, 0, 0, 1, 1, 0, 1, 1, 0]

enum { NONE, HIT, MISS }

var _advance := 0
var _last_beat: Array[int] = [-1, -1]
var _last_hit: Array[int] = [-1, -1]
var _result: Array[int] = [NONE, NONE]
var _result_time: Array[float] = [-9.0, -9.0]
var _together := -9.0

var _boat: Node3D
var _people: Array[Sprite3D] = []
var _oars: Array[Node3D] = []
var _track: BeatTrack


func duration() -> float:
	return FIRST + BEATS * BEAT + 0.5


func star_goals() -> Array[int]:
	return [40, 62]


func is_finished() -> bool:
	return super() or _advance >= GOAL


func build(hud: Control) -> void:
	Kit.water(self, Vector2(70, 90), Vector3(0, 0, -20), theme_color("agua"))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(stop.id)
	for side: float in [-1.0, 1.0]:
		Kit.box(self, Vector3(16, 0.6, 70), Vector3(side * 14.0, -0.3, -20), theme_color("cesped"), "cesped")
		for i in 9:
			var at := Vector3(side * (7.6 + rng.randf()), 0.3, 4.0 - i * 4.5)
			if i % 3 == 1:
				var house := Landmarks.house(Vector2(3, 3), stop.tema, rng)
				house.position = at + Vector3(side * 1.6, 0, 0)
				add_child(house)
			else:
				Kit.tree(self, at, stop.tema.arboles, rng.randf())
	if stop.monumento != "isla":
		Kit.box(self, Vector3(9, 0.6, 5), Vector3(0, -0.3, -COURSE - 5.0), theme_color("adoquin"), "adoquin")
	var landmark := Landmarks.build(stop.monumento, Vector2(6, 4))
	landmark.position = Vector3(0, 0.0 if stop.monumento == "isla" else 0.3, -COURSE - 5.0)
	add_child(landmark)

	view.camera.fov = 32.0
	_boat = Node3D.new()
	add_child(_boat)
	Kit.boat(_boat, Vector3.ZERO, Color("#b5713f")).scale = Vector3(1.9, 1.2, 2.0)
	_boat.get_child(0).rotation.y = PI / 2.0
	for slot in 2:
		var side := -1.0 if slot == 0 else 1.0
		var person := Sprites.person("player%d" % (slot + 1))
		person.position = Vector3(side * 0.42, 0.05, 0.1)
		person.frame = Sprites.FACE_UP * 4
		_boat.add_child(person)
		_people.append(person)
		var oar := Node3D.new()
		oar.position = Vector3(side * 0.6, 0.5, 0.2)
		_boat.add_child(oar)
		Kit.rod(oar, Vector3.ZERO, Vector3(side * 1.5, -0.45, 0), 0.05, UI.PLAYER_COLORS[slot])
		_oars.append(oar)

	_track = BeatTrack.new()
	_track.game = self
	_track.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_track.offset_top = -150
	_track.offset_bottom = -20
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_track)
	render(1.0)


func beat_time(beat: int) -> float:
	return FIRST + beat * BEAT


func simulate(_delta: float) -> void:
	var beat := roundi((elapsed - FIRST) / BEAT)
	if beat < 0 or beat >= BEATS:
		return
	for slot in 2:
		var left := Controls.just_pressed(slot, Controls.LEFT)
		var right := Controls.just_pressed(slot, Controls.RIGHT)
		if not (left or right) or _last_beat[slot] >= beat:
			continue
		# Cada jugador tiene un solo intento por remada: machacar teclas no sirve.
		_last_beat[slot] = beat
		_result_time[slot] = elapsed
		var correct_side := (left and not right) if PATTERN[beat % PATTERN.size()] == 0 else (right and not left)
		if not correct_side or absf(elapsed - beat_time(beat)) > WINDOW:
			_result[slot] = MISS
			continue
		_result[slot] = HIT
		_last_hit[slot] = beat
		_advance += 1
		add_score(slot, 1)
		if _last_hit[1 - slot] == beat:
			_advance += 1
			_together = elapsed


func pack() -> PackedFloat32Array:
	return PackedFloat32Array([_advance, _result[0], _result_time[0], _result[1], _result_time[1], _together])


func unpack(data: PackedFloat32Array) -> void:
	if data.size() != 6:
		return
	_advance = int(data[0])
	for slot in 2:
		_result[slot] = int(data[1 + slot * 2])
		_result_time[slot] = data[2 + slot * 2]
	_together = data[5]


func render(delta: float) -> void:
	var target := -minf(1.0, float(_advance) / GOAL) * COURSE
	_boat.position.z = lerpf(_boat.position.z, target, 1.0 - exp(-2.5 * delta))
	_boat.position.y = sin(elapsed * 2.2) * 0.06
	_boat.rotation.z = sin(elapsed * 1.6) * 0.03
	for slot in 2:
		var since := elapsed - _result_time[slot]
		var stroke := sin(clampf(since / 0.4, 0.0, 1.0) * PI) if _result[slot] == HIT else 0.0
		_oars[slot].rotation.y = stroke * (0.7 if slot == 0 else -0.7)
	view.look(_boat.position * Vector3(0, 0, 1) + Vector3(0, 0.6, -1.6), 17.0, -30.0)  # deja sitio a la pista de ritmo
	_track.queue_redraw()


func feedback(slot: int) -> int:
	return _result[slot] if elapsed - _result_time[slot] < 0.45 else NONE


func rowed_together() -> bool:
	return elapsed - _together < 0.6


func advance_ratio() -> float:
	return minf(1.0, float(_advance) / GOAL)


## Pista de ritmo: las flechas llegan al círculo en el momento de remar.
class BeatTrack extends Control:
	const PIXELS_PER_SECOND := 260.0
	const RADIUS := 34.0

	var game: Node3D

	func _draw() -> void:
		var middle := Vector2(size.x * 0.28, 62)
		draw_style_box(UI.box(Color(UI.PAPER, 0.94), UI.INK), Rect2(100, 8, size.x - 200, 108))
		draw_circle(middle, RADIUS, UI.PAPER_DARK)
		draw_arc(middle, RADIUS, 0, TAU, 32, UI.INK, 5.0)
		for beat in BEATS:
			var x: float = middle.x + (game.beat_time(beat) - game.elapsed) * PIXELS_PER_SECOND
			if x > middle.x - 70 and x < size.x - 135:
				var fade := 0.3 if x < middle.x - 20 else 1.0
				_arrow(Vector2(x, middle.y), PATTERN[beat % PATTERN.size()], fade)
		var font := get_theme_default_font()
		for slot in 2:
			var feedback: int = game.feedback(slot)
			var mark: String = ["·", "¡Bien!", "Fallo"][feedback]
			draw_string(font, Vector2(118, 48 + slot * 38), "%s: %s" % [Game.state.names[slot], mark],
				HORIZONTAL_ALIGNMENT_LEFT, middle.x - 170, 20, UI.PLAYER_COLORS[slot])
		if game.rowed_together():
			draw_string_outline(font, middle + Vector2(-60, -66), "¡A la vez!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 10, UI.INK)
			draw_string(font, middle + Vector2(-60, -66), "¡A la vez!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UI.MUSTARD)
		var bar := Rect2(100, 120, size.x - 200, 10)
		draw_rect(bar, UI.PAPER_DARK)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * game.advance_ratio(), bar.size.y)), UI.TEAL)

	func _arrow(at: Vector2, side: int, alpha: float) -> void:
		var way := -1.0 if side == 0 else 1.0
		var color := Color(UI.TEAL if side == 0 else UI.RED, alpha)
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(26 * way, 0), at + Vector2(2 * way, -24), at + Vector2(2 * way, -9),
			at + Vector2(-24 * way, -9), at + Vector2(-24 * way, 9), at + Vector2(2 * way, 9),
			at + Vector2(2 * way, 24)]), color)
