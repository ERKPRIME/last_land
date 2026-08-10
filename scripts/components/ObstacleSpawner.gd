extends Node
class_name ObstacleSpawner

@export var player_path: NodePath
@export var world_streamer_path: NodePath
@export var obstacles_root_path: NodePath

@export_group("Direction")
@export var forward_sign_z: float = 1.0
@export var cleanup_behind_distance: float = 250.0

@export_group("Spawn Rows")
@export var spawn_distance_ahead: float = 500.0
@export var min_spawn_ahead: float = 60.0
@export var min_spacing: float = 20.0
@export var max_spacing: float = 28.0
@export_range(0.0, 1.0) var density: float = 0.95
@export_range(0.0, 1.0) var difficulty: float = 0.25
@export var z_jitter_range: float = 2.0
@export var lane_positions: Array[float] = [-120.0, -60.0, 0.0, 60.0, 120.0]

@export_group("Obstacle")
@export var obstacle_scale: Vector3 = Vector3(6, 6, 6)
@export var obstacle_scenes: Array[PackedScene]
@export var y_rotation_random: bool = true
@export var y_rotation_min_deg: float = -35.0
@export var y_rotation_max_deg: float = 35.0
@export var water_sink_y: float = -1.5

var player: Node3D
var world_streamer: WorldStreamer
var obstacles_root: Node

var active_obstacles: Array[Node3D] = []
var obstacle_pool: Dictionary = {}
var furthest_spawn_z: float = 0.0
var safe_lane_index: int = 0
var previous_safe_direction: int = 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	player = get_node_or_null(player_path) as Node3D
	world_streamer = get_node_or_null(world_streamer_path) as WorldStreamer
	obstacles_root = get_node_or_null(obstacles_root_path)
	if obstacles_root == null:
		obstacles_root = get_parent()

	if player == null or world_streamer == null:
		push_error("ObstacleSpawner: referencias faltantes")
		set_process(false)
		return
	if obstacle_scenes.is_empty() or lane_positions.size() < 2:
		push_error("ObstacleSpawner: se requieren obstáculos y al menos dos carriles")
		set_process(false)
		return

	safe_lane_index = lane_positions.size() / 2
	furthest_spawn_z = player.global_position.z + (min_spawn_ahead * forward_sign_z)
	call_deferred("_initial_spawn")

func _initial_spawn() -> void:
	await get_tree().process_frame
	_spawn_if_needed()

func _process(_delta: float) -> void:
	if player == null:
		return
	_spawn_if_needed()
	_cleanup_obstacles()

func _spawn_if_needed() -> void:
	var target_z := player.global_position.z + (spawn_distance_ahead * forward_sign_z)

	if forward_sign_z > 0.0:
		while furthest_spawn_z < target_z:
			_spawn_row(furthest_spawn_z)
			furthest_spawn_z += randf_range(min_spacing, max_spacing)
	else:
		while furthest_spawn_z > target_z:
			_spawn_row(furthest_spawn_z)
			furthest_spawn_z -= randf_range(min_spacing, max_spacing)

func _spawn_row(z_pos: float) -> void:
	_choose_next_safe_lane()
	if randf() > density:
		return

	var candidates: Array[int] = []
	for lane_index in range(lane_positions.size()):
		if lane_index != safe_lane_index:
			candidates.append(lane_index)
	candidates.shuffle()

	var blocker_count := _get_blocker_count(candidates.size())
	for i in range(blocker_count):
		_spawn_obstacle_at_lane(candidates[i], z_pos)

func _choose_next_safe_lane() -> void:
	# Mantener el carril con frecuencia crea rectas; cambiar solo un carril
	# por fila garantiza que cualquier zigzag sea alcanzable.
	if randf() < 0.48:
		return

	if safe_lane_index <= 0:
		previous_safe_direction = 1
	elif safe_lane_index >= lane_positions.size() - 1:
		previous_safe_direction = -1
	elif randf() < 0.35:
		previous_safe_direction *= -1

	safe_lane_index = clampi(
		safe_lane_index + previous_safe_direction,
		0,
		lane_positions.size() - 1
	)

func _get_blocker_count(max_blockers: int) -> int:
	if max_blockers <= 1:
		return max_blockers

	var wall_chance := lerpf(0.04, 0.30, difficulty)
	var double_chance := lerpf(0.30, 0.58, difficulty)
	var roll := randf()
	if roll < wall_chance:
		return max_blockers
	if roll < wall_chance + double_chance:
		return mini(2 + int(difficulty >= 0.75), max_blockers)
	return 1

func _spawn_obstacle_at_lane(lane_index: int, z_pos: float) -> void:
	var scene: PackedScene = obstacle_scenes.pick_random()
	var obj := _take_from_pool(scene)
	if obj == null:
		return

	var z_jitter := randf_range(-z_jitter_range, z_jitter_range)
	obj.global_position = Vector3(lane_positions[lane_index], water_sink_y, z_pos + z_jitter)
	obj.scale = obstacle_scale
	obj.rotation_degrees = Vector3.ZERO
	if y_rotation_random:
		obj.rotation_degrees.y = randf_range(y_rotation_min_deg, y_rotation_max_deg)
	active_obstacles.append(obj)

func _take_from_pool(scene: PackedScene) -> Node3D:
	var key := scene.resource_path
	var pool: Array = obstacle_pool.get(key, [])
	var obj: Node3D

	while not pool.is_empty() and obj == null:
		var candidate = pool.pop_back()
		if is_instance_valid(candidate):
			obj = candidate as Node3D

	if obj == null:
		obj = scene.instantiate() as Node3D
		if obj == null:
			return null
		obstacles_root.add_child(obj)
		obj.set_meta("obstacle_pool_key", key)

	obj.visible = true
	obj.process_mode = Node.PROCESS_MODE_INHERIT
	return obj

func _cleanup_obstacles() -> void:
	for i in range(active_obstacles.size() - 1, -1, -1):
		var obstacle := active_obstacles[i]
		if not is_instance_valid(obstacle):
			active_obstacles.remove_at(i)
			continue

		var is_behind := (
			obstacle.global_position.z < player.global_position.z - cleanup_behind_distance
			if forward_sign_z > 0.0
			else obstacle.global_position.z > player.global_position.z + cleanup_behind_distance
		)
		if is_behind:
			active_obstacles.remove_at(i)
			_return_to_pool(obstacle)

func _return_to_pool(obstacle: Node3D) -> void:
	var key := str(obstacle.get_meta("obstacle_pool_key", ""))
	if key.is_empty():
		obstacle.queue_free()
		return

	obstacle.visible = false
	obstacle.process_mode = Node.PROCESS_MODE_DISABLED
	obstacle.global_position = Vector3(0.0, -10000.0, 0.0)
	if not obstacle_pool.has(key):
		obstacle_pool[key] = []
	var pool: Array = obstacle_pool[key]
	pool.append(obstacle)
