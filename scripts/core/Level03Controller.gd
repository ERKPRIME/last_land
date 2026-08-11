extends LevelRunController
class_name Level03Controller

@export var FreezeDuration: float = 3.0

@onready var Player: CharacterBody3D = $BoatPivot/player
@onready var Cave: Node3D = $FinalCave
@onready var SnowStorm: CPUParticles3D = $SnowStorm
@onready var FreezeOverlay: ColorRect = $EndingUI/FreezeOverlay
@onready var EndingText: Label = $EndingUI/EndingText
@onready var WorldEnvironmentNode: WorldEnvironment = $WorldEnvironment
@onready var Sun: DirectionalLight3D = $sun

var CaveRevealed: bool = false
var EndingStarted: bool = false
var StormStage: int = -1

func _ready() -> void:
	super._ready()
	Cave.visible = false
	var OriginalBoat := Player.find_child("ship-medium2", true, false) as Node3D
	if OriginalBoat:
		OriginalBoat.visible = false
	var SnowSled := Player.find_child("SnowSubmarine", true, false) as Node3D
	if SnowSled:
		SnowSled.visible = true
	FreezeOverlay.modulate.a = 0.0
	EndingText.modulate.a = 0.0

func _process(_delta: float) -> void:
	SnowStorm.global_position = Player.global_position + Vector3(0.0, 12.0, 18.0)
	if EndingStarted or not is_inside_tree():
		return
	if GameStateManager.current_state != GameStateManager.GameState.STORY:
		return

	var Distance := ScoreManager.get_distance()
	_update_winter_storm(Distance)
	var CaveRevealDistance := LevelFlowManager.get_current_cave_trigger_distance()
	if not CaveRevealed and Distance >= CaveRevealDistance:
		_reveal_cave()
	if Distance >= LevelFlowManager.get_current_goal():
		_start_freezing_ending()

func _reveal_cave() -> void:
	CaveRevealed = true
	# Aparece con mucha anticipacion y queda dentro al alcanzar la meta.
	Cave.global_position = Vector3(0.0, 0.0, Player.global_position.z + 155.0)
	Cave.visible = true

func _update_winter_storm(Distance: float) -> void:
	var Goal := maxf(LevelFlowManager.get_current_goal(), 1.0)
	var Progress := clampf(Distance / Goal, 0.0, 1.0)
	var StormStrength := smoothstep(0.0, 1.0, Progress)

	# CPUParticles3D no tiene amount_ratio. Se cambia amount solo al entrar
	# en una nueva etapa para evitar reiniciar el sistema cada fotograma.
	var NewStormStage: int = mini(int(floor(Progress * 4.0)), 3)
	if NewStormStage != StormStage:
		StormStage = NewStormStage
		var StormAmounts: Array[int] = [700, 1050, 1400, 1800]
		SnowStorm.amount = StormAmounts[StormStage]

	if WorldEnvironmentNode.environment:
		WorldEnvironmentNode.environment.fog_density = lerpf(0.014, 0.06, StormStrength)
		WorldEnvironmentNode.environment.fog_aerial_perspective = lerpf(0.45, 1.0, StormStrength)
	Sun.light_energy = lerpf(0.9, 0.22, StormStrength)

	# La escarcha comienza a cerrar la vista durante el último cuarto.
	var FrostStrength := smoothstep(0.55, 1.0, Progress) * 0.5
	FreezeOverlay.modulate.a = maxf(FreezeOverlay.modulate.a, FrostStrength)

func _start_freezing_ending() -> void:
	EndingStarted = true
	finished = true
	Player.set_physics_process(false)
	Player.velocity = Vector3.ZERO
	EventBus.camera_shake.emit(2.5)

	var TweenSequence := create_tween()
	TweenSequence.set_parallel(true)
	TweenSequence.tween_property(FreezeOverlay, "modulate:a", 0.88, FreezeDuration)
	TweenSequence.tween_property(EndingText, "modulate:a", 1.0, FreezeDuration * 0.55)
	await TweenSequence.finished

	GameStateManager.change_state(GameStateManager.GameState.GAME_OVER)
	FreezeOverlay.visible = false
	EndingText.visible = false
	var GameOverMenu := find_child("GameOver", true, false)
	if GameOverMenu and GameOverMenu.has_method("show_game_over"):
		GameOverMenu.show_game_over("La cueva fue su último refugio…\nEl frío los alcanzó a todos.")
