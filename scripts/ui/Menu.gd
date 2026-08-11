extends Control

@onready var btn_play: Button = %PlayButton
@onready var btn_exit: Button = %ExitButton
@onready var btn_options: Button = %OptionsButton
@onready var btn_continue: Button = %ContinueButton
@onready var record_label: Label = %RecordLabel
@onready var main_card: TextureRect = $TextureRect
@onready var options_panel: Panel = %OptionsPanel
@onready var volume_slider: HSlider = %VolumeSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var fullscreen_toggle: CheckButton = %FullscreenToggle
@onready var tutorial_toggle: CheckButton = %TutorialToggle
@onready var options_close_button: Button = %OptionsCloseButton

var play_started := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	modulate.a = 1.0
	play_started = false
	options_panel.visible = false
	volume_slider.value = Settings.master_vol * 100.0
	music_slider.value = Settings.music_vol * 100.0
	sfx_slider.value = Settings.sfx_vol * 100.0
	fullscreen_toggle.button_pressed = Settings.fullscreen
	tutorial_toggle.button_pressed = Settings.tutorial_enabled
	btn_continue.visible = SaveManager.has_continue()
	record_label.text = "Récord: %d  ·  Mejor distancia: %d m" % [SaveManager.high_score, int(SaveManager.best_distance)]

	_style_button_line_hover(btn_play)
	_style_button_line_hover(btn_exit)
	_style_button_line_hover(btn_options)
	_style_button_line_hover(btn_continue)

	if btn_play and not btn_play.pressed.is_connected(_on_play_pressed):
		btn_play.pressed.connect(_on_play_pressed)
	if btn_exit and not btn_exit.pressed.is_connected(_on_quit_pressed):
		btn_exit.pressed.connect(_on_quit_pressed)
	if btn_options and not btn_options.pressed.is_connected(_on_options_pressed):
		btn_options.pressed.connect(_on_options_pressed)
	if btn_continue and not btn_continue.pressed.is_connected(_on_continue_pressed):
		btn_continue.pressed.connect(_on_continue_pressed)
	volume_slider.value_changed.connect(_on_volume_changed)
	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	tutorial_toggle.toggled.connect(_on_tutorial_toggled)
	options_close_button.pressed.connect(_on_options_close_pressed)

func _process(_delta: float) -> void:
	pass


func _on_play_pressed() -> void:
	if play_started:
		return
	play_started = true
	_disable_buttons()
	visible = false
	get_tree().paused = false
	LevelFlowManager.reset_run()
	LevelFlowManager.load_current_level()

func _on_quit_pressed() -> void:
	_disable_buttons()
	get_tree().quit()

func _on_continue_pressed() -> void:
	if play_started:
		return
	play_started = true
	_disable_buttons()
	visible = false
	get_tree().paused = false
	LevelFlowManager.load_level(SaveManager.last_level)

func _on_options_pressed() -> void:
	main_card.visible = false
	options_panel.visible = true

func _on_options_close_pressed() -> void:
	Settings.save_settings()
	options_panel.visible = false
	main_card.visible = true

func _on_volume_changed(value: float) -> void:
	Settings.master_vol = value / 100.0
	Settings.apply_settings()

func _on_music_volume_changed(value: float) -> void:
	Settings.music_vol = value / 100.0
	Settings.apply_settings()

func _on_sfx_volume_changed(value: float) -> void:
	Settings.sfx_vol = value / 100.0
	Settings.apply_settings()

func _on_fullscreen_toggled(enabled: bool) -> void:
	Settings.fullscreen = enabled
	Settings.apply_settings()

func _on_tutorial_toggled(enabled: bool) -> void:
	Settings.tutorial_enabled = enabled

func _disable_buttons() -> void:
	if btn_play: btn_play.disabled = true
	if btn_continue: btn_continue.disabled = true
	if btn_exit: btn_exit.disabled = true
	if btn_options: btn_options.disabled = true

func _style_button_line_hover(btn: Button) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var h := StyleBoxFlat.new()
	h.bg_color = Color(0, 0, 0, 0)
	h.border_width_bottom = 3
	h.border_color = Color("472800ff")
	btn.add_theme_stylebox_override("hover", h)
