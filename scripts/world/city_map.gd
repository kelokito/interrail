class_name CityMap
## Lee un mapa de texto de data/mapas (la leyenda está en LEYENDA.md).

const WIDTH := 30
const HEIGHT := 18
const GROUND := ".,sf~="
const BLOCKING := "T~lbvABCDME"

var rows := PackedStringArray()


static func load_map(map_name: String) -> CityMap:
	var result := CityMap.new()
	var text := FileAccess.get_file_as_string("res://data/mapas/%s.txt" % map_name)
	for line in text.replace("\r", "").split("\n", false):
		result.rows.append(line)
	return result


## Símbolo de una casilla. Fuera del mapa se repite la casilla del borde.
func at(x: int, y: int) -> String:
	return rows[clampi(y, 0, rows.size() - 1)][clampi(x, 0, WIDTH - 1)]


func is_blocked(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= WIDTH or y >= rows.size() or at(x, y) in BLOCKING


## Suelo de una casilla; bajo los objetos se deduce de sus vecinas.
func ground(x: int, y: int) -> String:
	var symbol := at(x, y)
	if symbol in GROUND:
		return "." if symbol == "f" else symbol
	if symbol == "v":
		return "~"
	if symbol == "T":
		return "." if not _near(x, y, ",") or _near(x, y, ".") else ","
	if symbol == "M" and _touches_water(x, y):
		return "~"
	for option: String in [",", "s", "."]:
		if _near(x, y, option):
			return option
	return ","


func _near(x: int, y: int, symbol: String) -> bool:
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if at(x + offset.x, y + offset.y) == symbol:
			return true
	return false


## ¿El monumento está rodeado de agua, como la isla de Bled?
func _touches_water(x: int, y: int) -> bool:
	while at(x, y + 1) == at(x, y) and y < rows.size() - 1:
		y += 1
	return at(x, y + 1) == "~"


func find_all(symbol: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == symbol:
				found.append(Vector2i(x, y))
	return found


func find(symbol: String) -> Vector2i:
	var found := find_all(symbol)
	return found[0] if not found.is_empty() else Vector2i(-1, -1)


## Rectángulos formados por casillas contiguas del mismo símbolo.
func rectangles(symbol: String) -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	for cell in find_all(symbol):
		var used := false
		for rect in result:
			used = used or rect.has_point(cell)
		if used:
			continue
		var size := Vector2i.ONE
		while cell.x + size.x < WIDTH and at(cell.x + size.x, cell.y) == symbol:
			size.x += 1
		while cell.y + size.y < rows.size() and at(cell.x, cell.y + size.y) == symbol:
			size.y += 1
		result.append(Rect2i(cell, size))
	return result


static func center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0, cell.y + 0.5)


static func rect_center(rect: Rect2i) -> Vector3:
	return Vector3(rect.position.x + rect.size.x / 2.0, 0, rect.position.y + rect.size.y / 2.0)
