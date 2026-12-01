extends Node
## Pruebas sin ventana: datos del viaje, mapas, fotos, guardado y minijuegos.
## Se lanzan con tests/run_tests.sh

const TEST_STOP := "prueba_automatica"

var _failures := 0
var _checks := 0


func _ready() -> void:
	_test_trip()
	_test_maps()
	_test_photos()
	_test_save()
	_test_progress()
	_test_pairing()
	await _test_minigames()
	print("%d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(condition: bool, what: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALLO: ", what)


func _test_trip() -> void:
	var order := PackedStringArray()
	for stop: Dictionary in Game.stops:
		order.append(stop.nombre)
	check(", ".join(order) == "Barcelona, Ámsterdam, Bruselas, Luxemburgo, Estrasburgo, Basilea, " \
		+ "Salzburgo, Bled, Zagreb, Hvar, Split, Barcelona", "orden de la ruta: " + ", ".join(order))
	var ids := {}
	for i in Game.stops.size():
		var stop: Dictionary = Game.stops[i]
		check(not ids.has(stop.id), "id repetido: " + stop.id)
		ids[stop.id] = true
		check(not stop.personaje.frases.is_empty(), "%s no tiene frases" % stop.id)
		var landmark := Landmarks.build(stop.monumento, Vector2(8, 4))
		check(landmark.get_child_count() > 0, "%s: monumento vacío" % stop.id)
		landmark.free()
		if i < Game.stops.size() - 1:
			check(stop.has("salida") and Game.leg_km(i) > 10.0, "%s: trayecto no válido" % stop.id)
			check(EuropeMap.leg(i).size() == stop.salida.size(), "%s: tramos del mapa" % stop.id)
		var game: Dictionary = stop.get("minijuego", {})
		if game.is_empty():
			continue
		check(Minigame.TYPES.has(game.tipo), "%s: tipo de minijuego desconocido" % stop.id)
		for icon: String in game.get("buenos", []) + game.get("malos", []):
			check(Sprites.ICONS.has(icon), "%s: icono desconocido %s" % [stop.id, icon])
		for question: Dictionary in game.get("preguntas", []):
			check(question.opciones.size() == 3 and int(question.correcta) in range(3), "pregunta mal: " + question.texto)
	check(absf(Game.leg_km(0) - 1235.0) < 30.0, "Barcelona-Ámsterdam: %f km" % Game.leg_km(0))
	for outline: Array in [EuropeShapes.MAINLAND] + EuropeShapes.ISLANDS:
		var points := PackedVector2Array()
		for i in range(0, outline.size(), 2):
			points.append(Vector2(outline[i], outline[i + 1]))
		check(not Geometry2D.triangulate_polygon(points).is_empty(), "costa con líneas cruzadas")


func _test_maps() -> void:
	for stop: Dictionary in Game.stops:
		var map := CityMap.load_map(stop.mapa)
		check(map.rows.size() == CityMap.HEIGHT, "%s: %d filas" % [stop.mapa, map.rows.size()])
		for row in map.rows:
			check(row.length() == CityMap.WIDTH, "%s: fila de %d columnas" % [stop.mapa, row.length()])
			for symbol in row:
				check(symbol in CityMap.GROUND + CityMap.BLOCKING + "12NJO*", "%s: símbolo %s" % [stop.mapa, symbol])
		for symbol: String in ["1", "2", "N", "J", "O"]:
			check(map.find_all(symbol).size() == 1, "%s: debe haber un solo %s" % [stop.mapa, symbol])
		check(map.find_all("*").size() == Game.POSTCARDS_PER_CITY, "%s: debe haber 3 postales" % stop.mapa)
		for symbol: String in ["M", "E"]:
			var rects := map.rectangles(symbol)
			check(rects.size() == 1 and rects[0].get_area() == map.find_all(symbol).size(), "%s: %s no es un rectángulo" % [stop.mapa, symbol])

		var reached := _flood(map, map.find("1"))
		check(reached.has(map.find("2")), "%s: jugadores separados" % stop.mapa)
		for card in map.find_all("*"):
			check(reached.has(card), "%s: postal inalcanzable en %s" % [stop.mapa, card])
		for symbol: String in ["N", "J", "O"]:
			check(_neighbour_reached(reached, map.find(symbol)), "%s: no se llega a %s" % [stop.mapa, symbol])
		var station := map.rectangles("E")[0]
		check(reached.has(Vector2i(station.position.x + station.size.x / 2, station.end.y)), "%s: no se llega a la estación" % stop.mapa)


