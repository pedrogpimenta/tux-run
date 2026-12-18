class_name RunnerGame
extends Node3D
## Greybox endless runner: wires the player, track, input and HUD together
## and runs the ready -> running -> game over loop. Everything is built
## from code with placeholder shapes so the prototype has no asset deps.

enum State { READY, RUNNING, GAME_OVER }

const START_SPEED := 11.0
const MAX_SPEED := 26.0
const SECONDS_TO_MAX_SPEED := 120.0
const COIN_SCORE := 10
const RESTART_DELAY := 0.8
const SAVE_PATH := "user://save.cfg"

var state := State.READY
var speed := START_SPEED
var distance := 0.0
var elapsed := 0.0
var best_score := 0

var player: RunnerPlayer
var track: Track
var swipe: SwipeInput
var camera: Camera3D

var _score_label: Label
var _coin_label: Label
var _message_label: Label
var _game_over_time := 0.0
var _shake := 0.0


func _ready() -> void:
	best_score = _load_best()
	_build_world()
	_build_hud()
	_show_message("Swipe to run!\n\nSwipe left / right to change lane\nUp to jump, down to slide")


func _physics_process(delta: float) -> void:
	if state == State.RUNNING:
		elapsed += delta
		speed = lerpf(START_SPEED, MAX_SPEED, clampf(elapsed / SECONDS_TO_MAX_SPEED, 0.0, 1.0))
		track.difficulty = clampf(elapsed / SECONDS_TO_MAX_SPEED, 0.0, 1.0)
		var step := speed * delta
		distance += step
		track.advance(step, player)
		_update_score()
	_update_camera(delta)


func score() -> int:
	return int(distance) + track.coins() * COIN_SCORE


func start_run() -> void:
	state = State.RUNNING
	player.running = true
	_message_label.visible = false


func _on_swiped(direction: Vector2i) -> void:
	match state:
		State.READY:
			start_run()
		State.RUNNING:
			if direction.x != 0:
				player.move_lane(direction.x)
			elif direction.y < 0:
				player.jump()
			elif direction.y > 0:
				player.slide()
		State.GAME_OVER:
			_try_restart()


func _on_tapped() -> void:
	match state:
		State.READY:
			start_run()
		State.GAME_OVER:
			_try_restart()


func _on_player_hit(_kind: StringName) -> void:
	if state != State.RUNNING:
		return
	state = State.GAME_OVER
	_game_over_time = Time.get_ticks_msec() / 1000.0
	player.crash()
	_shake = 0.5
	var final_score := score()
	var new_best := final_score > best_score
	if new_best:
		best_score = final_score
		_save_best(best_score)
	_show_message("Bonk!\n\nScore %d%s\nBest %d\n\nTap to try again" % [
		final_score, "  (new best!)" if new_best else "", best_score])


func _on_coin_collected(_total: int) -> void:
	_update_score()


func _try_restart() -> void:
	if Time.get_ticks_msec() / 1000.0 - _game_over_time < RESTART_DELAY:
		return
	get_tree().reload_current_scene()


func _update_score() -> void:
	_score_label.text = "%d" % score()
	_coin_label.text = "Coins %d" % track.coins()


func _update_camera(delta: float) -> void:
	# Follow the player sideways a little and keep a slight lag on jumps.
	var target := Vector3(player.position.x * 0.6, 4.6 + player.position.y * 0.3, 7.5)
	camera.position = camera.position.lerp(target, minf(1.0, 8.0 * delta))
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _shake * 0.4


func _show_message(text: String) -> void:
	_message_label.text = text
	_message_label.visible = true


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.7, 1.0)
	sky_mat.sky_horizon_color = Color(0.9, 0.94, 1.0)
	sky_mat.ground_horizon_color = Color(0.9, 0.94, 1.0)
	sky_mat.ground_bottom_color = Color(0.75, 0.82, 0.95)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.88, 0.93, 1.0)
	env.fog_density = 0.012
	env.fog_sky_affect = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy = 1.1
	add_child(sun)

	track = Track.new()
	track.name = "Track"
	add_child(track)
	track.coin_collected.connect(_on_coin_collected)
	track.player_hit.connect(_on_player_hit)

	player = RunnerPlayer.new()
	player.name = "Player"
	add_child(player)

	camera = Camera3D.new()
	camera.name = "Camera"
	# Portrait screen: lock the horizontal FOV so all three lanes always fit.
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 72.0
	camera.position = Vector3(0.0, 4.6, 7.5)
	camera.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	camera.far = 200.0
	add_child(camera)
	camera.make_current()

	swipe = SwipeInput.new()
	swipe.name = "SwipeInput"
	add_child(swipe)
	swipe.swiped.connect(_on_swiped)
	swipe.tapped.connect(_on_tapped)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_score_label = _label(56, HORIZONTAL_ALIGNMENT_LEFT)
	_score_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_score_label.position = Vector2(32, 48)
	root.add_child(_score_label)

	_coin_label = _label(44, HORIZONTAL_ALIGNMENT_RIGHT)
	_coin_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_coin_label.offset_left = -320
	_coin_label.offset_right = -32
	_coin_label.offset_top = 56
	_coin_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	root.add_child(_coin_label)

	_message_label = _label(40, HORIZONTAL_ALIGNMENT_CENTER)
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_message_label)

	_update_score()


func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.12, 0.2))
	label.add_theme_constant_override("outline_size", 10)
	return label


func _load_best() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 0
	return int(cfg.get_value("scores", "best", 0))


func _save_best(value: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("scores", "best", value)
	cfg.save(SAVE_PATH)
