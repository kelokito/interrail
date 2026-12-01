extends Node
## Fotos del viaje importadas desde el ordenador.
##
## Se guarda una copia reducida en user://fotos/<parada>/, fuera del
## repositorio. Al volver a codificarlas se pierden los metadatos, incluida la
## ubicación GPS; antes se aplica la orientación EXIF para que no salgan giradas.

signal changed(stop_id: String)

const ROOT := "user://fotos"
const MAX_SIDE := 1600
const EXTENSIONS: Array[String] = ["jpg", "jpeg", "png", "webp"]

var _cache := {}


func folder(stop_id: String) -> String:
	return ROOT.path_join(stop_id.validate_filename())


func list(stop_id: String) -> PackedStringArray:
	var found := PackedStringArray()
	if DirAccess.dir_exists_absolute(folder(stop_id)):
		for file in DirAccess.get_files_at(folder(stop_id)):
			if file.get_extension().to_lower() == "jpg":
				found.append(folder(stop_id).path_join(file))
	found.sort()
	return found


## Importa una foto. Devuelve "" si todo va bien o un mensaje de error.
func import_photo(stop_id: String, source: String) -> String:
	var file_name := source.get_file()
	var extension := source.get_extension().to_lower()
	if extension in ["heic", "heif"]:
		return "%s es HEIC (iPhone). Conviértela antes a JPG." % file_name
	if not extension in EXTENSIONS:
		return "%s no es JPG, PNG ni WebP." % file_name
	var image := Image.new()
	if image.load(source) != OK or image.is_empty():
		return "No se ha podido abrir %s." % file_name
	if extension in ["jpg", "jpeg"]:
		apply_orientation(image, read_exif_orientation(source))
	var longest := maxi(image.get_width(), image.get_height())
	if longest > MAX_SIDE:
		var ratio := float(MAX_SIDE) / longest
		image.resize(maxi(1, roundi(image.get_width() * ratio)),
			maxi(1, roundi(image.get_height() * ratio)), Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGB8)
	if DirAccess.make_dir_recursive_absolute(folder(stop_id)) != OK:
		return "No se ha podido crear la carpeta de fotos."
	var stamp := int(Time.get_unix_time_from_system() * 1000.0)
	var target := ""
	while target.is_empty() or FileAccess.file_exists(target):
		target = folder(stop_id).path_join("%d.jpg" % stamp)
		stamp += 1
	if image.save_jpg(target, 0.88) != OK:
		return "No se ha podido guardar %s." % file_name
	changed.emit(stop_id)
	return ""


## Importa varias fotos y avisa del resultado.
func import_many(stop_id: String, sources: PackedStringArray) -> void:
	var imported := 0
	for source in sources:
		var error := import_photo(stop_id, source)
		if error.is_empty():
			imported += 1
		else:
			Overlay.toast(error, 5.0)
	if imported > 0:
		Overlay.toast("1 foto añadida" if imported == 1 else "%d fotos añadidas" % imported)


## Borra solo la copia del juego; la foto original no se toca.
func remove(stop_id: String, path: String) -> void:
	if path.get_base_dir() == folder(stop_id) and DirAccess.remove_absolute(path) == OK:
		_cache.erase(path)
		changed.emit(stop_id)


func texture(path: String) -> Texture2D:
	if not _cache.has(path):
		var image := Image.new()
		if image.load(path) != OK:
			return null
		_cache[path] = ImageTexture.create_from_image(image)
	return _cache[path]


func apply_orientation(image: Image, orientation: int) -> void:
	match orientation:
		2:
			image.flip_x()
		3:
			image.rotate_180()
		4:
			image.flip_y()
		5:
			image.rotate_90(CLOCKWISE)
			image.flip_x()
		6:
			image.rotate_90(CLOCKWISE)
		7:
			image.rotate_90(CLOCKWISE)
			image.flip_y()
		8:
			image.rotate_90(COUNTERCLOCKWISE)


## Lee la etiqueta de orientación (0x0112) de un JPEG. Godot no la aplica solo.
func read_exif_orientation(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 1
	file.big_endian = true
	if file.get_length() < 4 or file.get_16() != 0xFFD8:
		return 1
	while file.get_position() + 4 <= file.get_length():
		var marker := file.get_16()
		var size := file.get_16()
		if (marker & 0xFF00) != 0xFF00 or marker == 0xFFDA or size < 2:
			return 1
		var next := file.get_position() + size - 2
		if marker == 0xFFE1 and size >= 16:
			var data := file.get_buffer(size - 2)
			if data.size() > 14 and data.slice(0, 4).get_string_from_ascii() == "Exif":
				return _orientation_from_tiff(data.slice(6))
		file.seek(next)
	return 1


func _orientation_from_tiff(tiff: PackedByteArray) -> int:
	var little := tiff[0] == 0x49
	var start := _tiff_int(tiff, 4, 4, little)
	if start < 8 or start + 2 > tiff.size():
		return 1
	for i in _tiff_int(tiff, start, 2, little):
		var entry := start + 2 + i * 12
		if entry + 12 > tiff.size():
			break
		if _tiff_int(tiff, entry, 2, little) == 0x0112:
			return _tiff_int(tiff, entry + 8, 2, little)
	return 1


func _tiff_int(data: PackedByteArray, at: int, bytes: int, little: bool) -> int:
	var value := 0
	if at + bytes > data.size():
		return 0
	for i in bytes:
		value |= data[at + i] << (8 * (i if little else bytes - 1 - i))
	return value