func _flood(map: CityMap, start: Vector2i) -> Dictionary:
	var reached := {start: true}
	var pending: Array[Vector2i] = [start]
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			# Los personajes y el caballete también ocupan su casilla.
			if not reached.has(next) and not map.is_blocked(next.x, next.y) and not map.at(next.x, next.y) in "NJO":
				reached[next] = true
				pending.append(next)
	return reached


func _neighbour_reached(reached: Dictionary, cell: Vector2i) -> bool:
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if reached.has(cell + step):
			return true
	return false


## Un JPEG con orientación EXIF 6 está tumbado y debe guardarse de pie.
func _test_photos() -> void:
	var source := OS.get_user_data_dir().path_join("prueba_exif.jpg")
	var image := Image.create(40, 20, false, Image.FORMAT_RGB8)
	image.fill(Color.BLUE)
	image.fill_rect(Rect2i(0, 0, 20, 20), Color.RED)
	var jpeg := image.save_jpg_to_buffer(0.95)
	for little: bool in [true, false]:
		var exif := PackedByteArray([0xFF, 0xE1, 0, 34]) + "Exif".to_ascii_buffer() + PackedByteArray([0, 0])
		if little:
			exif += PackedByteArray([0x49, 0x49, 0x2A, 0, 8, 0, 0, 0, 1, 0, 0x12, 1, 3, 0, 1, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0])
		else:
			exif += PackedByteArray([0x4D, 0x4D, 0, 0x2A, 0, 0, 0, 8, 0, 1, 1, 0x12, 0, 3, 0, 0, 0, 1, 0, 6, 0, 0, 0, 0, 0, 0])
		var file := FileAccess.open(source, FileAccess.WRITE)
		file.store_buffer(jpeg.slice(0, 2) + exif + jpeg.slice(2))
		file.close()
		check(Photos.read_exif_orientation(source) == 6, "orientación EXIF")
		check(Photos.import_photo(TEST_STOP, source) == "", "importar JPEG")
	var photos := Photos.list(TEST_STOP)
	check(photos.size() == 2, "deben quedar dos fotos, hay %d" % photos.size())
	for path in photos:
		var saved := Image.load_from_file(path)
		check(saved.get_size() == Vector2i(20, 40), "tamaño tras girar: %s" % saved.get_size())
		check(saved.get_pixel(10, 5).r > 0.7 and saved.get_pixel(10, 35).b > 0.7, "giro en sentido correcto")
		check(Photos.read_exif_orientation(path) == 1, "la copia no debe conservar EXIF")
		Photos.remove(TEST_STOP, path)
	check(Photos.list(TEST_STOP).is_empty(), "borrar fotos")
	check(Photos.import_photo(TEST_STOP, "/x/foto.heic").contains("HEIC"), "aviso HEIC")
	check(Photos.import_photo(TEST_STOP, "/x/notas.txt") != "", "rechaza otros formatos")
	DirAccess.remove_absolute(source)
	DirAccess.remove_absolute(Photos.folder(TEST_STOP))


