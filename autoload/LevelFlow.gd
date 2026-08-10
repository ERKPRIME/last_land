extends Node
class_name LevelFlow

const LEVEL_SCENES := [
	"res://scenes/levels/Level_01_Water.tscn",
	"res://scenes/levels/Level_02_Islands.tscn",
	"res://scenes/levels/Level_03_Snow.tscn"
]

const LEVEL_GOALS := [100.0, 200.0, 300.0]
const LEVEL_NAMES := ["Aguas abiertas", "Islas perdidas", "Tormenta final"]
# Solo el nivel final tiene un evento previo a la meta.
# Un valor negativo significa que el nivel no genera una cueva.
const LEVEL_CAVE_TRIGGER_DISTANCES := [-1.0, -1.0, 220.0]

var current_level: int = 0

func get_current_scene_path() -> String:
	return LEVEL_SCENES[current_level]

func get_current_goal() -> float:
	return LEVEL_GOALS[current_level]

func get_current_cave_trigger_distance() -> float:
	return LEVEL_CAVE_TRIGGER_DISTANCES[current_level]

func get_current_level_number() -> int:
	return current_level + 1

func get_level_count() -> int:
	return LEVEL_SCENES.size()

func get_current_level_name() -> String:
	return LEVEL_NAMES[current_level]

func is_last_level() -> bool:
	return current_level == LEVEL_SCENES.size() - 1

func sync_with_scene(scene_path: String) -> void:
	var scene_index := LEVEL_SCENES.find(scene_path)
	if scene_index >= 0:
		current_level = scene_index

func load_current_level() -> void:
	ScoreManager.reset()
	SaveManager.mark_level_started(current_level)
	GameStateManager.change_state(GameStateManager.GameState.STORY)

	var sm := get_node_or_null("/root/SceneManager")
	if sm and sm.has_method("change_scene"):
		sm.change_scene(get_current_scene_path())
	else:
		get_tree().change_scene_to_file(get_current_scene_path())

func load_level(level_index: int) -> void:
	current_level = clampi(level_index, 0, SaveManager.highest_unlocked_level)
	load_current_level()

func next_level() -> bool:
	if current_level < LEVEL_SCENES.size() - 1:
		current_level += 1
		SaveManager.unlock_level(current_level)
		load_current_level()
		return true
	return false

func restart_level() -> void:
	# importante: reset antes del reload
	ScoreManager.reset()
	get_tree().reload_current_scene()

func reset_run() -> void:
	current_level = 0
