extends LevelRunController
class_name Level03Controller

@export var CaveRevealDistance: float = 310.0
@export var FreezeDuration: float = 3.0

@onready var Player: CharacterBody3D = $BoatPivot/player
@onready var Cave: Node3D = $FinalCave
@onready var SnowParticles: GPUParticles3D = $SnowParticles
@onready var FreezeOverlay: ColorRect = $EndingUI/FreezeOverlay
@onready var EndingText: Label = $EndingUI/EndingText

var CaveRevealed: bool = false
var EndingStarted: bool = false

func _ready() -> void:
	super._ready()
	Cave.visible = false
	var OriginalBoat := Player.find_child("ship-medium2", true, false)
	if OriginalBoat:
		OriginalBoat.visible = false
	FreezeOverlay.modulate.a = 0.0
	EndingText.modulate.a = 0.0

func _process(_delta: float) -> void:
	SnowParticles.global_position.x = Player.global_position.x
	SnowParticles.global_position.z = Player.global_position.z + 25.0
	if EndingStarted or not is_inside_tree():
		return
	if GameStateManager.current_state != GameStateManager.GameState.STORY:
		return

	var Distance := ScoreManager.get_distance()
	if not CaveRevealed and Distance >= CaveRevealDistance:
		_reveal_cave()
	if Distance >= LevelFlowManager.get_current_goal():
		_start_freezing_ending()

func _reveal_cave() -> void:
	CaveRevealed = true
	Cave.global_position = Vector3(0.0, 0.0, Player.global_position.z + 105.0)
	Cave.visible = true

func _start_freezing_ending() -> void:
	EndingStarted = true
	finished = true
	Player.set_physics_process(false)
	Player.velocity = Vector3.ZERO

	var TweenSequence := create_tween()
	TweenSequence.set_parallel(true)
	TweenSequence.tween_property(FreezeOverlay, "modulate:a", 0.88, FreezeDuration)
	TweenSequence.tween_property(EndingText, "modulate:a", 1.0, FreezeDuration * 0.55)
	await TweenSequence.finished

	GameStateManager.change_state(GameStateManager.GameState.GAME_OVER)
	var GameOverMenu := find_child("GameOver", true, false)
	if GameOverMenu and GameOverMenu.has_method("show_game_over"):
		GameOverMenu.show_game_over()
