extends Node

const MIX_RATE := 22050
const SFX_POOL_SIZE := 6
const MENU_MUSIC: AudioStream = preload("res://audio/Menú principal.mp3")
const WATER_MUSIC: AudioStream = preload("res://audio/Nivel de agua.mp3")
const ISLAND_MUSIC: AudioStream = preload("res://audio/Nivel de islas.mp3")
const OCEAN_AMBIENCE: AudioStream = preload("res://audio/Oleaje.mp3")
const STORM_AMBIENCE: AudioStream = preload("res://audio/Viento tormenta.mp3")
const BOAT_ENGINE: AudioStream = preload("res://audio/Motor barco.mp3")

var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var engine_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var storm_fallback_music: AudioStreamWAV

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_player = _make_player("Music", -13.0)
	ambience_player = _make_player("SFX", -18.0)
	engine_player = _make_player("SFX", -21.0)
	for _i in range(SFX_POOL_SIZE):
		sfx_players.append(_make_player("SFX", -5.0))

	storm_fallback_music = _create_music_loop()
	_prepare_loop(OCEAN_AMBIENCE)
	_prepare_loop(STORM_AMBIENCE)
	_prepare_loop(BOAT_ENGINE)
	engine_player.stream = BOAT_ENGINE
	_create_sfx_library()
	_set_music(MENU_MUSIC)

	EventBus.item_collected.connect(_on_item_collected)
	EventBus.effect_started.connect(_on_effect_started)
	EventBus.camera_shake.connect(_on_camera_shake)
	EventBus.game_started.connect(_on_game_started)
	EventBus.game_paused.connect(_on_game_paused)
	EventBus.game_resumed.connect(_on_game_resumed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.game_over.connect(_on_game_over)
	EventBus.game_won.connect(_on_game_won)
	EventBus.game_state_changed.connect(_on_game_state_changed)

func _process(_delta: float) -> void:
	if not engine_player.playing:
		return
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return
	var player := current_scene.find_child("player", true, false) as PlayerControllerBase
	if player:
		var ratio := clampf(player.current_speed / maxf(player.max_speed, 1.0), 0.0, 1.0)
		engine_player.pitch_scale = lerpf(0.82, 1.3, ratio)

func _make_player(bus_name: String, volume_db: float) -> AudioStreamPlayer:
	var audio_player := AudioStreamPlayer.new()
	audio_player.bus = bus_name
	audio_player.volume_db = volume_db
	audio_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(audio_player)
	return audio_player

func _create_music_loop() -> AudioStreamWAV:
	var notes := [110.0, 146.83, 164.81, 220.0, 164.81, 146.83, 123.47, 164.81]
	return _create_wave(8.0, func(t: float) -> float:
		var beat := int(t * 2.0) % notes.size()
		var local_t := fmod(t, 0.5)
		var envelope := exp(-local_t * 3.2)
		var melody := sin(TAU * notes[beat] * t) * envelope
		var pad := sin(TAU * 55.0 * t) + sin(TAU * 73.42 * t) * 0.6
		return melody * 0.13 + pad * 0.035
	, true)

func _create_ambience_loop() -> AudioStreamWAV:
	return _create_wave(5.0, func(t: float) -> float:
		var swell := (sin(TAU * 0.18 * t) + 1.0) * 0.5
		var water := sin(TAU * 38.0 * t + sin(t * 2.0)) * 0.04
		var wind := sin(TAU * 71.0 * t) * sin(TAU * 0.43 * t) * 0.025
		return (water + wind) * (0.45 + swell * 0.55)
	, true)

func _create_engine_loop() -> AudioStreamWAV:
	return _create_wave(2.0, func(t: float) -> float:
		var pulse := sin(TAU * 48.0 * t) * 0.12
		var harmonic := sin(TAU * 96.0 * t) * 0.045
		var wobble := sin(TAU * 4.0 * t) * 0.018
		return pulse + harmonic + wobble
	, true)

func _create_sfx_library() -> void:
	sounds["collect"] = _tone_sweep(520.0, 860.0, 0.16, 0.32)
	sounds["turbo"] = _tone_sweep(180.0, 720.0, 0.38, 0.38)
	sounds["shield"] = _tone_sweep(340.0, 980.0, 0.32, 0.30)
	sounds["hit"] = _tone_sweep(95.0, 42.0, 0.34, 0.48)
	sounds["near"] = _tone_sweep(280.0, 190.0, 0.12, 0.18)
	sounds["victory"] = _create_chime([392.0, 523.25, 659.25, 783.99], 0.18)
	sounds["game_over"] = _create_chime([220.0, 185.0, 146.83, 110.0], 0.24)

func _tone_sweep(start_hz: float, end_hz: float, duration: float, volume: float) -> AudioStreamWAV:
	return _create_wave(duration, func(t: float) -> float:
		var progress := clampf(t / duration, 0.0, 1.0)
		var frequency := lerpf(start_hz, end_hz, progress)
		var envelope := pow(1.0 - progress, 1.6)
		return sin(TAU * frequency * t) * envelope * volume
	, false)

func _create_chime(notes: Array, note_duration: float) -> AudioStreamWAV:
	var total_duration := notes.size() * note_duration
	return _create_wave(total_duration, func(t: float) -> float:
		var note_index := mini(int(t / note_duration), notes.size() - 1)
		var local_t := fmod(t, note_duration)
		var envelope := pow(1.0 - local_t / note_duration, 1.4)
		return sin(TAU * float(notes[note_index]) * t) * envelope * 0.34
	, false)

func _create_wave(duration: float, sample_function: Callable, looped: bool) -> AudioStreamWAV:
	var sample_count := maxi(int(duration * MIX_RATE), 1)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var sample := clampf(float(sample_function.call(float(i) / MIX_RATE)), -1.0, 1.0)
		bytes.encode_s16(i * 2, int(sample * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = sample_count
	return stream

func play_sfx(sound_name: String) -> void:
	if not sounds.has(sound_name):
		return
	var selected := sfx_players[0]
	for audio_player in sfx_players:
		if not audio_player.playing:
			selected = audio_player
			break
	selected.stream = sounds[sound_name]
	selected.pitch_scale = randf_range(0.96, 1.04)
	selected.play()

func _set_music(stream: AudioStream) -> void:
	if stream == null or music_player.stream == stream:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	music_player.stream = stream
	music_player.play()

func _prepare_loop(stream: AudioStream) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true

func _play_level_ambience() -> void:
	var target_stream: AudioStream = STORM_AMBIENCE if LevelFlowManager.current_level == 2 else OCEAN_AMBIENCE
	if ambience_player.stream != target_stream:
		ambience_player.stream = target_stream
		ambience_player.play()
	elif not ambience_player.playing:
		ambience_player.play()

func _play_level_music() -> void:
	match LevelFlowManager.current_level:
		0:
			_set_music(WATER_MUSIC)
		1:
			_set_music(ISLAND_MUSIC)
		_:
			_set_music(storm_fallback_music)

func _on_game_state_changed(state: int) -> void:
	if state == GameStateManager.GameState.MENU:
		_set_music(MENU_MUSIC)
		ambience_player.stop()
		engine_player.stop()
	elif state == GameStateManager.GameState.STORY:
		_play_level_music()
		_play_level_ambience()

func _on_item_collected(_id: String, _name: String, _duration: float) -> void:
	play_sfx("collect")

func _on_effect_started(item_id: String, _duration: float) -> void:
	play_sfx("shield" if item_id == "shield" else "turbo")

func _on_camera_shake(intensity: float) -> void:
	play_sfx("hit" if intensity >= 2.0 else "near")

func _on_game_started() -> void:
	_play_level_music()
	_play_level_ambience()
	engine_player.stream_paused = false
	if not engine_player.playing:
		engine_player.play()

func _on_game_paused() -> void:
	engine_player.stream_paused = true

func _on_game_resumed() -> void:
	if GameStateManager.current_state == GameStateManager.GameState.STORY:
		engine_player.stream_paused = false

func _on_player_died() -> void:
	engine_player.stop()

func _on_game_over() -> void:
	play_sfx("game_over")

func _on_game_won() -> void:
	engine_player.stop()
	play_sfx("victory")
