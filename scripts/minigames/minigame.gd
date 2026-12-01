class_name Minigame
extends Node3D
## Base de los minijuegos.
##
## La autoridad (este equipo o el host) llama a simulate() y envía pack().
## El otro portátil recibe unpack(). Ambos llaman a render() para dibujar, así
## que el mismo minijuego sirve en local y en LAN sin cambios.
##
## Para crear uno nuevo: hereda de esta clase, apúntalo en TYPES y usa su
## nombre como "tipo" en el "minijuego" de una ciudad (data/viaje.json).

const TYPES := {
	"atrapa": "res://scripts/minigames/catch_game.gd",
	"carriles": "res://scripts/minigames/lanes_game.gd",
	"remo": "res://scripts/minigames/row_game.gd",
	"trivia": "res://scripts/minigames/quiz_game.gd",
}

var config := {}
var stop := {}
var view: PixelView
var scores: Array[int] = [0, 0]
var elapsed := 0.0


static func create(data: Dictionary) -> Minigame:
	var path: String = TYPES.get(data.get("tipo", ""), "")
	if path == "":
		return null
	var game: Minigame = load(path).new()
	game.config = data
	return game


# --- Lo que define cada minijuego ---

## Duración máxima en segundos.
func duration() -> float:
	return 40.0


## Puntos totales necesarios para 2 y 3 estrellas. Terminar ya da 1.
func star_goals() -> Array[int]:
	return [15, 30]


## Crea el decorado. `hud` es una capa 2D para los elementos propios.
func build(_hud: Control) -> void:
	pass


func simulate(_delta: float) -> void:
	pass


func is_finished() -> bool:
	return elapsed >= duration()


func pack() -> PackedFloat32Array:
	return PackedFloat32Array()


func unpack(_data: PackedFloat32Array) -> void:
	pass


func render(_delta: float) -> void:
	pass


# --- Utilidades ---

func earned_stars() -> int:
	var total := scores[0] + scores[1]
	var goals := star_goals()
	return 1 + int(total >= goals[0]) + int(total >= goals[1])


func progress() -> float:
	return clampf(elapsed / duration(), 0.0, 1.0)


func add_score(slot: int, amount: int) -> void:
	scores[slot] = maxi(0, scores[slot] + amount)


## Suaviza lo que llega por la red; la autoridad ya tiene el valor exacto.
func smooth(current: float, target: float, delta: float) -> float:
	if Game.is_authority() or absf(target - current) > 2.5:
		return target
	return lerpf(current, target, 1.0 - exp(-25.0 * delta))


## Color del tema de la ciudad, para reutilizarlo en el decorado.
func theme_color(key: String) -> Color:
	return Color(stop.tema[key] as String)


func add_shadow(radius := 0.45) -> MeshInstance3D:
	var shadow := Kit.tube(self, radius, radius, 0.02, Vector3.ZERO, Color(UI.INK, 0.35), "", 12)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(UI.INK, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shadow