func _test_save() -> void:
	var state := Game.new_state(["Ana", "Leo"])
	state.stop = 4
	state.points = [12, 30]
	state.stamps = {"barcelona": 3}
	state.postcards = {"barcelona": [0, 2]}
	var loaded := Game.sanitize(JSON.parse_string(JSON.stringify(state)))
	check(loaded == state, "guardar y cargar conserva la partida: %s" % loaded)
	check(Game.sanitize("basura").is_empty() and Game.sanitize({}).is_empty(), "rechaza guardados no válidos")
	var odd := Game.sanitize({"stop": 999, "names": 3, "points": [-5, 1], "stamps": {"nada": 2, "bled": 9}, "postcards": {"bled": [1, 1, 7]}})
	check(odd.stop == Game.stops.size() - 1 and odd.points == [0, 1], "corrige valores imposibles")
	check(odd.stamps == {"bled": 3} and odd.postcards == {"bled": [1]}, "limpia sellos y postales")


func _test_progress() -> void:
	Game.state = Game.new_state(["Ana", "Leo"])
	check(not Game.can_travel(), "sin sello no se viaja")
	Game.state.stamps["barcelona"] = 1
	check(Game.can_travel(), "con sello se viaja")
	Game.state.stop = Game.stops.size() - 1
	check(not Game.can_travel() and Game.next_stop().is_empty(), "la última parada no tiene siguiente")
	Game.state = Game.new_state(["Ana", "Leo"])


func _test_pairing() -> void:
	var partner := "a".repeat(64)
	var stranger := "b".repeat(64)
	Net.forget_paired()
	Net._only_paired = true
	check(Net._machine_allowed(partner), "sin emparejar entra el primero")
	Net._remember_machine(Net.machine_id(), "Yo")
	check(Net.paired_name() == "", "probar en el mismo equipo no lo empareja")
	Net._remember_machine(partner, "Leo")
	check(Net.paired_name() == "Leo", "recuerda el portátil emparejado")
	check(Net._machine_allowed(partner) and Net._machine_allowed(Net.machine_id()), "acepta al emparejado y al propio")
	check(not Net._machine_allowed(stranger), "rechaza otro portátil")
	Net._remember_machine(stranger, "Intruso")
	check(Net.paired_name() == "Leo", "no sustituye el emparejamiento")
	Net._only_paired = false
	check(Net._machine_allowed(stranger), "con la opción desactivada basta el código")
	Net.forget_paired()
	check(Net.paired_name() == "", "olvidar el portátil")
	check(Net.new_code().length() == Net.CODE_LENGTH and Net.new_code() != Net.new_code(), "códigos aleatorios")


## Juega cada minijuego entero con pulsaciones aleatorias y comprueba que
## termina y que otro equipo puede reproducir su estado.
func _test_minigames() -> void:
	const STEP := 1.0 / 60.0
	for stop: Dictionary in Game.stops:
		if not stop.has("minijuego"):
			continue
		var games: Array[Minigame] = []
		for i in 2:
			var view := PixelView.new()
			var hud := Control.new()
			add_child(view)
			view.add_child(hud)
			var game := Minigame.create(stop.minijuego)
			game.stop = stop
			game.view = view
			view.world.add_child(game)
			game.build(hud)
			games.append(game)
		var steps := 0
		while not games[0].is_finished() and steps < 60 * 120:
			for slot in 2:
				Controls._held[slot] = randi() % 32
				Controls._edges[slot] = randi() % 32 if randf() < 0.1 else 0
			games[0].elapsed += STEP
			games[0].simulate(STEP)
			games[1].elapsed = games[0].elapsed
			games[1].unpack(games[0].pack())
			if steps % 10 == 0:
				games[0].render(STEP)
				games[1].render(STEP)
			steps += 1
		check(games[0].is_finished(), "%s: el minijuego termina" % stop.id)
		check(games[1].pack() == games[0].pack(), "%s: el estado se replica" % stop.id)
		check(games[0].pack().to_byte_array().size() < 1000, "%s: cabe en un paquete" % stop.id)
		check(games[0].earned_stars() in [1, 2, 3], "%s: estrellas" % stop.id)
		games[1].unpack(PackedFloat32Array([1.0]))  # un paquete corrupto no debe romper nada
		for game in games:
			game.view.queue_free()
		await get_tree().process_frame
