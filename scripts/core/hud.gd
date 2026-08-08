extends CanvasLayer

@onready var score_label: Label = %ScoreLabel
@onready var distance_label: Label = %DistanceLabel
@onready var item_label: Label = %ItemLabel
@onready var shield_label: Label = %ShieldLabel
@onready var pause_button: Button = %PauseButton
@onready var level_label: Label = %LevelLabel
@onready var goal_label: Label = %GoalLabel
@onready var progress_bar: ProgressBar = %ProgressBar
@onready var intro_label: Label = %IntroLabel
@onready var turbo_label: Label = %TurboLabel
@onready var speed_label: Label = %SpeedLabel
@onready var remaining_label: Label = %RemainingLabel
@onready var tutorial_label: Label = %TutorialLabel

var _turbo_remaining: float = 0.0
var _shield_remaining: float = 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	var current_scene := get_tree().current_scene
	if current_scene != null:
		LevelFlowManager.sync_with_scene(current_scene.scene_file_path)
	_style_button_line_hover(pause_button)
	pause_button.pressed.connect(_on_pause_pressed)

	if EventBus.has_signal("player_died"):
		EventBus.player_died.connect(_on_player_died)

	if not EventBus.item_collected.is_connected(_on_item_collected):
		EventBus.item_collected.connect(_on_item_collected)

	EventBus.score_updated.connect(_on_score_updated)
	EventBus.distance_updated.connect(_on_distance_updated)
	EventBus.shield_changed.connect(_on_shield_changed)
	EventBus.item_stored.connect(_on_item_stored)
	EventBus.item_used.connect(_on_item_used)
	EventBus.effect_started.connect(_on_effect_started)
	EventBus.effect_ended.connect(_on_effect_ended)

	_on_score_updated(ScoreManager.score)
	_on_distance_updated(ScoreManager.distance)
	_on_shield_changed(false)
	_setup_level_info()

	item_label.visible = false
	shield_label.visible = false
	turbo_label.visible = false
	intro_label.visible = false
	tutorial_label.visible = false

func _process(delta: float) -> void:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return
	var player := current_scene.find_child("player", true, false) as PlayerControllerBase
	if player:
		speed_label.text = "%d km/h" % int(player.current_speed * 3.6)
	if get_tree().paused:
		return
	if _turbo_remaining > 0.0:
		_turbo_remaining = maxf(_turbo_remaining - delta, 0.0)
		turbo_label.text = "Turbo: %.1f s" % _turbo_remaining
	if _shield_remaining > 0.0:
		_shield_remaining = maxf(_shield_remaining - delta, 0.0)
		shield_label.text = "Escudo: %.1f s" % _shield_remaining

func _on_score_updated(score: int):
	score_label.text = " %d" % score

func _on_distance_updated(distance: float):
	distance_label.text = "%d m" % int(distance)
	progress_bar.value = distance
	var remaining := maxf(LevelFlowManager.get_current_goal() - distance, 0.0)
	remaining_label.text = "Faltan %d m" % int(ceil(remaining))

func _setup_level_info() -> void:
	var level_number := LevelFlowManager.get_current_level_number()
	var level_count := LevelFlowManager.get_level_count()
	var goal := LevelFlowManager.get_current_goal()
	level_label.text = "Nivel %d/%d" % [level_number, level_count]
	goal_label.text = "Objetivo: %d m" % int(goal)
	progress_bar.min_value = 0.0
	progress_bar.max_value = goal
	progress_bar.value = ScoreManager.distance

func run_countdown() -> void:
	pause_button.disabled = true
	intro_label.text = "NIVEL %d\n%s\nObjetivo: %d m" % [
		LevelFlowManager.get_current_level_number(),
		LevelFlowManager.get_current_level_name(),
		int(LevelFlowManager.get_current_goal())
	]
	intro_label.visible = true
	intro_label.modulate.a = 1.0
	if Settings.tutorial_enabled and LevelFlowManager.get_current_level_number() == 1:
		tutorial_label.text = "A / D o flechas: girar     ESPACIO: usar objeto     ESC: pausa"
		tutorial_label.visible = true
	await get_tree().create_timer(1.2, true).timeout
	for count in range(3, 0, -1):
		intro_label.text = str(count)
		await get_tree().create_timer(0.7, true).timeout
	intro_label.text = "¡YA!"
	await get_tree().create_timer(0.55, true).timeout
	intro_label.visible = false
	pause_button.disabled = false
	if tutorial_label.visible:
		_hide_tutorial_later()

func _hide_tutorial_later() -> void:
	await get_tree().create_timer(4.0, false).timeout
	tutorial_label.visible = false

func _on_item_collected(_item_id: String, display_name: String, _duration: float) -> void:
	item_label.visible = true
	item_label.text = "%s listo · ESPACIO" % display_name

func _on_item_stored(_item_id: String, display_name: String) -> void:
	item_label.visible = true
	item_label.text = "%s listo · ESPACIO" % display_name

func _on_item_used(_item_id: String) -> void:
	item_label.visible = false

func _on_effect_started(item_id: String, duration: float) -> void:
	if item_id == "turbo":
		_turbo_remaining = duration
		turbo_label.visible = true
	elif item_id == "shield":
		_shield_remaining = duration
		shield_label.visible = true

func _on_effect_ended(item_id: String) -> void:
	if item_id == "turbo":
		_turbo_remaining = 0.0
		turbo_label.visible = false
	elif item_id == "shield":
		_shield_remaining = 0.0
		shield_label.visible = false

func _on_shield_changed(active: bool):
	shield_label.visible = active
	if active and _shield_remaining <= 0.0:
		shield_label.text = "Escudo activo"

func _on_pause_pressed() -> void:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return
	var pause_menu := current_scene.find_child("PauseMenu", true, false)
	if pause_menu == null:
		push_error("No se encontró PauseMenu")
		return

	if GameStateManager.current_state == GameStateManager.GameState.PAUSED:
		pause_menu.call("hide_pause")
	else:
		pause_menu.call("show_pause")

func _style_button_line_hover(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())

	var h := StyleBoxFlat.new()
	h.bg_color = Color(0, 0, 0, 0)
	h.border_width_bottom = 0
	h.border_color = Color("472800ff")
	btn.add_theme_stylebox_override("hover", h)

func _on_player_died() -> void:
	visible = false
	if GameStateManager.has_method("change_state"):
		GameStateManager.change_state(GameStateManager.GameState.GAME_OVER)

	var current_scene := get_tree().current_scene
	if current_scene == null:
		return
	var game_over := current_scene.find_child("GameOver", true, false)
	if game_over and game_over.has_method("show_game_over"):
		game_over.show_game_over()
	else:
		push_error("No se encontró GameOver o no tiene show_game_over()")
