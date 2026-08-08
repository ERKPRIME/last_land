extends PlayerControllerBase
class_name BoatController

@export_group("Movement")
@export var turn_speed: float = 2.5
@export var drag: float = 4.0
@export var max_turn_angle: float = 60.0
@export var steering_response: float = 5.5
@export var steering_release: float = 7.5
@export var return_to_center_speed: float = 32.0
@export var min_x: float = -140.0
@export var max_x: float = 140.0
@export var fixed_start_y: float = 3.0

@export_group("Visual")
@export var visual_turn_strength: float = 0.4
@export var bob_amount: float = 0.05
@export var bob_speed: float = 2.0
@export var tilt_strength: float = 0.28
@export var impact_recoil_strength: float = 0.22

@export_group("Spawn Safety")
@export var spawn_invincibility_time: float = 1.0

@onready var hitbox: Area3D = $HitboxArea
@onready var hurtbox: Area3D = $HurtboxArea
@onready var visual_root: Node3D = $VisualRoot
@onready var wake_particles: GPUParticles3D = get_node_or_null("WakeParticles") as GPUParticles3D
@onready var turbo_particles: GPUParticles3D = get_node_or_null("TurboParticles") as GPUParticles3D
@onready var shield_visual: MeshInstance3D = get_node_or_null("ShieldVisual") as MeshInstance3D

var direction_input: float = 0.0
var raw_direction_input: float = 0.0
var base_visual_y: float = 0.0
var time_passed: float = 0.0
var impact_recoil: float = 0.0

func _ready() -> void:
	super._ready()
	process_mode = Node.PROCESS_MODE_PAUSABLE

	base_visual_y = visual_root.position.y
	global_position.y = fixed_start_y

	if hitbox and not hitbox.hit_detected.is_connected(_on_hit_detected):
		hitbox.hit_detected.connect(_on_hit_detected)

	if hurtbox and not hurtbox.near_miss.is_connected(_on_near_miss):
		hurtbox.near_miss.connect(_on_near_miss)

	_start_spawn_iframes()

func _start_spawn_iframes() -> void:
	is_invincible = true
	await get_tree().create_timer(spawn_invincibility_time).timeout
	is_invincible = false

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		velocity = Vector3.ZERO
		if wake_particles:
			wake_particles.emitting = false
		if turbo_particles:
			turbo_particles.emitting = false
		if shield_visual:
			shield_visual.visible = false
		return

	super._physics_process(delta)
	_update_visuals(delta)
	_update_iframe_flash()

	var gs := GameStateManager.current_state
	var is_gameplay := gs == GameStateManager.GameState.STORY or gs == GameStateManager.GameState.INFINITE

	if is_gameplay and state != State.DEAD and not get_tree().paused:
		ScoreManager.add_distance(maxf(current_speed, 0.0) * delta)
	if wake_particles:
		wake_particles.emitting = is_gameplay and not get_tree().paused
	if turbo_particles:
		turbo_particles.emitting = turbo_bonus > 0.0 and is_gameplay and not get_tree().paused
	if shield_visual:
		shield_visual.visible = shield_active

func handle_input(delta: float = 0.0) -> void:
	raw_direction_input = Input.get_axis("move_right", "move_left")
	var response := steering_response if absf(raw_direction_input) > 0.01 else steering_release
	direction_input = move_toward(direction_input, raw_direction_input, response * delta)

func handle_movement(delta: float = 0.0) -> void:
	if absf(raw_direction_input) > 0.01:
		var rotation_change: float = direction_input * turn_speed * delta * 22.0
		rotation_degrees.y = clampf(rotation_degrees.y + rotation_change, -max_turn_angle, max_turn_angle)
	else:
		rotation_degrees.y = move_toward(rotation_degrees.y, 0.0, return_to_center_speed * delta)

	var forward: Vector3 = transform.basis.z.normalized()
	var target_velocity := forward * current_speed
	velocity = velocity.lerp(target_velocity, clampf(drag * delta, 0.0, 1.0))

	move_and_slide()

	var clamped_x := clampf(global_position.x, min_x, max_x)
	if not is_equal_approx(clamped_x, global_position.x):
		velocity.x = 0.0
		rotation_degrees.y = move_toward(rotation_degrees.y, 0.0, return_to_center_speed * delta * 2.0)
	global_position.x = clamped_x
	global_position.y = fixed_start_y

func _update_iframe_flash() -> void:
	if not is_invincible:
		visual_root.visible = true
		return
	visual_root.visible = (int(Time.get_ticks_msec() / 80) % 2) == 0

func _update_visuals(delta: float) -> void:
	time_passed += delta
	impact_recoil = move_toward(impact_recoil, 0.0, delta * 2.5)
	var recoil_wave := sin(impact_recoil * PI * 4.0) * impact_recoil * impact_recoil_strength
	visual_root.rotation.y = lerpf(visual_root.rotation.y, -direction_input * visual_turn_strength, clampf(6.0 * delta, 0.0, 1.0))
	visual_root.rotation.z = lerpf(visual_root.rotation.z, -direction_input * tilt_strength + recoil_wave, clampf(5.0 * delta, 0.0, 1.0))
	visual_root.rotation.x = lerpf(visual_root.rotation.x, recoil_wave * 0.5, clampf(7.0 * delta, 0.0, 1.0))
	visual_root.position.y = base_visual_y - abs(sin(time_passed * bob_speed)) * bob_amount - absf(recoil_wave) * 0.25

func _on_hit_detected(_area: Area3D) -> void:
	if state == State.DEAD or is_invincible:
		return

	EventBus.camera_shake.emit(3.0)
	die()

	if state == State.DEAD:
		current_speed = 0.0
		velocity = Vector3.ZERO
		direction_input = 0.0
	else:
		impact_recoil = 1.0

func _on_near_miss(_area: Area3D) -> void:
	EventBus.camera_shake.emit(0.5)
