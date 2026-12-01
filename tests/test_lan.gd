extends Node
## Prueba de red con procesos reales en 127.0.0.1. Cada proceso hace un papel,
## indicado tras "--". El script tests/run_tests.sh los coordina.

const CODE := "PRUEBA"
const LIMIT := 20.0

var _role := ""
var _clock := 0.0
var _saw_input := false
var _saw_move := false
var _got_state := false
var _joins := 0


func _ready() -> void:
	_role = OS.get_cmdline_user_args()[0]
	match _role:
		"host":
			Game.mode = Game.Mode.HOST
			_expect(Net.host(CODE, "Ana", false) == "", "abrir la partida")
			Net.partner_joined.connect(_on_host_joined)
			Net.partner_left.connect(func() -> void: _finish(_saw_input and _saw_move and _joins == 1,
				"entrada=%s movimiento=%s conexiones=%d" % [_saw_input, _saw_move, _joins]))
			Game.player_moved.connect(func(slot: int, at: Vector2, _f: int, _m: bool) -> void:
				_saw_move = slot == 1 and at.is_equal_approx(Vector2(3, 4)))
		"discover":
			_expect(Net.discovery.listen(), "escuchar anuncios")
			Net.discovery.hosts_changed.connect(func() -> void:
				var found: Dictionary = Net.discovery.hosts.values()[0]
				_finish(found.name == "Ana" and found.port == Net.GAME_PORT, str(found)))
		"wrong_code":
			Net.join_failed.connect(func(reason: String) -> void:
				_finish(reason.contains("código no es correcto"), reason))
			Net.partner_joined.connect(func() -> void: _finish(false, "ha entrado con un código incorrecto"))
			_expect(Net.join("127.0.0.1", Net.GAME_PORT, "INCORRECTO", "Intruso") == "", "conectar")
		"third":
			Net.join_failed.connect(func(reason: String) -> void: _finish(true, reason))
			Net.partner_joined.connect(func() -> void: _finish(false, "ha entrado un tercer portátil"))
			_expect(Net.join("127.0.0.1", Net.GAME_PORT, CODE, "Tercero") == "", "conectar")
		"client":
			Game.mode = Game.Mode.CLIENT
			Net.join_failed.connect(func(reason: String) -> void: _finish(false, reason))
			Game.state_changed.connect(_on_client_state)
			_expect(Net.join("127.0.0.1", Net.GAME_PORT, " prueba ", "Leo") == "", "conectar")


func _physics_process(delta: float) -> void:
	_clock += delta
	if _clock > LIMIT:
		_finish(false, "tiempo agotado")
	if _role == "host" and Net.is_linked():
		_saw_input = _saw_input or Controls.just_pressed(1, Controls.ACTION)
		if Game.state.points[1] == 0:
			Game.state.points = [7, 9]
			Game._publish_state()


func _on_host_joined() -> void:
	_joins += 1
	_expect(Net.partner_name == "Leo", "nombre del cliente: " + Net.partner_name)


func _on_client_state() -> void:
	if _got_state or Game.state.points != [7, 9]:
		return
	_got_state = true
	# Mantiene la plaza ocupada para que el tercer portátil intente entrar.
	for i in 60:
		Game.send_player(1, Vector2(3, 4), 0, true)
		if i == 5:
			Input.action_press("p1_action")
		if i == 10:
			Input.action_release("p1_action")
		await get_tree().create_timer(0.2).timeout
	_finish(Net.is_linked(), "sigue conectado")


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_finish(false, what)


func _finish(ok: bool, detail: String) -> void:
	set_physics_process(false)
	print("[%s] %s: %s" % [_role, "OK" if ok else "FALLO", detail])
	Net.leave.call_deferred()
	get_tree().quit.call_deferred(0 if ok else 1)
