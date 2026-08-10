extends Node

const SAVE_PATH := "user://savegame.cfg"

var high_score: int = 0
var best_distance: float = 0.0
var highest_unlocked_level: int = 0
var last_level: int = 0

func _ready() -> void:
	load_game()
	EventBus.game_over.connect(_on_run_finished)
	EventBus.game_won.connect(_on_level_won)

func load_game() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	high_score = maxi(int(file.get_value("records", "high_score", 0)), 0)
	best_distance = maxf(float(file.get_value("records", "best_distance", 0.0)), 0.0)
	highest_unlocked_level = maxi(int(file.get_value("progress", "highest_unlocked_level", 0)), 0)
	last_level = clampi(int(file.get_value("progress", "last_level", 0)), 0, highest_unlocked_level)

func save_game() -> void:
	var file := ConfigFile.new()
	file.set_value("records", "high_score", high_score)
	file.set_value("records", "best_distance", best_distance)
	file.set_value("progress", "highest_unlocked_level", highest_unlocked_level)
	file.set_value("progress", "last_level", last_level)
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_error("SaveManager: no se pudo guardar la partida (%s)" % error_string(error))

func record_current_run() -> void:
	high_score = maxi(high_score, ScoreManager.get_score())
	best_distance = maxf(best_distance, ScoreManager.get_distance())

func mark_level_started(level_index: int) -> void:
	last_level = clampi(level_index, 0, highest_unlocked_level)
	save_game()

func unlock_level(level_index: int) -> void:
	highest_unlocked_level = maxi(highest_unlocked_level, level_index)
	last_level = highest_unlocked_level
	save_game()

func has_continue() -> bool:
	return highest_unlocked_level > 0

func _on_run_finished() -> void:
	record_current_run()
	save_game()

func _on_level_won() -> void:
	record_current_run()
	var next_level := mini(LevelFlowManager.current_level + 1, LevelFlowManager.get_level_count() - 1)
	unlock_level(next_level)
