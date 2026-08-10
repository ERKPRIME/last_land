extends Control

@onready var next_btn: Button = %NextButton
@onready var retry_btn: Button = %RetryButton
@onready var menu_btn: Button = %MenuButton
@onready var title_label: Label = %Title

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false

	if not next_btn.pressed.is_connected(_on_next_pressed):
		next_btn.pressed.connect(_on_next_pressed)
	if not retry_btn.pressed.is_connected(_on_retry_pressed):
		retry_btn.pressed.connect(_on_retry_pressed)
	if not menu_btn.pressed.is_connected(_on_menu_pressed):
		menu_btn.pressed.connect(_on_menu_pressed)

func show_victory() -> void:
	if LevelFlowManager.is_last_level():
		title_label.text = "CAMPAÑA COMPLETADA"
		next_btn.tooltip_text = "Volver al menú principal"
	else:
		title_label.text = "NIVEL %d COMPLETADO" % LevelFlowManager.get_current_level_number()
		next_btn.tooltip_text = "Siguiente nivel"
	visible = true
	z_index = 999
	GameStateManager.change_state(GameStateManager.GameState.VICTORY)

func _get_level_flow() -> Node:
	var lf := get_node_or_null("/root/LevelFlowManager")
	if lf == null:
		lf = get_node_or_null("/root/LevelFlow")
	return lf

func _on_next_pressed() -> void:
	visible = false

	var lf := _get_level_flow()
	if lf and lf.has_method("next_level"):
		var has_next: bool = lf.call("next_level")
		if not has_next:
			lf.call("reset_run")
			GameStateManager.change_state(GameStateManager.GameState.MENU)
			SceneManager.change_scene("res://scenes/menus/MainMenu.tscn")
	else:
		push_error("[VictoryMenu] No existe LevelFlow autoload")

func _on_retry_pressed() -> void:
	visible = false
	GameStateManager.change_state(GameStateManager.GameState.STORY)

	var lf := _get_level_flow()
	if lf and lf.has_method("restart_level"):
		lf.call("restart_level")
	else:
		push_error("[VictoryMenu] LevelFlow no tiene restart_level()")

func _on_menu_pressed() -> void:
	visible = false
	GameStateManager.change_state(GameStateManager.GameState.MENU)

	var lf := _get_level_flow()
	if lf and lf.has_method("reset_run"):
		lf.call("reset_run")

	SceneManager.change_scene("res://scenes/menus/MainMenu.tscn")
